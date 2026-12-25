require("pacman.core.loader")

if vim.fn.has("nvim-0.12") == 0 then
  error("Esta configuración necesita Neovim 0.12 o superior")
end

require("pacman.core")
require("pacman.lazy")
require("pacman.core.lsp").setup()
require("pacman.dashboard").setup()
