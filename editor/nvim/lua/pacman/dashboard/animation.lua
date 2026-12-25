-- Reproductor de fotogramas. Solo existe un temporizador mientras hay algo que
-- animar: con la ventana sin foco, tapada o cerrada no queda ninguno.
local sprite = require("pacman.dashboard.sprite")

local ns = vim.api.nvim_create_namespace("pacman_art")
local M = {}
M.__index = M

function M.new(buf, name, row, col)
  return setmetatable({
    buf = buf,
    sprite = sprite.load(name),
    row = row, -- primera línea (base 0)
    col = col, -- columna de ventana
    frame = 0,
    shown = {},
    draws = 0,
  }, M)
end

function M:draw()
  local s = self.sprite
  for r = 1, s.rows do
    local row = sprite.row(s, self.frame, r)
    -- Solo se tocan las filas que cambian.
    if self.shown[r] ~= row then
      self.shown[r] = row
      vim.api.nvim_buf_set_extmark(self.buf, ns, self.row + r - 1, 0, {
        id = r,
        virt_text = sprite.decode(row),
        virt_text_win_col = self.col,
        hl_mode = "combine",
      })
    end
  end
  self.draws = self.draws + 1
end

function M:running() return self.timer ~= nil end

function M:play()
  if self.timer or self.sprite.count < 2 then
    return
  end
  local s = self.sprite
  local origin = vim.uv.now() - self.frame * 1000 / s.fps
  self.timer = assert(vim.uv.new_timer())
  local busy = false
  self.timer:start(0, math.floor(1000 / s.fps), function()
    if busy then
      return -- si el editor va atrasado se salta el fotograma, no se acumula
    end
    busy = true
    vim.schedule(function()
      busy = false
      if not self.timer or not vim.api.nvim_buf_is_valid(self.buf) then
        return self:pause()
      end
      local frame = math.floor((vim.uv.now() - origin) * s.fps / 1000 + 0.5) % s.count
      if frame ~= self.frame then
        self.frame = frame
        self:draw()
      end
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
  self:pause()
  if vim.api.nvim_buf_is_valid(self.buf) then
    vim.api.nvim_buf_clear_namespace(self.buf, ns, 0, -1)
  end
end

return M
