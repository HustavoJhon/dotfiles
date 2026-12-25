-- Composición del dashboard: elige la disposición segun el tamaño y devuelve
-- líneas, resaltados y elementos seleccionables. No toca ningun buffer.
local data = require("pacman.dashboard.data")
local panels = require("pacman.dashboard.panels")
local system = require("pacman.dashboard.system")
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

-- Las herramientas de proyecto abren el que muestran los paneles.
local function root() return require("pacman.dashboard.project").root() end

local function monitor()
  for _, name in ipairs({ "btop", "htop", "top" }) do
    if vim.fn.executable(name) == 1 then
      return Snacks.terminal(name)
    end
  end
  vim.notify("Instala btop o htop para abrir el monitor", vim.log.levels.WARN)
end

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
  {
    key = "t",
    icon = "󰄲",
    text = "Tareas",
    run = function()
      Snacks.picker.grep({
        title = "Tareas",
        cwd = root(),
        search = require("pacman.dashboard.project").TASKS,
        live = false,
      })
    end,
  },
  {
    key = "G",
    icon = "󰊢",
    text = "Git",
    run = function()
      if vim.fn.executable("lazygit") == 1 then
        Snacks.lazygit({ cwd = root() })
      else
        Snacks.picker.git_status({ cwd = root() })
      end
    end,
  },
  { key = "b", icon = "󰍛", text = "Monitor", run = monitor },
  { key = "l", icon = "󰒲", text = "Plugins", run = function() vim.cmd("Lazy") end },
  { key = "q", icon = "󰩈", text = "Salir", run = function() vim.cmd("qa") end },
}

-- El degradado va y vuelve para que el brillo recorra el logo sin saltos.
local CYCLE = 2 * LOGO_W

function M.set_highlights()
  for i = 1, CYCLE do
    local t = math.abs((i - 1) / LOGO_W - 1) -- 1 → 0 → 1
    local color = t < 0.5 and theme.blend(palette.pink, palette.purple, t * 2)
      or theme.blend(palette.purple, palette.lilac, t * 2 - 1)
    vim.api.nvim_set_hl(0, "PacmanLogo" .. i, { fg = color, bold = true })
  end
end

-- Un bloque es una lista de filas; cada fila, una lista de { texto, grupo }.
-- Una fila puede llevar `cells`: varias celdas de ancho fijo, cada una con su acción.
local width = panels.width

local GHOSTS = { "PacmanRed", "PacmanPink", "PacmanAqua", "PacmanOrange" }

-- Pac-Man cruza el pasillo comiendo puntos y los fantasmas lo persiguen.
local function track(step)
  if not step then
    return {
      { "󰮯 ", "PacmanYellow" },
      { " •  •  •  •  •  •  •  •  • ", "PacmanDot" },
      { " 󰊠", "PacmanIcon" },
    }
  end
  local x = step % (LOGO_W + 24) + 1
  local at = { [x] = { "󰮯", "PacmanYellow" } }
  for i, hl in ipairs(GHOSTS) do
    at[x - 3 - 3 * i] = { "󰊠", hl }
  end
  local row = {}
  for col = 1, LOGO_W do
    row[col] = at[col] or (col > x and col % 3 == 0 and { "•", "PacmanDot" }) or { " " }
  end
  return row
end

---@param step integer? paso de la animación; sin él, el logo fijo
function M.logo(step)
  local rows = {}
  for _, line in ipairs(LOGO) do
    local row = {}
    for i, char in ipairs(vim.fn.split(line, "\\zs")) do
      row[i] = { char, "PacmanLogo" .. (i - 1 - (step or 0)) % CYCLE + 1 }
    end
    rows[#rows + 1] = row
  end
  rows[#rows + 1] = track(step)
  return rows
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
  local rows, half = {}, math.floor(w / 2)
  local n = math.ceil(#M.actions / 2)
  for i = 1, n do
    local cells = {}
    for _, a in ipairs({ M.actions[i], M.actions[i + n] }) do
      cells[#cells + 1] = { w = half - 1, row = item(a.key, a.icon, a.text, a.run) }
    end
    rows[i] = { cells = cells, step = half }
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

local FILES, PROJECTS = 5, 4

local function recent_files(w)
  local rows = {}
  for i, path in ipairs(data.recent_files(FILES)) do
    rows[i] = item(tostring(i), "󰈙", data.shorten(path, w - 6), open_file(path))
  end
  if #rows == 0 then
    rows[1] = { { "Aún no hay archivos: abre alguno con f", "PacmanDim" } }
  end
  return rows
end

local function recent_projects(w)
  local rows = {}
  for i, path in ipairs(data.recent_projects(PROJECTS)) do
    rows[i] = item(tostring(i + FILES), "󰊢", data.shorten(path, w - 6), open_project(path))
  end
  if #rows == 0 then
    rows[1] = { { "Aún no hay proyectos", "PacmanDim" } }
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

-- Paneles. `rank` decide cuáles se quedan cuando falta sitio; `live` es el
-- número de filas de los que se actualizan solos.
local PANELS = {
  accesos = { rank = 1, title = "Accesos", icon = "󰌌", rows = actions },
  sistema = { rank = 2, title = "Sistema", icon = "󰍛", key = "b", live = 5 },
  git = { rank = 3, title = "Git", icon = "󰊢", key = "G", live = 5 },
  archivos = { rank = 4, title = "Archivos recientes", icon = "󰋚", key = "r", rows = recent_files },
  tareas = { rank = 5, title = "Tareas", icon = "󰄲", key = "t", live = 4 },
  proyecto = { rank = 6, title = "Proyecto", icon = "󰏗", live = 4 },
  procesos = { rank = 7, title = "Procesos", icon = "󰓅", live = 5 },
  proyectos = { rank = 8, title = "Proyectos recientes", icon = "󰉋", key = "p", rows = recent_projects },
}

-- Paneles de una columna que caben en `room` filas, en el orden dado.
---@return table[] panels, integer height
local function column(names, w, room)
  local list = {}
  for _, name in ipairs(names) do
    if name ~= "procesos" or system.has_processes then
      local p = PANELS[name]
      local rows = p.rows and p.rows(w - 4)
      list[#list + 1] = { name = name, spec = p, rows = rows, n = rows and #rows or p.live }
    end
  end
  local byrank = vim.list_slice(list)
  table.sort(byrank, function(a, b) return a.spec.rank < b.spec.rank end)
  local keep, height = {}, 0
  for _, p in ipairs(byrank) do
    if height + p.n + 2 <= room then
      keep[p.name], height = true, height + p.n + 2
    end
  end
  return vim.tbl_filter(function(p) return keep[p.name] end, list), height
end

-- Reúne trozos colocados en fila y columna, y los convierte en líneas.
local Canvas = {}
Canvas.__index = Canvas

function Canvas:put(row, col, chunks) table.insert(self[row], { col = col, chunks = chunks }) end

function Canvas:rows(rows, row, col, w)
  for i, r in ipairs(rows) do
    if r.cells then
      for c, cell in ipairs(r.cells) do
        local chunks = panels.fit(cell.row, cell.w)
        chunks.run, chunks.key = cell.row.run, cell.row.key
        self:put(row + i - 1, col + (c - 1) * r.step, chunks)
      end
    else
      local chunks = panels.fit(r, w)
      chunks.run, chunks.key = r.run, r.key
      self:put(row + i - 1, col, chunks)
    end
  end
end

function Canvas:center(rows, row, col, w)
  for i, r in ipairs(rows) do
    self:put(row + i - 1, col + math.max(0, math.floor((w - width(r)) / 2)), r)
  end
end

function Canvas:box(p, row, col, w)
  local tail = p.spec.key and { { " " .. p.spec.key .. " ", "PacmanKey" }, { "─╮", "PacmanBorder" } }
    or { { "─╮", "PacmanBorder" } }
  local top = {
    { "╭─", "PacmanBorder" },
    { " " .. p.spec.icon .. " ", "PacmanIcon" },
    { p.spec.title .. " ", "PacmanTitle" },
  }
  top[#top + 1] = { ("─"):rep(w - width(top) - width(tail)), "PacmanBorder" }
  self:put(row, col, vim.list_extend(top, tail))
  for i = 1, p.n do
    self:put(row + i, col, { { "│", "PacmanBorder" } })
    self:put(row + i, col + w - 1, { { "│", "PacmanBorder" } })
  end
  self:put(row + p.n + 1, col, { { "╰" .. ("─"):rep(w - 2) .. "╯", "PacmanBorder" } })
  if p.rows then
    self:rows(p.rows, row + 1, col + 2, w - 4)
  else
    self.slots[p.name] = { id = p.spec.rank * 100, row = row + 1, col = col + 2, w = w - 4, rows = p.n }
  end
end

-- `height` iguala columnas vecinas alargando su último panel.
function Canvas:column(list, row, col, w, height)
  local used = 0
  for _, p in ipairs(list) do
    used = used + p.n + 2
  end
  if height and #list > 0 then
    list[#list].n = list[#list].n + height - used
  end
  for _, p in ipairs(list) do
    self:box(p, row, col, w)
    row = row + p.n + 2
  end
end

function Canvas:logo(row, col, w)
  local at = col + math.floor((w - LOGO_W) / 2)
  self:rows(M.logo(), row, at, LOGO_W)
  self.slots.logo = { id = 0, row = row, col = at, w = LOGO_W, rows = #LOGO + 1 }
end

local function canvas(rows, mode)
  local c = setmetatable({ slots = {}, mode = mode }, Canvas)
  for i = 0, rows - 1 do
    c[i] = {}
  end
  return c
end

local GAP = 3
local MIN, MAX = 46, 64 -- ancho de un panel; con menos se cortan los accesos
local LOGO_H = #LOGO + 1
local LEFT = { "accesos", "archivos", "proyectos", "tareas" }
local RIGHT = { "sistema", "procesos", "proyecto", "git" }
local ALL = { "accesos", "archivos", "sistema", "git", "tareas", "proyecto", "procesos", "proyectos" }

-- Pantalla completa: pingüino en el centro y una columna a cada lado.
local function full(name, cols, rows)
  local aw, ah = sprite.size(name)
  local w = math.min(MAX, math.floor((cols - aw - 2 * GAP - 2) / 2))
  local center = LOGO_H + 1 + ah + 1 + 2
  if w < MIN or rows < center then
    return
  end
  local a, ha = column(LEFT, w, rows)
  local b, hb = column(RIGHT, w, rows)
  local height = math.max(ha, hb)
  local c = canvas(rows, "completa")
  local left = math.floor((cols - aw - 2 * GAP - 2 * w) / 2)
  local top, mid = math.floor((rows - height) / 2), left + w + GAP
  c:column(a, top, left, w, height)
  c:column(b, top, mid + aw + GAP, w, height)
  top = math.floor((rows - center) / 2)
  c:logo(top, mid, aw)
  c.art = { name = name, row = top + LOGO_H + 1, col = mid, rows = ah }
  c:center(info(aw), top + center - 2, mid, aw)
  return c
end

-- Media pantalla: pingüino y logo arriba, dos columnas debajo.
local function dual(name, cols, rows)
  local aw, ah = sprite.size(name)
  local w = math.min(MAX, math.floor((cols - GAP - 2) / 2))
  if w < MIN or cols < aw + GAP + 44 or rows - ah - 1 < 22 then
    return
  end
  local a, ha = column(LEFT, w, rows - ah - 1)
  local b, hb = column(RIGHT, w, rows - ah - 1)
  local height = math.max(ha, hb)
  local c = canvas(rows, "doble")
  local top, left = math.floor((rows - ah - 1 - height) / 2), math.floor((cols - 2 * w - GAP) / 2)
  local side = math.min(56, cols - aw - GAP - 2)
  local at = math.floor((cols - aw - GAP - side) / 2)
  c.art = { name = name, row = top, col = at, rows = ah }
  local middle = top + math.floor((ah - LOGO_H - 3) / 2)
  c:logo(middle, at + aw + GAP, side)
  c:center(info(side), middle + LOGO_H + 1, at + aw + GAP, side)
  c:column(a, top + ah + 1, left, w, height)
  c:column(b, top + ah + 1, left + w + GAP, w, height)
  return c
end

-- Una sola columna, al lado del pingüino o debajo.
local function single(name, cols, rows, beside)
  local aw, ah = sprite.size(name)
  local w = math.min(MAX, beside and cols - aw - GAP - 2 or cols - 4)
  local room = rows - LOGO_H - 4 - (beside and 0 or ah + 1)
  if w < MIN or cols < aw + 2 or room < 15 or (beside and rows < ah) then
    return
  end
  local list, height = column(ALL, w, room)
  local c = canvas(rows, beside and "ancha" or "alta")
  local total = LOGO_H + 1 + height + 1 + 2
  local top, left
  if beside then
    left = math.floor((cols - aw - GAP - w) / 2)
    c.art = { name = name, row = math.floor((rows - ah) / 2), col = left, rows = ah }
    top, left = math.floor((rows - total) / 2), left + aw + GAP
  else
    top, left = math.floor((rows - total - ah - 1) / 2), math.floor((cols - w) / 2)
    c.art = { name = name, row = top, col = math.floor((cols - aw) / 2), rows = ah }
    top = top + ah + 1
  end
  c:logo(top, left, w)
  c:column(list, top + LOGO_H + 1, left, w)
  c:center(info(w), top + total - 2, left, w)
  return c
end

-- Ventana pequeña: pingüino estatico y, si tampoco cabe, solo los accesos.
local function small(cols, rows)
  local aw, ah = sprite.size("mini")
  local list = math.ceil(#M.actions / 2)
  -- Baja pero ancha (80x24, por ejemplo): pingüino al lado.
  local beside = cols - aw - GAP - 2 >= 42 and rows >= math.max(ah, LOGO_H + 1 + list)
  local w = beside and math.min(50, cols - aw - GAP - 2) or math.max(20, math.min(50, cols - 4))
  local logo = w >= LOGO_W and rows >= LOGO_H + 1 + list
  local extra = logo and rows >= LOGO_H + 1 + list + 3
  local total = (logo and LOGO_H + 1 or 0) + list + (extra and 3 or 0)
  local c = canvas(math.max(rows, total), "pequeña")
  local left = math.max(0, math.floor((cols - w) / 2))
  local top = math.max(0, math.floor((rows - total) / 2))
  if beside then
    left = math.floor((cols - aw - GAP - w) / 2)
    c.art = { name = "mini", row = math.floor((rows - ah) / 2), col = left, rows = ah }
    left = left + aw + GAP
  elseif cols >= aw and rows >= ah + 1 + total then
    top = math.floor((rows - ah - 1 - total) / 2)
    c.art = { name = "mini", row = top, col = math.floor((cols - aw) / 2), rows = ah }
    top = top + ah + 1
  end
  if logo then
    c:logo(top, left, w)
    top = top + LOGO_H + 1
  end
  c:rows(actions(w), top, left, w)
  if extra then
    c:center(info(w), top + list + 1, left, w)
  end
  return c
end

---@return table { lines, marks, items, slots, mode, art = { name, row, col }? }
function M.compose(cols, rows)
  local c = full("grande", cols, rows)
    or full("mediano", cols, rows)
    or dual("grande", cols, rows)
    or dual("mediano", cols, rows)
    or single("grande", cols, rows, true)
    or single("mediano", cols, rows, true)
    or single("grande", cols, rows, false)
    or single("mediano", cols, rows, false)
    or small(cols, rows)

  local out = { lines = {}, marks = {}, items = {}, slots = c.slots, art = c.art, mode = c.mode }
  for i = 0, #c do
    local segments, text, at = c[i], "", 0
    table.sort(segments, function(a, b) return a.col < b.col end)
    for _, segment in ipairs(segments) do
      text = text .. (" "):rep(segment.col - at)
      at = segment.col
      local start = #text
      for _, chunk in ipairs(segment.chunks) do
        local from = #text
        text = text .. chunk[1]
        at = at + vim.api.nvim_strwidth(chunk[1])
        if chunk[2] then
          out.marks[#out.marks + 1] = { i, from, #text, chunk[2] }
        end
      end
      if segment.chunks.run then
        out.items[#out.items + 1] = {
          line = i + 1,
          col = start, -- en bytes, para el cursor
          stop = #text,
          x = segment.col, -- en columnas, para moverse
          run = segment.chunks.run,
          key = segment.chunks.key,
        }
      end
    end
    out.lines[i + 1] = text
  end
  return out
end

-- Elemento al que lleva una flecha: el más cercano en esa dirección.
---@param dir "up"|"down"|"left"|"right"
function M.step(items, index, dir)
  local from = items[index]
  if not from then
    return 1
  end
  local vertical = dir == "up" or dir == "down"
  local sign = (dir == "down" or dir == "right") and 1 or -1
  local best, score
  local function search(wrap)
    for i, it in ipairs(items) do
      local along = (vertical and it.line - from.line or it.x - from.x) * sign
      local across = math.abs(vertical and it.x - from.x or it.line - from.line)
      -- En vertical no se salta de columna; en horizontal, a la fila más próxima.
      local valid = i ~= index and (wrap or along > 0) and (not vertical or across < 12)
      local cost = vertical and along * 100 + across or across * 100 + along
      if valid and (not score or cost < score) then
        best, score = i, cost
      end
    end
  end
  search(false)
  if not best and vertical then
    search(true) -- da la vuelta
  end
  return best or index
end

return M
