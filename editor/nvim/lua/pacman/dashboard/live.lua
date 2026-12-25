-- Mantiene al día los paneles y anima el logo. Un único temporizador, que solo
-- existe con el dashboard a la vista y con foco.
local panels = require("pacman.dashboard.panels")
local system = require("pacman.dashboard.system")
local project = require("pacman.dashboard.project")

local ns = vim.api.nvim_create_namespace("pacman_live")
local M = {}
M.__index = M

local FRAME, IDLE = 140, 1000 -- ms entre pasos, con y sin animación
local SYSTEM, PROJECT = 2000, 20000 -- ms entre lecturas
local HISTORY = 80

function M.new()
  return setmetatable({
    data = { root = project.root(), history = {}, shown = { cpu = 0, mem = 0, disk = 0 } },
    slots = {},
    cache = {},
    step = 0,
  }, M)
end

-- Coloca los paneles en un buffer recién dibujado.
function M:attach(buf, slots)
  self.buf, self.slots, self.cache = buf, slots, {}
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  self:draw()
end

function M:put(name, slot, rows)
  for i = 1, slot.rows do
    local row = panels.fit(rows[i] or {}, slot.w)
    local id = slot.id + i
    -- Solo se tocan las filas que cambian.
    local key = vim.inspect(row, { newline = "", indent = "" })
    if self.cache[id] ~= key then
      self.cache[id] = key
      vim.api.nvim_buf_set_extmark(self.buf, ns, slot.row + i - 1, 0, {
        id = id,
        virt_text = row,
        virt_text_win_col = slot.col,
        hl_mode = "combine",
      })
    end
  end
end

function M:draw(only)
  if not self.buf or not vim.api.nvim_buf_is_valid(self.buf) then
    return
  end
  for name, slot in pairs(self.slots) do
    if name == "logo" then
      if self.animated then
        self:put(name, slot, require("pacman.dashboard.view").logo(self.step))
      end
    elseif not only or only[name] then
      self:put(name, slot, panels.live[name](self.data, slot.w, slot.rows))
    end
  end
end

function M:measure()
  local d = self.data
  local slot = self.slots.procesos
  d.system = system.sample(d.system, d.root, slot and slot.rows or 0)
  if d.system.cpu then
    d.history[#d.history + 1] = d.system.cpu
    if #d.history > HISTORY then
      table.remove(d.history, 1)
    end
  end
end

-- Acerca las barras a su valor; sin animación, saltan directamente.
function M:ease()
  local s, shown, moved = self.data.system, self.data.shown, false
  if not s then
    return false
  end
  for key, goal in pairs({
    cpu = s.cpu or 0,
    mem = s.mem_used / s.mem_total,
    disk = s.disk_total and s.disk_used / s.disk_total or 0,
  }) do
    local gap = goal - shown[key]
    if gap ~= 0 then
      moved = true
      shown[key] = (self.animated and math.abs(gap) > 0.004) and shown[key] + gap * 0.3 or goal
    end
  end
  return moved
end

function M:tick()
  local now = vim.uv.now()
  local dirty = {}
  if (self.slots.sistema or self.slots.procesos) and now >= (self.next_system or 0) then
    -- La primera lectura no tiene con qué compararse: la segunda llega antes.
    self.next_system = now + (self.data.system and SYSTEM or 600)
    self:measure()
    dirty.sistema, dirty.procesos = true, true
  end
  if now >= (self.next_project or 0) then
    self.next_project = now + PROJECT
    project.load(self.data.root, function(field, value)
      self.data[field] = value
      if not self.closed then
        self:draw({ proyecto = true, git = true, tareas = true })
      end
    end)
  end
  dirty.sistema = self:ease() or dirty.sistema
  self.step = self.step + 1
  self:draw(dirty)
end

-- Al volver de otra ventana o de lazygit, los datos de git pueden ser viejos.
function M:refresh() self.next_project = 0 end

function M:running() return self.timer ~= nil end

---@param animated boolean
function M:play(animated)
  if self.timer and self.animated == animated then
    return
  end
  self:pause()
  self.animated = animated
  self.timer = assert(vim.uv.new_timer())
  local timer, busy = self.timer, false
  timer:start(0, animated and FRAME or IDLE, function()
    if busy then
      return
    end
    busy = true
    vim.schedule(function()
      busy = false
      if self.timer ~= timer then
        return
      elseif not vim.api.nvim_buf_is_valid(self.buf) then
        return self:pause()
      end
      self:tick()
    end)
  end)
end

function M:pause()
  if self.timer then
    self.timer:stop()
    self.timer:close()
    self.timer = nil
  end
end

function M:destroy()
  self.closed = true
  self:pause()
end

return M
