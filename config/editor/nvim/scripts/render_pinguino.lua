-- Renderizador 3D del pingüino. Precalcula los fotogramas del dashboard.
--
--   nvim -l scripts/render_pinguino.lua            genera todos los tamaños
--   nvim -l scripts/render_pinguino.lua mediano    genera solo ese tamaño
--
-- La escena se define con campos de distancia (SDF) y se recorre con rayos
-- ortograficos. Cada celda guarda material + nivel de luz; el carácter y el
-- color final los decide lua/pacman/dashboard/sprite.lua.

local sin, cos, sqrt, abs, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.pi
local TAU = 2 * pi

local LEVELS = 12
-- Materiales: cuerpo, vientre, naranja, bufanda, pacman, fantasma, ojo, pupila, suelo
local BODY, BELLY, ORANGE, SCARF, PAC, GHOST = 1, 2, 3, 4, 5, 6
local EYE, PUPIL, FLOOR = 8, 9, 10 -- el 7 (letra "g") son los puntos
local LETTER = "abcdefghij" -- "k" es un punto dibujado sobre un cuerpo

local function ellipsoid(x, y, z, a, b, c)
  local px, py, pz = x / a, y / b, z / c
  local k0 = sqrt(px * px + py * py + pz * pz)
  px, py, pz = px / a, py / b, pz / c
  local k1 = sqrt(px * px + py * py + pz * pz)
  if k1 < 1e-6 then
    return -min(a, b, c)
  end
  return k0 * (k0 - 1) / k1
end

local function sphere(x, y, z, r) return sqrt(x * x + y * y + z * z) - r end

local function smin(a, b, k)
  local h = max(k - abs(a - b), 0) / k
  return min(a, b) - h * h * k * 0.25
end

local ORBIT_R, ORBIT_Y, PELLETS = 1.3, -0.42, 14

-- Estado de la escena para t en [0, 1); todo es periodico para cerrar el bucle.
local function scene(t)
  local s = {}
  -- Gira completo, pero se demora cuando mira al frente.
  local yaw = TAU * t - 0.72 * sin(TAU * t)
  s.cy, s.sy = cos(yaw), sin(yaw)
  s.bob = 0.035 * abs(sin(TAU * t * 4))
  s.roll = 0.05 * sin(TAU * t * 4)
  s.cr, s.sr = cos(s.roll), sin(s.roll)
  s.flap = 0.34 + 0.2 * sin(TAU * t * 8)
  s.blink = (t > 0.055 and t < 0.08) or (t > 0.93 and t < 0.95)
  s.pac = TAU * (0.18 - t)
  s.mouth = 0.16 + 0.66 * abs(sin(TAU * t * PELLETS / 2))
  s.ghost = s.pac + 0.86
  s.pellets = {}
  for i = 1, PELLETS do
    local a = TAU * i / PELLETS
    local ahead = (s.pac - a) % TAU -- distancia que falta para comerlo
    local size = min(1, max(0, (TAU - 1.5 - ahead) / 0.5))
    if size > 0 and ahead > 0.1 then
      s.pellets[#s.pellets + 1] = { ORBIT_R * sin(a), ORBIT_Y, ORBIT_R * cos(a), size }
    end
  end
  return s
end

local function map(s, x, y, z)
  local d, m = 1e9, 0
  local function add(nd, nm)
    if nd < d then
      d, m = nd, nm
    end
  end

  -- Personajes en orbita
  do
    local a = s.pac
    local px, py, pz = x - ORBIT_R * sin(a), y - ORBIT_Y, z - ORBIT_R * cos(a)
    local ball = sphere(px, py, pz, 0.33)
    if ball < 0.5 then
      local fwd = -(px * cos(a) - pz * sin(a)) -- avanza hacia angulos decrecientes
      local wedge = abs(py) * cos(s.mouth) - fwd * sin(s.mouth)
      ball = max(ball, -wedge)
    end
    add(ball, PAC)

    a = s.ghost
    px, py, pz = x - ORBIT_R * sin(a), y - ORBIT_Y, z - ORBIT_R * cos(a)
    local r = sqrt(px * px + pz * pz)
    if r < 0.8 then
      local gd
      if py > 0.02 then
        gd = sphere(px, py - 0.02, pz, 0.27)
      else
        local ang = math.atan2(px, pz)
        gd = max(r - 0.27, -(py + 0.27 + 0.05 * cos(ang * 6)))
      end
      add(gd * 0.85, GHOST)
      local tx, tz = -cos(a), sin(a) -- tangente: mira a Pac-Man
      local nx, nz = sin(a), cos(a)
      for side = -1, 1, 2 do
        local ex = px - tx * 0.22 - nx * 0.11 * side
        local ez = pz - tz * 0.22 - nz * 0.11 * side
        add(sphere(ex, py - 0.06, ez, 0.085), EYE)
      end
    else
      add(r - 0.3, GHOST)
    end
  end

  -- Pingüino en su espacio local
  y = y - s.bob
  x, z = x * s.cy - z * s.sy, x * s.sy + z * s.cy
  x, y = x * s.cr + y * s.sr, -x * s.sr + y * s.cr

  local bound = ellipsoid(x, y - 0.2, z, 1.15, 1.4, 0.95)
  if bound > 0.4 then
    add(bound, BODY)
    return d, m
  end

  local body = ellipsoid(x, y + 0.08, z, 0.64, 0.86, 0.56)
  local head = ellipsoid(x, y - 0.93, z - 0.02, 0.45, 0.43, 0.43)
  local tail = ellipsoid(x, y + 0.72, z + 0.52, 0.16, 0.1, 0.24)
  local torso = smin(smin(body, head, 0.22), tail, 0.15)
  local skin = BODY
  if z > 0 then
    local bx, by = x / 0.45, (y + 0.16) / 0.66
    if bx * bx + by * by < 1 then
      skin = BELLY
    end
    -- Antifaz claro: dos lobulos sobre los ojos y mejillas
    local fx, fy = (abs(x) - 0.17) / 0.2, (y - 0.97) / 0.25
    if fx * fx + fy * fy < 1 then
      skin = BELLY
    end
  end
  add(torso, skin)

  -- Alas
  local ax = abs(x) - 0.6
  local ay = y - 0.42
  local cf, sf = cos(s.flap), sin(s.flap)
  local wx, wy = ax * cf + ay * sf, -ax * sf + ay * cf
  add(ellipsoid(wx - 0.02, wy + 0.42, z, 0.1, 0.5, 0.25), BODY)

  -- Pies y pico
  add(ellipsoid(abs(x) - 0.27, y + 0.93, z - 0.24, 0.21, 0.09, 0.33), ORANGE)
  add(ellipsoid(x, y - 0.84, z - 0.5, 0.15, 0.085, 0.24), ORANGE)

  -- Bufanda con una punta colgando
  local ring = sqrt(x * x + z * z) - 0.43
  local ry = y - 0.55
  add(sqrt(ring * ring + ry * ry) - 0.115, SCARF)
  add(ellipsoid(x - 0.27, y - 0.27, z - 0.53, 0.115, 0.3, 0.07), SCARF)

  -- Ojos
  if not s.blink then
    add(sphere(abs(x) - 0.17, y - 1.0, z - 0.415, 0.072), PUPIL)
  end
  return d, m
end

local PITCH = 0.24
local CP, SP = cos(PITCH), sin(PITCH)
local LX, LY, LZ = -0.48, 0.66, 0.58

local function shade(s, sx, sy)
  local dx, dy, dz = 0, -SP, -CP
  local ox, oy, oz = sx - dx * 4, sy * CP - dy * 4, -sy * SP - dz * 4
  local t = 0
  for _ = 1, 72 do
    local x, y, z = ox + dx * t, oy + dy * t, oz + dz * t
    local d, m = map(s, x, y, z)
    if d < 0.004 then
      local e = 0.012
      local nx = map(s, x + e, y, z) - map(s, x - e, y, z)
      local ny = map(s, x, y + e, z) - map(s, x, y - e, z)
      local nz = map(s, x, y, z + e) - map(s, x, y, z - e)
      local l = sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
      nx, ny, nz = nx / l, ny / l, nz / l
      local dif = max(0, nx * LX + ny * LY + nz * LZ)
      -- Sombra proyectada
      if dif > 0 then
        local st = 0.06
        for _ = 1, 22 do
          local sd = map(s, x + LX * st, y + LY * st, z + LZ * st)
          if sd < 0.006 then
            dif = dif * 0.35
            break
          end
          st = st + max(sd, 0.03)
          if st > 2.6 then
            break
          end
        end
      end
      local ao = min(1, max(0, map(s, x + nx * 0.14, y + ny * 0.14, z + nz * 0.14) / 0.14))
      local facing = max(0, -(nx * dx + ny * dy + nz * dz))
      local rim = (1 - facing) ^ 3
      local hx, hy, hz = LX - dx, LY - dy, LZ - dz
      local hl = sqrt(hx * hx + hy * hy + hz * hz)
      local spec = max(0, (nx * hx + ny * hy + nz * hz) / hl) ^ 26
      local lum = (0.2 + 0.68 * dif) * (0.55 + 0.45 * ao) + 0.2 * rim + 0.3 * spec
      return m, min(1, max(0, lum)), t
    end
    t = t + d * 0.92
    if t > 9 then
      break
    end
  end
  -- Sombra en el suelo
  local ft = (-1.04 - oy) / dy
  local fx, fz = ox + dx * ft, oz + dz * ft
  local r = sqrt((fx + 0.0) ^ 2 + (fz + 0.05) ^ 2)
  if r < 0.92 then
    return FLOOR, 1 - r / 0.92, ft
  end
end

-- cols/rows en celdas; una celda mide el doble de alto que de ancho.
local function render(t, cols, rows, unit, cy)
  local s, out = scene(t), {}
  -- Los puntos se proyectan a una sola celda, con prueba de profundidad.
  local dots = {}
  for _, p in ipairs(s.pellets) do
    local v = p[2] * CP - p[3] * SP
    local c = math.floor(p[1] / unit + cols / 2) + 1
    local r = math.floor((cy - v) / (unit * 2) + rows / 2) + 1
    local depth = 4 - (p[2] * SP + p[3] * CP)
    local front = (p[3] / ORBIT_R + 1) / 2
    dots[r * 1000 + c] = { depth, min(LEVELS, math.floor((0.25 + 0.75 * front) * p[4] * LEVELS) + 1) }
  end
  local SX, SY = 2, 3
  for r = 1, rows do
    local runs, last, count = {}, nil, 0
    local function push(code)
      if code == last then
        count = count + 1
      else
        if last then
          runs[#runs + 1] = last .. string.char(47 + count)
        end
        last, count = code, 1
      end
    end
    for c = 1, cols do
      local hits, lum, near = {}, {}, {}
      for i = 0, SX * SY - 1 do
        local u = (c - 1 + (i % SX + 0.5) / SX - cols / 2) * unit
        local v = cy - (r - 1 + (math.floor(i / SX) + 0.5) / SY - rows / 2) * unit * 2
        local m, l, depth = shade(s, u, v)
        if m then
          hits[m] = (hits[m] or 0) + 1
          lum[m] = (lum[m] or 0) + l
          near[m] = min(near[m] or 1e9, depth)
        end
      end
      local best, score, solid = nil, 0, 0
      for m, n in pairs(hits) do
        if m ~= FLOOR then
          solid = solid + n
        end
        -- Los detalles pequenos ganan prioridad para no perderse.
        local w = n * ((m == PUPIL or m == EYE) and 2.2 or m == FLOOR and 0.5 or 1)
        if w > score then
          best, score = m, w
        end
      end
      local dot = dots[r * 1000 + c]
      if dot and (solid < 2 or dot[1] < near[best]) then
        push((solid < 2 and "g" or "k") .. string.char(64 + dot[2]))
      elseif best and (best == FLOOR or solid >= 2) then
        local l = lum[best] / hits[best]
        if best ~= FLOOR and solid < 4 then
          l = l * 0.6 -- borde suavizado
        end
        local lvl = min(LEVELS, max(1, math.floor(l * LEVELS) + 1))
        push(LETTER:sub(best, best) .. string.char(64 + lvl))
      else
        push("..")
      end
    end
    if last ~= ".." then
      runs[#runs + 1] = last .. string.char(47 + count)
    end
    out[#out + 1] = table.concat(runs)
  end
  return out
end

local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, "S").source:sub(2))))
local dir = root .. "/lua/pacman/dashboard/frames"
vim.fn.mkdir(dir, "p")

-- Formato: "cols filas fps fotogramas" y despues una línea por fila.
-- Cada tramo ocupa 3 bytes: material, nivel de luz y longitud.
local function write(name, cols, rows, fps, count, unit, cy)
  local lines = { ("%d %d %d %d"):format(cols, rows, fps, count) }
  for f = 0, count - 1 do
    vim.list_extend(lines, render(f / count, cols, rows, unit, cy))
  end
  vim.fn.writefile(lines, dir .. "/" .. name)
  print(("%s: %d fotogramas, %d KB"):format(name, count, vim.fn.getfsize(dir .. "/" .. name) / 1024))
end

local SIZES = {
  grande = { 66, 28, 98, 0.0505 },
  mediano = { 48, 20, 98, 0.0695 },
  mini = { 30, 12, 1, 0.112 },
}
local only = arg and arg[1]
for name, v in pairs(SIZES) do
  if not only or only == name then
    write(name .. ".txt", v[1], v[2], 14, v[3], v[4], 0.17)
  end
end
