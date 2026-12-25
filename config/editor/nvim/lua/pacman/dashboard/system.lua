-- Medidas del equipo: CPU, memoria, disco, temperatura y procesos.
-- CPU y procesos se calculan comparando dos lecturas de /proc.
local M = {}

local uv = vim.uv

local function slurp(path)
  local file = io.open(path)
  if not file then
    return
  end
  local text = file:read("*a")
  file:close()
  return text
end

---@param text string contenido de /proc/stat
---@return integer? total, integer? idle en ticks, sumando todos los núcleos
function M.parse_cpu(text)
  local total, idle, i = 0, 0, 0
  local line = text:match("^cpu%s+([%d ]+)")
  if not line then
    return
  end
  for value in line:gmatch("%d+") do
    i = i + 1
    if i <= 8 then -- lo demás (invitados) ya cuenta dentro de user y nice
      total = total + tonumber(value)
    end
    if i == 4 or i == 5 then -- inactivo y esperando disco
      idle = idle + tonumber(value)
    end
  end
  return total, idle
end

---@param text string contenido de /proc/<pid>/stat
---@return string? name, integer? ticks, integer? pages
function M.parse_process(text)
  -- El nombre puede llevar espacios y paréntesis: cuenta el último ")".
  local name, rest = text:match("^%d+ %((.*)%) (.*)$")
  if not name then
    return
  end
  local field = vim.split(rest, " ", { plain = true })
  return name, tonumber(field[12]) + tonumber(field[13]), tonumber(field[22])
end

local function read_cpu()
  local text = slurp("/proc/stat")
  if text then
    return M.parse_cpu(text)
  end
  local total, idle = 0, 0
  for _, core in ipairs(uv.cpu_info() or {}) do
    for kind, value in pairs(core.times) do
      total = total + value
      idle = idle + (kind == "idle" and value or 0)
    end
  end
  return total, idle
end

local function read_processes()
  local out = {}
  local dir = uv.fs_scandir("/proc")
  while dir do
    local pid = uv.fs_scandir_next(dir)
    if not pid then
      break
    end
    if pid:find("^%d+$") then
      local text = slurp("/proc/" .. pid .. "/stat")
      local name, ticks, pages = M.parse_process(text or "")
      if name then
        out[pid] = { pid = pid, name = name, ticks = ticks, pages = pages }
      end
    end
  end
  return out
end

-- Los que más CPU usaron entre dos lecturas; a igualdad, los que ocupan más memoria.
---@param total integer ticks transcurridos sumando núcleos
function M.top(before, now, total, cores, limit)
  local list = {}
  for pid, p in pairs(now) do
    local old = before[pid]
    local ticks = old and old.name == p.name and math.max(0, p.ticks - old.ticks) or 0
    p.cpu = total > 0 and ticks / total * cores * 100 or 0
    list[#list + 1] = p
  end
  table.sort(list, function(a, b)
    if a.cpu ~= b.cpu then
      return a.cpu > b.cpu
    end
    return a.pages ~= b.pages and a.pages > b.pages or a.pages == b.pages and a.pid < b.pid
  end)
  return vim.list_slice(list, 1, limit)
end

local sensor -- ruta del sensor de la CPU, o false si no hay
local function temperature()
  if sensor == nil then
    sensor = false
    for _, dir in ipairs(vim.fn.glob("/sys/class/hwmon/hwmon*", true, true)) do
      local name = vim.trim(slurp(dir .. "/name") or "")
      if name == "k10temp" or name == "coretemp" or name == "zenpower" or name == "cpu_thermal" then
        sensor = dir .. "/temp1_input"
      end
    end
  end
  local value = sensor and tonumber(slurp(sensor) or "")
  return value and value / 1000
end

M.has_processes = uv.fs_stat("/proc/self/stat") ~= nil

---@param prev table? muestra anterior
---@param path string carpeta cuyo disco se mide
---@param processes integer cuántos procesos listar; 0 no los lee
function M.sample(prev, path, processes)
  local cores = math.max(1, uv.available_parallelism())
  local total, idle = read_cpu()
  local now = { total = total, idle = idle, cores = cores }
  local elapsed = prev and total and total - prev.total or 0
  if elapsed > 0 then
    now.cpu = math.min(1, math.max(0, 1 - (idle - prev.idle) / elapsed))
  end

  now.mem_total = uv.get_total_memory()
  now.mem_used = now.mem_total - uv.get_available_memory()
  local fs = uv.fs_statfs(path)
  if fs and fs.blocks > 0 then
    local block = fs.frsize and fs.frsize > 0 and fs.frsize or fs.bsize
    now.disk_total = fs.blocks * block
    now.disk_used = (fs.blocks - fs.bfree) * block
  end
  now.load, now.uptime, now.temp = { uv.loadavg() }, uv.uptime(), temperature()

  if processes > 0 and M.has_processes then
    now.all = read_processes()
    if prev and prev.all and elapsed > 0 then
      now.top = M.top(prev.all, now.all, elapsed, cores, processes)
      for _, p in ipairs(now.top) do
        local status = slurp("/proc/" .. p.pid .. "/status") or ""
        p.mem = (tonumber(status:match("VmRSS:%s*(%d+)")) or 0) * 1024
      end
    end
  end
  return now
end

return M
