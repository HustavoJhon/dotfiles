-- Lee los fotogramas del banner y los convierte en trozos de texto virtual.
-- Cada celda es un medio bloque: dos píxeles, uno en el texto y otro en el fondo.
local colors = require("pacman.dashboard.banner_colors").list

local M = {}

local used = {} -- grupos ya creados: nombre -> { color superior, color inferior }

local function define(name, pair)
  local fg, bg = colors[pair[1]], colors[pair[2]]
  vim.api.nvim_set_hl(0, name, {
    fg = fg.hex,
    ctermfg = fg.cterm,
    bg = bg and bg.hex,
    ctermbg = bg and bg.cterm,
  })
end

-- Un cambio de tema borra los grupos: se vuelven a crear los ya usados.
function M.set_highlights()
  for name, pair in pairs(used) do
    define(name, pair)
  end
end

local function group(fg, bg)
  local name = ("PacmanArt_%d_%d"):format(fg, bg)
  if not used[name] then
    used[name] = { fg, bg }
    define(name, used[name])
  end
  return name
end

local chunk_cache = {} -- fila codificada -> trozos; muchas filas se repiten

function M.decode(row)
  local chunks = chunk_cache[row]
  if chunks then
    return chunks
  end
  chunks = {}
  for i = 1, #row, 3 do
    local top, bottom, count = row:byte(i) - 32, row:byte(i + 1) - 32, row:byte(i + 2) - 47
    -- El color 0 es el fondo de la terminal y se deja sin pintar.
    if top == 0 and bottom == 0 then
      chunks[#chunks + 1] = { (" "):rep(count) }
    elseif top == 0 then
      chunks[#chunks + 1] = { ("▄"):rep(count), group(bottom, 0) }
    elseif top == bottom then
      chunks[#chunks + 1] = { ("█"):rep(count), group(top, 0) }
    else
      chunks[#chunks + 1] = { ("▀"):rep(count), group(top, bottom) }
    end
  end
  chunk_cache[row] = chunks
  return chunks
end

local sprites = {}
local dir = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)) .. "/frames/banner_"

-- Columnas y filas sin leer todos los fotogramas.
function M.size(name)
  local file = assert(io.open(dir .. name .. ".txt"))
  local cols, rows = file:read("*l"):match("(%d+) (%d+)")
  file:close()
  return tonumber(cols), tonumber(rows)
end

---@param name "grande"|"mediano"|"pequeno"|"mini"
function M.load(name)
  if sprites[name] then
    return sprites[name]
  end
  local lines = vim.fn.readfile(dir .. name .. ".txt")
  local cols, rows, fps, count = lines[1]:match("(%d+) (%d+) (%d+) (%d+)")
  sprites[name] = {
    cols = tonumber(cols),
    rows = tonumber(rows),
    fps = tonumber(fps),
    count = tonumber(count),
    lines = lines,
  }
  return sprites[name]
end

function M.row(sprite, frame, r) return sprite.lines[1 + frame * sprite.rows + r] end

-- Libera los fotogramas al cerrar el dashboard.
function M.unload()
  sprites, chunk_cache = {}, {}
end

return M
