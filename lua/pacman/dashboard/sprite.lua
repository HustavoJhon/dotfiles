-- Lee los fotogramas precalculados y los convierte en trozos de texto virtual.
local palette = require("pacman.theme.palette")
local blend = require("pacman.theme").blend

local M = {}

local LEVELS = 12
local GLYPHS = { "·", ":", "~", "+", "=", "x", "*", "o", "%", "#", "@", "@" }

-- Rampa de luz por material: sombra, tono medio y brillo.
local RAMPS = {
  a = { "#2b1f33", "#7a4a78", "#d9b8ec" }, -- cuerpo
  b = { "#6b5d52", "#e2d0a8", "#fffaea" }, -- vientre
  c = { "#7a3410", palette.orange, "#ffd27a" }, -- pico y pies
  d = { "#6e3348", palette.pink, "#ffd3df" }, -- bufanda
  e = { "#8a5a10", palette.yellow, "#fff3b0" }, -- pac-man
  f = { "#54406f", palette.lilac, "#f3e8ff" }, -- fantasma
  g = { palette.fg_dim, palette.fg_soft, palette.fg_bright }, -- puntos
  k = { palette.fg_dim, palette.fg_soft, palette.fg_bright }, -- puntos por delante de un cuerpo
  h = { palette.fg_soft, palette.fg_bright, "#ffffff" }, -- ojos del fantasma
  i = { "#141617", palette.bg_dark, "#8f8a99" }, -- pupilas
  j = { "#302e2e", "#463f44", "#5d5059" }, -- sombra en el suelo
}

local function ramp(colors, t)
  if t < 0.55 then
    return blend(colors[1], colors[2], t / 0.55)
  end
  return blend(colors[2], colors[3], (t - 0.55) / 0.45)
end

function M.set_highlights()
  for letter, colors in pairs(RAMPS) do
    for level = 1, LEVELS do
      local color = ramp(colors, (level - 1) / (LEVELS - 1))
      local hl = { fg = color }
      if letter ~= "g" and letter ~= "j" then
        -- El fondo da volumen; el carácter, algo más claro, da textura.
        hl.bg = letter == "k" and palette.plum or blend(color, palette.bg_dark, 0.3)
      end
      vim.api.nvim_set_hl(0, "PacmanArt_" .. letter .. level, hl)
    end
  end
end

local chunk_cache = {} -- fila codificada -> trozos; muchas filas se repiten

local function decode(row)
  local chunks = chunk_cache[row]
  if chunks then
    return chunks
  end
  chunks = {}
  for i = 1, #row, 3 do
    local letter, level, count = row:sub(i, i), row:byte(i + 1) - 64, row:byte(i + 2) - 47
    if letter == "." then
      chunks[#chunks + 1] = { (" "):rep(count) }
    elseif letter == "g" or letter == "k" then
      chunks[#chunks + 1] = { ("•"):rep(count), "PacmanArt_" .. letter .. level }
    elseif letter == "j" then
      chunks[#chunks + 1] = { ("░"):rep(count), "PacmanArt_j" .. level }
    else
      chunks[#chunks + 1] = { GLYPHS[level]:rep(count), "PacmanArt_" .. letter .. level }
    end
  end
  chunk_cache[row] = chunks
  return chunks
end

local sprites = {}
local dir = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)) .. "/frames/"

-- Columnas y filas sin leer todos los fotogramas.
function M.size(name)
  local file = assert(io.open(dir .. name .. ".txt"))
  local cols, rows = file:read("*l"):match("(%d+) (%d+)")
  file:close()
  return tonumber(cols), tonumber(rows)
end

---@param name "grande"|"mediano"|"mini"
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

M.decode = decode

-- Libera los fotogramas al cerrar el dashboard.
function M.unload()
  sprites, chunk_cache = {}, {}
end

return M
