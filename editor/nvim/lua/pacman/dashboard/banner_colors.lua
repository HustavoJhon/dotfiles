-- Paleta del banner, compartida por el renderizador y el dashboard. Cada color
-- ocupa un carácter en los fotogramas, a partir de "!"; el espacio es el fondo.
local p = require("pacman.theme.palette")

local function mix(a, b, t)
  local out = {}
  for i = 1, 3 do
    local x, y = tonumber(a:sub(i * 2, i * 2 + 1), 16), tonumber(b:sub(i * 2, i * 2 + 1), 16)
    out[i] = math.floor(x + (y - x) * t + 0.5)
  end
  return ("#%02x%02x%02x"):format(unpack(out))
end

-- Rampa: sombra, color y brillo, en `n` pasos. `cterm` son los dos tonos para
-- terminales de 16 colores.
local RAMPS = {
  { name = "pacman", n = 13, from = "#4a3512", mid = p.yellow, to = "#fff6c4", cterm = { 3, 11 } },
  { name = "rojo", n = 9, from = "#45201d", mid = p.red, to = "#ffc2b0", cterm = { 1, 9 } },
  { name = "rosa", n = 10, from = "#452b35", mid = p.pink, to = "#ffe0ea", cterm = { 5, 13 } },
  { name = "aqua", n = 9, from = "#2c3f34", mid = p.aqua, to = "#e0ffe6", cterm = { 6, 14 } },
  { name = "morado", n = 10, from = "#3a2536", mid = p.purple, to = "#f3b8dc", cterm = { 5, 13 } },
  { name = "lila", n = 10, from = "#372f44", mid = p.lilac, to = "#f8efff", cterm = { 5, 13 } },
  { name = "claro", n = 6, from = p.bg3, mid = p.fg_soft, to = "#ffffff", cterm = { 7, 15 } },
  { name = "suelo", n = 7, from = "#2c292c", mid = "#4b3649", to = "#8a5478", cterm = { 8, 5 } },
  { name = "negro", n = 2, from = "#141314", mid = "#1b191b", to = "#232123", cterm = { 0, 0 } },
}

local M = { list = {} }

for _, r in ipairs(RAMPS) do
  for i = 1, r.n do
    local t = (i - 1) / (r.n - 1)
    M.list[#M.list + 1] = {
      hex = t < 0.6 and mix(r.from, r.mid, t / 0.6) or mix(r.mid, r.to, (t - 0.6) / 0.4),
      cterm = r.cterm[t < 0.45 and 1 or 2],
      name = r.name,
    }
  end
end
assert(#M.list <= 93, "no caben más colores en un carácter")

return M
