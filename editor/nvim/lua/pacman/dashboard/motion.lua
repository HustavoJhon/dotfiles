-- Preferencia de movimiento reducido, por orden de prioridad:
--   1. vim.g.pacman_reduced_motion
--   2. variables PACMAN_REDUCED_MOTION, REDUCED_MOTION o NO_MOTION
--   3. terminal limitada: consola de Linux, sin color de 24 bits o por SSH
--   4. ajuste de animaciones del escritorio (gsettings)
-- En todos los casos queda la imagen fija y la tecla "m" reproduce la animación.
local M = {}

local cached

-- Motivo por el que esta terminal no anima por defecto, o nil.
function M.limited()
  local term = vim.env.TERM or ""
  if term == "linux" or term == "dumb" or term:find("^vt%d") then
    return "consola sin color de 24 bits"
  end
  if vim.env.SSH_TTY or vim.env.SSH_CONNECTION then
    return "sesión SSH"
  end
  local color = vim.env.COLORTERM or ""
  local known = vim.env.WT_SESSION or vim.fn.has("win32") == 1 or term:find("direct") or term:find("kitty")
  if color ~= "truecolor" and color ~= "24bit" and not known then
    return "la terminal no declara color de 24 bits"
  end
end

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
  if M.limited() then
    return callback(true)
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
