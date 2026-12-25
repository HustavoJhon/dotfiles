-- Preferencia de movimiento reducido, por orden de prioridad:
--   1. vim.g.pacman_reduced_motion
--   2. variables PACMAN_REDUCED_MOTION, REDUCED_MOTION o NO_MOTION
--   3. ajuste de animaciones del escritorio (gsettings)
local M = {}

local cached

---@param callback fun(reduced: boolean)
function M.reduced(callback)
  if vim.g.pacman_reduced_motion ~= nil then
    return callback(vim.g.pacman_reduced_motion == true or vim.g.pacman_reduced_motion == 1)
  end
  for _, name in ipairs({ "PACMAN_REDUCED_MOTION", "REDUCED_MOTION", "NO_MOTION" }) do
    local value = vim.env[name]
    if value and value ~= "" then
      return callback(value ~= "0" and value ~= "false")
    end
  end
  if cached ~= nil then
    return callback(cached)
  end
  if vim.fn.executable("gsettings") == 0 then
    cached = false
    return callback(false)
  end
  vim.system(
    { "gsettings", "get", "org.gnome.desktop.interface", "enable-animations" },
    { text = true, timeout = 1000 },
    vim.schedule_wrap(function(res)
      cached = res.code == 0 and vim.trim(res.stdout or "") == "false"
      callback(cached)
    end)
  )
end

return M
