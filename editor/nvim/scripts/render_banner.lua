-- Renderizador 3D del banner: Pac-Man, cuatro fantasmas y el rótulo PACMAN.
--
--   nvim -l scripts/render_banner.lua             genera todos los tamaños
--   nvim -l scripts/render_banner.lua mediano     genera solo ese tamaño
--   nvim -l scripts/render_banner.lua mediano --ppm carpeta   además, imágenes
--
-- Campos de distancia recorridos con rayos en perspectiva. Cada celda guarda dos
-- píxeles (medio bloque superior e inferior) con un color de banner_colors.lua.
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, "S").source:sub(2))))
package.path = root .. "/lua/?.lua;" .. root .. "/lua/?/init.lua;" .. package.path
local colors = require("pacman.dashboard.banner_colors").list

local sin, cos, sqrt, abs, floor = math.sin, math.cos, math.sqrt, math.abs, math.floor
local max, min, pi, atan2 = math.max, math.min, math.pi, math.atan2
local TAU = 2 * pi

local FPS, FRAMES = 24, 62

-- ------------------------------------------------------------- materiales

local function rgb(hex)
  return tonumber(hex:sub(2, 3), 16) / 255,
    tonumber(hex:sub(4, 5), 16) / 255,
    tonumber(hex:sub(6, 7), 16) / 255
end

local ramps, flat = {}, {}
for i, c in ipairs(colors) do
  local r, g, b = rgb(c.hex)
  flat[i] = { r, g, b }
  ramps[c.name] = ramps[c.name] or {}
  table.insert(ramps[c.name], flat[i])
end
local BG = { rgb(require("pacman.theme.palette").bg) }

local GHOSTS = { "rojo", "rosa", "aqua", "lila" }
local PAC, MOUTH, EYE, PUPIL, PELLET, FLOOR = 1, 2, 3, 4, 5, 6
local GHOST, LETTER = 10, 20 -- 11..14 y 21..26
local MATERIAL = { "pacman", "rojo", "claro", "negro", "claro", "suelo" }
for i, name in ipairs(GHOSTS) do
  MATERIAL[GHOST + i] = name
end
for i, name in ipairs({ "rosa", "rosa", "morado", "morado", "lila", "lila" }) do
  MATERIAL[LETTER + i] = name
end

local function paint(m, l)
  if m == MOUTH then
    l = l * 0.45
  end
  local ramp = ramps[MATERIAL[m]]
  local pos = 1 + min(1, max(0, l)) * (#ramp - 1)
  local i = min(#ramp - 1, floor(pos))
  local a, b, t = ramp[i], ramp[i + 1], pos - i
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

-- ----------------------------------------------------------------- rótulo

local FONT = {
  { "####.", "##.##", "##.##", "####.", "##...", "##..." },
  { ".###.", "##.##", "##.##", "#####", "##.##", "##.##" },
  { ".####", "##...", "##...", "##...", "##...", ".####" },
  { "##...##", "###.###", "#######", "##.#.##", "##...##", "##...##" },
  { ".###.", "##.##", "##.##", "#####", "##.##", "##.##" },
  { "##..##", "###.##", "######", "##.###", "##..##", "##..##" },
}
local CELL, DEPTH, RES = 0.235, 0.34, 4 -- lado de cada cuadro, media profundidad

-- Distancia 2D al contorno de cada letra, muestreada en una rejilla.
local letters = {}
do
  local total = 0
  for _, g in ipairs(FONT) do
    total = total + #g[1] + 1
  end
  local at = -(total - 1) / 2
  for i, g in ipairs(FONT) do
    local w, h = #g[1], #g
    local boxes = {}
    for r, line in ipairs(g) do
      for c = 1, w do
        if line:sub(c, c) == "#" then
          boxes[#boxes + 1] = { c - 0.5 - w / 2, h / 2 - r + 0.5 }
        end
      end
    end
    local function outside(x, y)
      local best = 1e9
      for _, b in ipairs(boxes) do
        local dx, dy = max(0, abs(x - b[1]) - 0.5), max(0, abs(y - b[2]) - 0.5)
        best = min(best, sqrt(dx * dx + dy * dy))
      end
      return best
    end
    local grid, nx, ny = {}, (w + 2) * RES, (h + 2) * RES
    for j = 0, ny do
      for k = 0, nx do
        local x, y = k / RES - w / 2 - 1, j / RES - h / 2 - 1
        local d = outside(x, y)
        if d == 0 then -- dentro: distancia al hueco más cercano
          d = -0.5
          for s = 1, 4 do
            local e = s / 10
            if
              outside(x + e, y) > 0
              or outside(x - e, y) > 0
              or outside(x, y + e) > 0
              or outside(x, y - e) > 0
            then
              d = -(e - 0.05)
              break
            end
          end
        end
        grid[j * (nx + 1) + k] = d
      end
    end
    letters[i] = {
      x = (at + w / 2) * CELL,
      hw = w / 2 * CELL,
      hh = h / 2 * CELL,
      w = w,
      h = h,
      nx = nx,
      ny = ny,
      grid = grid,
    }
    at = at + w + 1
  end
end

local function letter(L, x, y, z)
  local qx, qy, qz = abs(x) - L.hw, abs(y) - L.hh, abs(z) - DEPTH
  local out = max(qx, qy, qz)
  if out > 0.12 then
    return out
  end
  local gx = min(L.nx - 0.001, max(0, (x / CELL + L.w / 2 + 1) * RES))
  local gy = min(L.ny - 0.001, max(0, (y / CELL + L.h / 2 + 1) * RES))
  local i, j = floor(gx), floor(gy)
  local u, v, row, g = gx - i, gy - j, L.nx + 1, L.grid
  local a = g[j * row + i] * (1 - u) + g[j * row + i + 1] * u
  local b = g[(j + 1) * row + i] * (1 - u) + g[(j + 1) * row + i + 1] * u
  local d = (a * (1 - v) + b * v) * CELL
  return max(d, qz)
end

-- ----------------------------------------------------------------- escena

local function clamp(x) return min(1, max(0, x)) end
local function out_cubic(x) return 1 - (1 - clamp(x)) ^ 3 end
local function smooth(x)
  x = clamp(x)
  return x * x * (3 - 2 * x)
end
local function out_back(x)
  x = clamp(x) - 1
  return 1 + 2.4 * x ^ 3 + 1.4 * x ^ 2
end

local PAC_R, PAC_Z = 1.02, 1.15
local PAC_END = 1.55
local GHOST_AT = { { -0.75, 0.55, 0.62 }, { -2.15, 0.2, 0.6 }, { -3.4, -0.2, 0.58 }, { -4.55, -0.6, 0.56 } }

-- t en [0, 1]: entra perseguido por la izquierda, las letras giran a su paso y
-- acaba mirando al frente. El último fotograma es la imagen fija.
local function scene(t)
  local s = { ghosts = {}, letters = {}, pellets = {} }
  local run = out_cubic(t / 0.72)
  local x = -8.4 + (PAC_END + 8.4) * run
  local turn = smooth((t - 0.5) / 0.34)
  local yaw = 0.06 + 0.44 * turn -- 0: perfil derecho; pi/2: de frente
  local stop = smooth((t - 0.74) / 0.16)
  local chew = abs(sin(x * 2.3))
  s.pac = {
    x = x,
    y = PAC_R + 0.06 + 0.05 * abs(sin(x * 2.3)) * (1 - stop),
    fx = cos(yaw),
    fz = sin(yaw),
    mouth = (0.12 + 0.62 * chew) * (1 - stop) + 0.6 * stop,
  }
  s.pac.cm, s.pac.sm = cos(s.pac.mouth), sin(s.pac.mouth)
  for i, g in ipairs(GHOST_AT) do
    local k = out_back((t - 0.05 - 0.035 * i) / 0.78)
    local look = smooth((t - 0.6) / 0.3)
    local a = 0.15 + 0.75 * look
    s.ghosts[i] = {
      x = -10.5 - i * 0.6 + (g[1] + 10.5 + i * 0.6) * k,
      y = 0.12 + 0.07 * sin(t * TAU * 2.5 + i * 1.7) * (1 - 0.6 * stop),
      z = g[2],
      r = g[3],
      fx = cos(a),
      fz = sin(a),
      wave = t * TAU * 3 + i,
    }
  end
  for i, L in ipairs(letters) do
    local start = 0.16 + 0.055 * i
    local k = clamp((t - start) / 0.3)
    if k > 0 then
      local e = out_back(k)
      local a = (1 - e) * pi * 0.9
      s.letters[#s.letters + 1] = {
        i = i,
        L = L,
        c = cos(a),
        s = sin(a),
        y = 2.98 - 0.7 * (1 - e),
        scale = 0.35 + 0.65 * smooth(k * 1.6),
      }
    end
  end
  for i = -6, 7 do
    local px = i * 0.86 + 0.3
    if px > x + 0.5 then
      s.pellets[#s.pellets + 1] = { px, i == 7 and 0.2 or 0.115 }
    end
  end
  return s
end

local LETTER_Z = -1.5

local function map(s, x, y, z)
  local d, m = 1e9, 0

  -- Pac-Man
  local p = s.pac
  local px, py, pz = x - p.x, y - p.y, z - PAC_Z
  local ball = sqrt(px * px + py * py + pz * pz) - PAC_R
  if ball < 0.4 then
    local f = px * p.fx + pz * p.fz -- adelante
    local side = -px * p.fz + pz * p.fx
    local wedge = (abs(py) * p.cm - (f + 0.12) * p.sm)
    local cut = max(ball, -wedge)
    d, m = cut, (-wedge > ball + 0.002) and MOUTH or PAC
    -- Ojos, algo salidos para que den volumen
    local ex, ey, ez = f - 0.44 * PAC_R, py - 0.62 * PAC_R, abs(side) - 0.52 * PAC_R
    local eye = sqrt(ex * ex + ey * ey + ez * ez) - 0.2 * PAC_R
    if eye < d then
      d, m = eye, PUPIL
    end
    ex, ey, ez = ex - 0.1, ey - 0.09, ez - 0.13
    local shine = sqrt(ex * ex + ey * ey + ez * ez) - 0.075 * PAC_R
    if shine < d then
      d, m = shine, EYE
    end
  else
    d, m = ball, PAC
  end

  -- Fantasmas
  for i = 1, #s.ghosts do
    local g = s.ghosts[i]
    local r = g.r
    local gx, gz = x - g.x, z - g.z
    local flat_d = sqrt(gx * gx + gz * gz)
    local gy = y - g.y - r * 1.05
    local bound = max(flat_d - r, abs(gy) - r * 1.12)
    if bound > 0.3 then
      if bound < d then
        d, m = bound, GHOST + i
      end
    else
      local body
      if gy > 0 then
        body = sqrt(flat_d * flat_d + gy * gy) - r
      else
        local ang = atan2(gx, gz)
        body = max(flat_d - r * (1 + 0.05 * -gy / r), -(gy + r * (0.95 + 0.11 * cos(ang * 7 + g.wave))))
      end
      body = body * 0.8
      if body < d then
        d, m = body, GHOST + i
      end
      local f, side = gx * g.fx + gz * g.fz, abs(-gx * g.fz + gz * g.fx) - r * 0.4
      local ex, ey = f - r * 0.78, gy - r * 0.18
      local eye = sqrt(ex * ex + (ey * 0.8) ^ 2 + side * side) - r * 0.29
      if eye < d then
        d, m = eye, EYE
      end
      ex = f - r * 0.98
      local pupil = sqrt(ex * ex + ey * ey + side * side) - r * 0.155
      if pupil < d then
        d, m = pupil, PUPIL
      end
    end
  end

  -- Rótulo
  if z < LETTER_Z + 1.4 then
    for i = 1, #s.letters do
      local o = s.letters[i]
      local lx, lz = x - o.L.x * 1.12, z - LETTER_Z
      local ly = (y - o.y) / o.scale
      lx, lz = (lx * o.c - lz * o.s) / o.scale, (lx * o.s + lz * o.c) / o.scale
      local ld = letter(o.L, lx, ly, lz) * o.scale * 0.9
      if ld < d then
        d, m = ld, LETTER + o.i
      end
    end
  elseif #s.letters > 0 then
    d = min(d, z - LETTER_Z - 1.0)
  end

  -- Puntos
  for i = 1, #s.pellets do
    local b = s.pellets[i]
    local bx, by, bz = x - b[1], y - 0.62, z - PAC_Z
    local bd = sqrt(bx * bx + by * by + bz * bz) - b[2]
    if bd < d then
      d, m = bd, PELLET
    end
  end
  return d, m
end

-- ----------------------------------------------------------------- cámara

local CAM_Y, CAM_Z, LOOK_Y = 2.55, 10.6, 1.72
local FY, FZ = LOOK_Y - CAM_Y, -CAM_Z
do
  local l = sqrt(FY * FY + FZ * FZ)
  FY, FZ = FY / l, FZ / l
end
local LX, LY, LZ = -0.5, 0.68, 0.54

local function trace(s, dx, dy, dz)
  local ox, oy, oz = 0, CAM_Y, CAM_Z
  local t, limit = 6, 15
  for _ = 1, 90 do
    local x, y, z = ox + dx * t, oy + dy * t, oz + dz * t
    local d, m = map(s, x, y, z)
    if d < 0.004 then
      local e = 0.01
      local nx = map(s, x + e, y, z) - map(s, x - e, y, z)
      local ny = map(s, x, y + e, z) - map(s, x, y - e, z)
      local nz = map(s, x, y, z + e) - map(s, x, y, z - e)
      local l = sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
      nx, ny, nz = nx / l, ny / l, nz / l
      if m == EYE then
        return m, 0.55 + 0.45 * max(0, nx * LX + ny * LY + nz * LZ)
      end
      local dif = max(0, nx * LX + ny * LY + nz * LZ)
      if dif > 0 then
        local st = 0.08
        for _ = 1, 20 do
          local sd = map(s, x + LX * st, y + LY * st, z + LZ * st)
          if sd < 0.008 then
            dif = dif * 0.3
            break
          end
          st = st + max(sd, 0.05)
          if st > 3.5 then
            break
          end
        end
      end
      local ao = clamp(map(s, x + nx * 0.2, y + ny * 0.2, z + nz * 0.2) / 0.2)
      local facing = max(0, -(nx * dx + ny * dy + nz * dz))
      local hx, hy, hz = LX - dx, LY - dy, LZ - dz
      local hl = sqrt(hx * hx + hy * hy + hz * hz)
      local spec = max(0, (nx * hx + ny * hy + nz * hz) / hl) ^ 40
      local bounce = max(0, -ny) * 0.1
      local lum = (0.14 + 0.6 * dif) * (0.5 + 0.5 * ao) + 0.14 * (1 - facing) ^ 3 + bounce
      if m == PELLET then
        lum = lum + 0.25
      elseif m > LETTER then
        -- Frente claro con degradado; cantos oscuros para marcar el grosor.
        lum = nz > 0.75 and 0.5 + 0.3 * clamp((y - 2.3) / 1.4) or lum * 0.75 + 0.35 * max(0, ny)
      end
      return m, lum + 0.4 * spec * (m == MOUTH and 0 or 1)
    end
    t = t + d * 0.95
    if t > limit then
      break
    end
  end
end

-- Suelo: rejilla en perspectiva que se pierde a lo lejos, con sombras.
local function floor_at(s, dx, dy, dz, foot)
  if dy >= 0 then
    return
  end
  local t = -CAM_Y / dy
  local x, z = dx * t, CAM_Z + dz * t
  if z < -3.2 or z > 3.4 then
    return
  end
  local fade = smooth((z + 3.2) / 3) * smooth((6.6 - abs(x)) / 2.2) * smooth((3.4 - z) / 0.7)
  if fade <= 0.02 then
    return
  end
  local w = foot * t
  local gx = abs((x / 1.1 + 0.5) % 1 - 0.5) * 1.1
  local gz = abs((z / 1.1 + 0.5) % 1 - 0.5) * 1.1
  local line = max(clamp(1 - gx / (w * 0.75)), clamp(1 - gz / (w * 2.2)))
  local shadow, st = 1, 0.05
  for _ = 1, 18 do
    local sd = map(s, x + LX * st, LY * st, z + LZ * st)
    if sd < 0.01 then
      shadow = 0
      break
    end
    shadow = min(shadow, 5 * sd / st)
    st = st + max(sd, 0.06)
    if st > 4 then
      break
    end
  end
  return line * fade * (0.35 + 0.65 * shadow), (1 - shadow) * fade
end

-- ---------------------------------------------------------------- dibujo

local AA = 3
-- Las celdas reales miden entre 2 y 2,4 veces más de alto que de ancho.
local PIXEL = 1.1

local function nearest(r, g, b)
  local best, at = (r - BG[1]) ^ 2 * 2 + (g - BG[2]) ^ 2 * 3 + (b - BG[3]) ^ 2 * 2, 0
  for i, c in ipairs(flat) do
    local d = (r - c[1]) ^ 2 * 2 + (g - c[2]) ^ 2 * 3 + (b - c[3]) ^ 2 * 2
    if d < best then
      best, at = d, i
    end
  end
  return at
end

local function render(t, cols, rows, zoom, down)
  local s = scene(t)
  if down then
    s.letters = {}
  end
  local h = rows * 2
  local k = zoom / cols
  local pixels = {}
  for j = 0, h - 1 do
    for i = 0, cols - 1 do
      local r, g, b, n = 0, 0, 0, AA * AA
      for a = 0, n - 1 do
        local u = (i + (a % AA + 0.5) / AA - cols / 2) * k
        local v = (h / 2 - j - (floor(a / AA) + 0.5) / AA) * k * PIXEL - (down or 0)
        local dx, dy, dz = u, v * -FZ + FY, v * FY + FZ
        local l = sqrt(dx * dx + dy * dy + dz * dz)
        dx, dy, dz = dx / l, dy / l, dz / l
        local m, lum = trace(s, dx, dy, dz)
        local cr, cg, cb = BG[1], BG[2], BG[3]
        if m then
          cr, cg, cb = paint(m, lum)
        else
          local line, shadow = floor_at(s, dx, dy, dz, k)
          if line then
            local fr, fg, fb = paint(FLOOR, 0.25 + 0.75 * line)
            local dark = 1 - 0.45 * shadow
            cr, cg, cb = cr * dark, cg * dark, cb * dark
            cr, cg, cb = cr + (fr - cr) * line, cg + (fg - cg) * line, cb + (fb - cb) * line
          end
        end
        r, g, b = r + cr, g + cg, b + cb
      end
      pixels[j * cols + i] = nearest(r / n, g / n, b / n)
    end
  end
  return pixels
end

-- Tramos de 3 bytes: color superior, color inferior y longitud.
local function encode(pixels, cols, rows)
  local out = {}
  for r = 0, rows - 1 do
    local runs, last, count = {}, nil, 0
    local function flush()
      if last and count > 0 then
        runs[#runs + 1] = last .. string.char(47 + count)
      end
    end
    for c = 0, cols - 1 do
      local code = string.char(32 + pixels[r * 2 * cols + c], 32 + pixels[(r * 2 + 1) * cols + c])
      if code == last and count < 78 then
        count = count + 1
      else
        flush()
        last, count = code, 1
      end
    end
    if last ~= "  " then
      flush()
    end
    out[#out + 1] = table.concat(runs)
  end
  return out
end

local function ppm(path, pixels, cols, h)
  local f = assert(io.open(path, "wb"))
  f:write(("P6 %d %d 255\n"):format(cols, h))
  for i = 0, cols * h - 1 do
    local c = flat[pixels[i]] or BG
    f:write(string.char(floor(c[1] * 255 + 0.5), floor(c[2] * 255 + 0.5), floor(c[3] * 255 + 0.5)))
  end
  f:close()
end

-- columnas, filas, ancho del campo de visión y desplazamiento vertical
local SIZES = {
  grande = { 112, 23, 1.1 },
  mediano = { 84, 17, 1.1 },
  pequeno = { 64, 13, 1.1 },
  mini = { 42, 8, 1.0, 0.13 }, -- encuadre bajo, sin rótulo
}
local only, images, single
for i = 1, #arg do
  if arg[i] == "--ppm" then
    images = arg[i + 1]
  elseif arg[i] == "--solo" then
    single = tonumber(arg[i + 1])
  elseif SIZES[arg[i]] then
    only = arg[i]
  end
end

local dir = root .. "/lua/pacman/dashboard/frames"
vim.fn.mkdir(dir, "p")
for name, v in pairs(SIZES) do
  if not only or only == name then
    local cols, rows = v[1], v[2]
    local lines = { ("%d %d %d %d"):format(cols, rows, FPS, FRAMES) }
    for f = single or 0, single or FRAMES - 1 do
      local pixels = render(f / (FRAMES - 1), cols, rows, v[3], v[4])
      vim.list_extend(lines, encode(pixels, cols, rows))
      if images then
        ppm(("%s/%s_%02d.ppm"):format(images, name, f), pixels, cols, rows * 2)
      end
    end
    if not single then
      local path = dir .. "/banner_" .. name .. ".txt"
      vim.fn.writefile(lines, path)
      print(("%s: %d fotogramas, %d KB"):format(name, FRAMES, vim.fn.getfsize(path) / 1024))
    end
  end
end
