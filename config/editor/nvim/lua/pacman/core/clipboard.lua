-- En local, Neovim detecta wl-copy (también dentro de tmux). Por SSH se copia
-- con OSC 52, pero no se lee con el: la terminal puede no responder y bloquear.
local remote = vim.env.SSH_TTY or vim.env.SSH_CONNECTION

if remote and not vim.env.WAYLAND_DISPLAY then
  local osc52 = require("vim.ui.clipboard.osc52")
  local last = {}
  local function copy(reg)
    local emit = osc52.copy(reg)
    return function(lines, regtype)
      last[reg] = { lines, regtype }
      emit(lines)
    end
  end
  local function paste(reg)
    return function() return last[reg] or { {}, "v" } end
  end
  vim.g.clipboard = {
    name = "osc52-solo-copia",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste("+"), ["*"] = paste("*") },
  }
end

-- Detectar el proveedor cuesta unos milisegundos: se deja para despues de pintar.
vim.api.nvim_create_autocmd("UIEnter", {
  once = true,
  callback = vim.schedule_wrap(function() vim.o.clipboard = "unnamedplus" end),
})
