-- Barra superior: proyecto, archivos abiertos y función bajo el cursor.
local M = {}

local LEFT, RIGHT = "\u{e0b6}", "\u{e0b4}"
local last -- último archivo real: el explorador y el buscador no cuentan
local symbol = ""
local roots = {}

local function escape(text) return (text:gsub("%%", "%%%%")) end

-- Píldora: { ancho, texto para 'tabline' }. Usa los grupos <hl> y <hl>Cap.
local function pill(hl, text)
  return {
    width = vim.api.nvim_strwidth(text) + 4,
    text = ("%%#%sCap#%s%%#%s# %s %%#%sCap#%s"):format(hl, LEFT, hl, escape(text), hl, RIGHT),
  }
end

local function buffers()
  return vim.tbl_filter(function(buf)
    if not vim.bo[buf].buflisted or vim.bo[buf].buftype ~= "" then
      return false
    end
    return vim.api.nvim_buf_get_name(buf) ~= "" or vim.bo[buf].modified or buf == last
  end, vim.api.nvim_list_bufs())
end

-- Nombre corto; si se repite (init.lua), se antepone la carpeta.
---@param paths string[]
---@return string[]
function M.names(paths)
  local count = {}
  for _, path in ipairs(paths) do
    local tail = vim.fs.basename(path)
    count[tail] = (count[tail] or 0) + 1
  end
  return vim.tbl_map(function(path)
    local tail = vim.fs.basename(path)
    if tail == "" then
      return "sin nombre"
    end
    return count[tail] > 1 and vim.fs.basename(vim.fs.dirname(path)) .. "/" .. tail or tail
  end, paths)
end

-- Tramo de elementos que cabe en `room`, siempre con el activo dentro.
---@param widths integer[]
---@param active integer
---@param room integer
---@return integer first, integer last
function M.fit(widths, active, room)
  local first, final = active, active
  local used = widths[active] or 0
  local grown = true
  while grown do
    grown = false
    if final < #widths and used + widths[final + 1] <= room then
      final, grown = final + 1, true
      used = used + widths[final]
    end
    if first > 1 and used + widths[first - 1] <= room then
      first, grown = first - 1, true
      used = used + widths[first]
    end
  end
  return first, final
end

local SCOPES = {
  class = true,
  class_declaration = true,
  class_definition = true,
  enum_declaration = true,
  enum_item = true,
  function_declaration = true,
  function_definition = true,
  function_item = true,
  impl_item = true,
  interface_declaration = true,
  method_declaration = true,
  method_definition = true,
  struct_item = true,
  trait_declaration = true,
  trait_item = true,
  type_spec = true,
}

-- Función o clase que contiene el cursor, según Tree-sitter.
---@return string
function M.symbol(buf)
  if not vim.treesitter.highlighter.active[buf] then
    return ""
  end
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = buf })
  while ok and node do
    local kind, name = node:type(), nil
    if SCOPES[kind] then
      name = node:field(kind == "impl_item" and "type" or "name")[1]
    elseif kind == "variable_declarator" then
      local value = node:field("value")[1]
      if value and (value:type() == "arrow_function" or value:type() == "function_expression") then
        name = node:field("name")[1]
      end
    end
    if name then
      return (vim.treesitter.get_node_text(name, buf):gsub("%s+", " "))
    end
    node = node:parent()
  end
  return ""
end

local function project(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local dir = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
  if not roots[dir] then
    roots[dir] = vim.fs.basename(vim.fs.root(dir, ".git") or vim.fn.getcwd())
  end
  return roots[dir]
end

local function icon(path)
  local ok, icons = pcall(require, "mini.icons")
  return ok and icons.get("file", path) or "󰈙"
end

function M.click(buf, _, button)
  if button == "m" then
    Snacks.bufdelete(buf)
  elseif vim.bo.buftype == "" then
    vim.api.nvim_set_current_buf(buf)
  elseif last and vim.fn.bufwinid(last) ~= -1 then
    -- Desde el explorador, el archivo se abre en su ventana, no encima.
    vim.api.nvim_set_current_win(vim.fn.bufwinid(last))
    vim.api.nvim_set_current_buf(buf)
  end
end

function M.render()
  if not last or not vim.api.nvim_buf_is_valid(last) then
    last = vim.api.nvim_get_current_buf()
  end
  local room = vim.o.columns

  local head = pill("PacmanTabProject", "󰉋 " .. project(last))
  room = room - head.width - 1

  local tail = {}
  if symbol ~= "" and vim.o.columns >= 80 then
    local short = vim.fn.strcharpart(symbol, 0, 32)
    tail[#tail + 1] = pill("PacmanTabSymbol", "󰊕 " .. short .. (short ~= symbol and "…" or ""))
  end
  if vim.fn.tabpagenr("$") > 1 then
    local tabs = ("󰓩 %d/%d"):format(vim.fn.tabpagenr(), vim.fn.tabpagenr("$"))
    tail[#tail + 1] = pill("PacmanTabProject", tabs)
  end
  for _, item in ipairs(tail) do
    room = room - item.width - 1
  end

  local bufs = buffers()
  local paths = vim.tbl_map(vim.api.nvim_buf_get_name, bufs)
  local names = M.names(paths)
  local items, widths, active = {}, {}, 1
  for i, buf in ipairs(bufs) do
    local text = icon(paths[i]) .. " " .. names[i]
    local errors = vim.diagnostic.count(buf)[vim.diagnostic.severity.ERROR]
    if errors then
      text = text .. " 󰅚 " .. errors
    end
    if vim.bo[buf].modified then
      text = text .. " ●"
    end
    if buf == last then
      active = i
    end
    local item = pill(buf == last and "PacmanTabActive" or "PacmanTab", text)
    item.text = ("%%%d@v:lua.PacmanTabClick@%s%%X"):format(buf, item.text)
    items[i], widths[i] = item, item.width + 1
  end

  -- 8 columnas para los contadores de archivos que no caben.
  local first, final = M.fit(widths, active, room - 8)
  local out = { head.text, " " }
  if first > 1 then
    out[#out + 1] = ("%%#PacmanTabMore#‹%d "):format(first - 1)
  end
  for i = first, math.min(final, #items) do
    out[#out + 1] = items[i].text .. " "
  end
  if final < #items then
    out[#out + 1] = ("%%#PacmanTabMore#%d›"):format(#items - final)
  end
  out[#out + 1] = "%#TabLineFill#%<%="
  for _, item in ipairs(tail) do
    out[#out + 1] = " " .. item.text
  end
  return table.concat(out)
end

function M.setup()
  _G.PacmanTabClick = M.click
  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.require'pacman.tabline'.render()"

  local group = vim.api.nvim_create_augroup("pacman_tabline", { clear = true })
  local function on(events, callback)
    vim.api.nvim_create_autocmd(events, { group = group, callback = callback })
  end
  local function update()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].buftype == "" and vim.bo[buf].buflisted then
      last, symbol = buf, M.symbol(buf)
    end
    vim.cmd.redrawtabline()
  end
  -- En diferido: quickfix y otros paneles fijan su tipo después de BufEnter.
  on({ "BufEnter", "BufFilePost" }, vim.schedule_wrap(update))
  on("DiagnosticChanged", function() vim.cmd.redrawtabline() end)
  -- Neovim 0.13 sustituyó BufModifiedSet por OptionSet con el patrón "modified".
  local old = vim.fn.exists("##BufModifiedSet") == 1
  vim.api.nvim_create_autocmd(old and "BufModifiedSet" or "OptionSet", {
    group = group,
    pattern = old and "*" or "modified",
    callback = function() vim.cmd.redrawtabline() end,
  })
  on("BufDelete", vim.schedule_wrap(function() vim.cmd.redrawtabline() end))
  on("DirChanged", function() roots = {} end)
  -- Solo se redibuja al cambiar de función, no con cada movimiento.
  on({ "CursorHold", "InsertLeave" }, function(ev)
    if ev.buf == last then
      local now = M.symbol(ev.buf)
      if now ~= symbol then
        symbol = now
        vim.cmd.redrawtabline()
      end
    end
  end)
end

return M
