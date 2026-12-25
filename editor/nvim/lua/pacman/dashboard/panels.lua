-- Contenido de los paneles en vivo. Cada función recibe los datos, el ancho y
-- el número de filas, y devuelve filas de trozos { texto, grupo }.
local M = {}

local strwidth = vim.api.nvim_strwidth

function M.width(row)
  local w = 0
  for _, chunk in ipairs(row) do
    w = w + strwidth(chunk[1])
  end
  return w
end

function M.cut(text, w)
  if strwidth(text) <= w then
    return text
  end
  if w < 1 then
    return ""
  end
  local n = math.min(vim.fn.strchars(text), w - 1)
  while n > 0 and strwidth(vim.fn.strcharpart(text, 0, n)) > w - 1 do
    n = n - 1
  end
  return vim.fn.strcharpart(text, 0, n) .. "…"
end

-- Recorta o rellena la fila hasta ocupar exactamente w columnas.
function M.fit(row, w)
  local out, used = {}, 0
  for _, chunk in ipairs(row) do
    local text = M.cut(chunk[1], w - used)
    if text ~= "" then
      out[#out + 1] = { text, chunk[2] }
      used = used + strwidth(text)
    end
    if text ~= chunk[1] then
      break
    end
  end
  if used < w then
    out[#out + 1] = { (" "):rep(w - used) }
  end
  return out
end

-- Izquierda y derecha en la misma fila; si no caben, cede la izquierda.
local function split(left, right, w)
  local row = M.fit(left, math.max(0, w - M.width(right) - 1))
  row[#row + 1] = { " " }
  return vim.list_extend(row, right)
end

local function heat(value)
  return value >= 0.9 and "PacmanRed" or value >= 0.75 and "PacmanOrange" or "PacmanPink"
end

---@param value number de 0 a 1
function M.bar(value, w)
  value = math.min(1, math.max(0, value))
  local full = math.floor(value * w + 0.5)
  return { { ("━"):rep(full), heat(value) }, { ("━"):rep(w - full), "PacmanRule" } }
end

local LEVELS = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }
---@param values number[] de 0 a 1; el último es el más reciente
function M.spark(values, w)
  local row = { { ("▁"):rep(math.max(0, w - #values)), "PacmanRule" } }
  for i = math.max(1, #values - w + 1), #values do
    local v = values[i]
    row[#row + 1] = { LEVELS[math.min(8, math.floor(v * 8) + 1)], heat(v) }
  end
  return row
end

local function gib(bytes, digits) return ("%." .. digits .. "f"):format(bytes / 1024 ^ 3) end

function M.size(bytes)
  if bytes >= 1024 ^ 3 then
    return gib(bytes, 1) .. " G"
  end
  return ("%.0f M"):format(bytes / 1024 ^ 2)
end

function M.span(seconds)
  local min = math.floor(seconds / 60)
  if min < 60 then
    return min .. " min"
  elseif min < 24 * 60 then
    return ("%d h"):format(min / 60)
  end
  return ("%d d"):format(min / 1440)
end

local WAIT = { { { "…", "PacmanDim" } } }

local function meter(label, value, text, w)
  local room = w - 6 - 13
  local row = { { ("%-6s"):format(label), "PacmanIcon" } }
  vim.list_extend(row, M.bar(value or 0, room))
  row[#row + 1] = { (" "):rep(13 - strwidth(text)) .. text, "PacmanText" }
  return row
end

M.live = {}

-- `shown` lleva los valores suavizados que se desplazan hacia los reales.
function M.live.sistema(d, w)
  local s, shown = d.system, d.shown
  if not s then
    return WAIT
  end
  local cpu = s.cpu and ("%d %%"):format(s.cpu * 100 + 0.5) or "…"
  if s.temp then
    cpu = ("%.0f° · "):format(s.temp) .. cpu
  end
  local rows = {
    meter("CPU", shown.cpu, cpu, w),
    vim.list_extend({ { "      " } }, M.spark(d.history, w - 6)),
    meter("RAM", shown.mem, gib(s.mem_used, 1) .. "/" .. gib(s.mem_total, 1) .. " G", w),
  }
  if s.disk_total then
    rows[#rows + 1] =
      meter("Disco", shown.disk, gib(s.disk_used, 0) .. "/" .. gib(s.disk_total, 0) .. " G", w)
  end
  rows[#rows + 1] = split({
    { "Carga ", "PacmanIcon" },
    { ("%.1f  %.1f  %.1f"):format(unpack(s.load)), "PacmanText" },
    { ("  de %d"):format(s.cores), "PacmanDim" },
  }, { { "󰅐 " .. M.span(s.uptime), "PacmanDim" } }, w)
  return rows
end

function M.live.procesos(d, w, n)
  local top = d.system and d.system.top
  if not top then
    return WAIT
  end
  local rows = {}
  for i = 1, math.min(n, #top) do
    local p = top[i]
    rows[i] = split({ { p.name, "PacmanText" } }, {
      { ("%6.1f %%"):format(p.cpu), p.cpu >= 50 and "PacmanOrange" or "PacmanPink" },
      { ("%9s"):format(M.size(p.mem)), "PacmanDim" },
    }, w)
  end
  return rows
end

local COLORS = { "PacmanPink", "PacmanIcon", "PacmanYellow", "PacmanAqua" }

function M.live.proyecto(d, w)
  local rows = {
    split(
      { { "󰉋 ", "PacmanIcon" }, { vim.fs.basename(d.root), "PacmanTitle" } },
      { { M.cut(vim.fn.fnamemodify(vim.fs.dirname(d.root), ":~"), math.floor(w / 2)), "PacmanDim" } },
      w
    ),
  }
  local files = d.files
  if files and #files.langs > 0 then
    -- Barra repartida entre los lenguajes principales; el resto queda apagado.
    local bar, legend, used = {}, {}, 0
    for i, lang in ipairs(vim.list_slice(files.langs, 1, #COLORS)) do
      local cells = math.min(w - used, math.max(1, math.floor(lang.share * w + 0.5)))
      used = used + cells
      bar[i] = { ("━"):rep(cells), COLORS[i] }
      local text = ("%s %d%%  "):format(lang.name, lang.share * 100 + 0.5)
      if M.width(legend) + strwidth(text) + 2 <= w then
        vim.list_extend(legend, { { "● ", COLORS[i] }, { text, "PacmanText" } })
      end
    end
    bar[#bar + 1] = { ("━"):rep(w - used), "PacmanRule" }
    vim.list_extend(rows, { bar, legend })
  end
  local facts = {}
  if files then
    facts[1] = files.count .. " archivos"
  end
  if d.tools and #d.tools > 0 then
    facts[#facts + 1] = table.concat(d.tools, " · ")
  end
  rows[#rows + 1] = { { table.concat(facts, "  󰇙  "), "PacmanDim" } }
  return rows
end

function M.live.git(d, w, n)
  local g = d.git
  if g == nil then
    return WAIT
  elseif not g then
    return { { { "Sin repositorio de git", "PacmanDim" } } }
  end
  local sync = {}
  if not g.ahead then
    sync[1] = { "sin remoto", "PacmanDim" }
  elseif g.ahead + g.behind == 0 then
    sync[1] = { "󰄬 al día", "PacmanGreen" }
  else
    if g.ahead > 0 then
      sync[#sync + 1] = { "↑" .. g.ahead .. " por subir", "PacmanYellow" }
    end
    if g.behind > 0 then
      sync[#sync + 1] = { (g.ahead > 0 and "  " or "") .. "↓" .. g.behind .. " por bajar", "PacmanOrange" }
    end
  end
  local state = {}
  for _, part in ipairs({
    { g.conflicts, "󰅚 %d en conflicto", "PacmanRed" },
    { g.staged, "● %d preparados", "PacmanGreen" },
    { g.changed, "~ %d cambiados", "PacmanIcon" },
    { g.untracked, "+ %d nuevos", "PacmanAqua" },
    { g.stash, "󰆓 %d", "PacmanDim" },
  }) do
    if part[1] > 0 then
      state[#state + 1] = { part[2]:format(part[1]) .. "  ", part[3] }
    end
  end
  if #state == 0 then
    state[1] = { "Sin cambios pendientes", "PacmanDim" }
  end
  local rows =
    { split({ { "\u{e725} ", "PacmanIcon" }, { g.branch or "?", "PacmanTitle" } }, sync, w), state }
  for i, commit in ipairs(vim.list_slice(d.log or {}, 1, n - 2)) do
    rows[i + 2] = split(
      { { commit.hash .. " ", "PacmanYellow" }, { commit.subject, "PacmanText" } },
      { { M.span(math.max(0, os.time() - commit.time)), "PacmanDim" } },
      w
    )
  end
  return rows
end

local KINDS = { FIXME = "PacmanRed", TODO = "PacmanYellow", HACK = "PacmanOrange" }

function M.live.tareas(d, w, n)
  local tasks = d.tasks
  if d.git == false then
    return { { { "Sin repositorio de git", "PacmanDim" } } }
  elseif tasks == nil then
    return WAIT
  elseif not tasks then
    return { { { "No se pudo buscar", "PacmanDim" } } }
  elseif #tasks == 0 then
    return { { { "󰄬 ", "PacmanGreen" }, { "Nada pendiente", "PacmanDim" } } }
  end
  local rows = {}
  -- La última fila resume las que no caben.
  local fit = #tasks > n and n - 1 or #tasks
  for i = 1, fit do
    local t = tasks[i]
    rows[i] = split(
      { { t.kind .. " ", KINDS[t.kind] }, { t.note, "PacmanText" } },
      { { M.cut(vim.fs.basename(t.path), math.floor(w / 3)) .. ":" .. t.lnum, "PacmanDim" } },
      w
    )
  end
  if fit < #tasks then
    rows[n] = { { ("y %d más"):format(#tasks - fit), "PacmanDim" } }
  end
  return rows
end

return M
