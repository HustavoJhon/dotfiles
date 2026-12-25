-- Composición del dashboard: elige la disposición segun el tamaño y devuelve
-- líneas, resaltados y elementos seleccionables. No toca ningun buffer.
local data = require("pacman.dashboard.data")
local sprite = require("pacman.dashboard.sprite")
local palette = require("pacman.theme.palette")
local theme = require("pacman.theme")

local M = {}

local LOGO = {
  "█▀▀▄ █▀▀█ █▀▀▀ █▀▄▀█ █▀▀█ █▄  █",
  "█▄▄▀ █▄▄█ █    █ █ █ █▄▄█ █ █ █",
  "█    █  █ █▄▄▄ █   █ █  █ █  ▀█",
}
local LOGO_W = vim.fn.strdisplaywidth(LOGO[1])

M.actions = {
  { key = "f", icon = "󰈞", text = "Buscar archivo", run = function() Snacks.picker.files() end },
  { key = "g", icon = "󰱼", text = "Buscar texto", run = function() Snacks.picker.grep() end },
  { key = "r", icon = "󰋚", text = "Recientes", run = function() Snacks.picker.recent() end },
  { key = "p", icon = "󰉋", text = "Proyectos", run = function() Snacks.picker.projects() end },
  { key = "e", icon = "󰙅", text = "Explorador", run = function() Snacks.explorer() end },
  { key = "n", icon = "󰝒", text = "Archivo nuevo", run = function() vim.cmd("enew") end },
  {
    key = "c",
    icon = "󰒓",
    text = "Configuración",
    run = function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end,
  },
  { key = "l", icon = "󰒲", text = "Plugins", run = function() vim.cmd("Lazy") end },
  { key = "q", icon = "󰩈", text = "Salir", run = function() vim.cmd("qa") end },
}

function M.set_highlights()
  for i = 1, LOGO_W do
    local t = (i - 1) / (LOGO_W - 1)
    local color = t < 0.5 and theme.blend(palette.pink, palette.purple, t * 2)
      or theme.blend(palette.purple, palette.lilac, t * 2 - 1)
    vim.api.nvim_set_hl(0, "PacmanLogo" .. i, { fg = color, bold = true })
  end
end

-- Un bloque es una lista de filas; cada fila, una lista de { texto, grupo }.
local function width(row)
  local w = 0
  for _, chunk in ipairs(row) do
    w = w + vim.fn.strdisplaywidth(chunk[1])
  end
  return w
end

local function logo()
  local rows = {}
  for _, line in ipairs(LOGO) do
    local row = {}
    for i, char in ipairs(vim.fn.split(line, "\\zs")) do
      row[i] = { char, "PacmanLogo" .. i }
    end
    rows[#rows + 1] = row
  end
  rows[#rows + 1] = {
    { "󰮯 ", "PacmanYellow" },
    { " •  •  •  •  •  •  •  •  • ", "PacmanDot" },
    { " 󰊠", "PacmanIcon" },
  }
  return rows
end

local function section(title, w)
  return {
    { title .. " ", "PacmanSection" },
    { ("─"):rep(math.max(0, w - vim.fn.strdisplaywidth(title) - 1)), "PacmanRule" },
  }
end

local function item(key, icon, text, run)
  return {
    { key, "PacmanKey" },
    { "  " .. icon .. "  ", "PacmanIcon" },
    { text, "PacmanText" },
    run = run,
    key = key,
  }
end

local function actions(w)
  local rows, half = { section("Accesos", w) }, math.floor(w / 2)
  local n = math.ceil(#M.actions / 2)
  for i = 1, n do
    local a, b = M.actions[i], M.actions[i + n]
    local row = item(a.key, a.icon, a.text, a.run)
    if b then
      row[#row + 1] = { (" "):rep(half - width(row)) }
      row.second = { col = width(row), run = b.run, key = b.key }
      vim.list_extend(row, item(b.key, b.icon, b.text))
    end
    rows[#rows + 1] = row
  end
  return rows
end

local function open_file(path)
  return function() vim.cmd.edit(vim.fn.fnameescape(path)) end
end

local function open_project(path)
  return function()
    vim.fn.chdir(path)
    Snacks.picker.files({ cwd = path })
  end
end

local function recents(w, nfiles, nprojects)
  local rows = { section("Archivos recientes", w) }
  local files = data.recent_files(nfiles)
  for i, path in ipairs(files) do
    rows[#rows + 1] = item(tostring(i), "󰈙", data.shorten(path, w - 6), open_file(path))
  end
  if #files == 0 then
    rows[#rows + 1] = { { "Aún no hay archivos: abre alguno con f", "PacmanDim" } }
  end
  rows[#rows + 1] = {}
  rows[#rows + 1] = section("Proyectos recientes", w)
  for i, path in ipairs(data.recent_projects(nprojects)) do
    rows[#rows + 1] = item(tostring(i + nfiles), "󰊢", data.shorten(path, w - 6), open_project(path))
  end
  return rows
end

local function info(w)
  local v = vim.version()
  local ok, lazy = pcall(require, "lazy")
  local stats = ok and lazy.stats() or { loaded = 0, count = 0, startuptime = 0 }
  local sep = { "  ·  ", "PacmanRule" }
  local row = {
    { "\u{e6ae} ", "PacmanIcon" },
    { ("Neovim %d.%d.%d"):format(v.major, v.minor, v.patch), "PacmanDim" },
    sep,
    { ("%d/%d plugins"):format(stats.loaded, stats.count), "PacmanDim" },
  }
  if stats.startuptime > 0 then
    vim.list_extend(row, { sep, { ("%.0f ms"):format(stats.startuptime), "PacmanDim" } })
  end
  local cwd = { { "󰉋 ", "PacmanIcon" }, { data.shorten(vim.fn.getcwd(), w - 3), "PacmanDim" } }
  return { row, cwd }
end

local function center(rows, w)
  for _, row in ipairs(rows) do
    local pad = math.floor((w - width(row)) / 2)
    if pad > 0 and #row > 0 then
      table.insert(row, 1, { (" "):rep(pad) })
    end
  end
  return rows
end

local function stack(...)
  local out = {}
  for i, block in ipairs({ ... }) do
    if i > 1 then
      out[#out + 1] = {}
    end
    vim.list_extend(out, block)
  end
  return out
end

-- Devuelve el primer panel que quepa en `rows`, del más completo al más simple.
local function fit(rows, w, variants)
  for _, v in ipairs(variants) do
    local content = v[1] and stack(center(logo(), w), actions(w), recents(w, v[1], v[2]), info(w))
      or stack(center(logo(), w), actions(w), info(w))
    if #content <= rows then
      return content
    end
  end
end

local GAP = 4
local FULL = { { 5, 4 }, { 3, 3 }, { 2, 2 }, {} }

local function wide(name, cols, rows)
  local aw, ah = sprite.size(name)
  if cols < aw + 52 or rows < ah + 1 then
    return
  end
  local w = math.min(56, cols - aw - 2 * GAP)
  local content = fit(rows, w, FULL)
  if content then
    local left = math.floor((cols - aw - GAP - w) / 2)
    return {
      mode = "ancha",
      content = content,
      w = w,
      left = left + aw + GAP,
      top = math.floor((rows - #content) / 2),
      art = { name = name, row = math.floor((rows - ah) / 2), col = left, rows = ah },
    }
  end
end

local function tall(name, cols, rows)
  local aw, ah = sprite.size(name)
  local w = 56
  if cols < math.max(aw, w) + 4 then
    return
  end
  local content = fit(rows - ah - 1, w, FULL)
  if content then
    local top = math.floor((rows - ah - 1 - #content) / 2)
    return {
      mode = "alta",
      content = content,
      w = w,
      left = math.floor((cols - w) / 2),
      top = top + ah + 1,
      art = { name = name, row = top, col = math.floor((cols - aw) / 2), rows = ah },
    }
  end
end

-- Ventana pequeña: pingüino estatico y, si tampoco cabe, solo los accesos.
local function small(cols, rows)
  local aw, ah = sprite.size("mini")
  -- Baja pero ancha (80x24, por ejemplo): pingüino al lado.
  local side = math.min(50, cols - aw - GAP - 2)
  if side >= 42 and rows >= ah then
    local content = fit(rows, side, { {} })
    if content then
      local left = math.floor((cols - aw - GAP - side) / 2)
      return {
        mode = "pequeña",
        content = content,
        w = side,
        left = left + aw + GAP,
        top = math.floor((rows - #content) / 2),
        art = { name = "mini", row = math.floor((rows - ah) / 2), col = left, rows = ah },
      }
    end
  end
  local w = math.max(20, math.min(50, cols - 4))
  local content = w >= LOGO_W and fit(rows, w, { {} }) or actions(w)
  local out = { mode = "pequeña", content = content, w = w, left = math.max(0, math.floor((cols - w) / 2)) }
  if cols >= aw and rows >= ah + 1 + #content then
    local top = math.floor((rows - ah - 1 - #content) / 2)
    out.top = top + ah + 1
    out.art = { name = "mini", row = top, col = math.floor((cols - aw) / 2), rows = ah }
  else
    out.top = math.max(0, math.floor((rows - #content) / 2))
  end
  return out
end

---@return table { lines, marks, items, mode, art = { name, row, col }? }
function M.compose(cols, rows)
  local v = wide("grande", cols, rows)
    or tall("grande", cols, rows)
    or wide("mediano", cols, rows)
    or tall("mediano", cols, rows)
    or small(cols, rows)
  local content, left, top = v.content, v.left, v.top

  local out = { lines = {}, marks = {}, items = {}, art = v.art, mode = v.mode }
  local total = math.max(top + #content, v.art and v.art.row + v.art.rows or 0)
  for i = 1, total do
    local row = content[i - top]
    local text = ""
    if row and #row > 0 then
      text = (" "):rep(left)
      for _, chunk in ipairs(row) do
        local from = #text
        text = text .. chunk[1]
        if chunk[2] then
          out.marks[#out.marks + 1] = { i - 1, from, #text, chunk[2] }
        end
      end
      if row.run then
        out.items[#out.items + 1] = { line = i, col = left, run = row.run, key = row.key }
      end
      if row.second then
        local prefix =
          vim.fn.byteidx(text, vim.fn.strchars(vim.fn.strcharpart(text, 0, left + row.second.col)))
        out.items[#out.items + 1] = { line = i, col = prefix, run = row.second.run, key = row.second.key }
      end
    end
    out.lines[i] = text
  end
  return out
end

return M
