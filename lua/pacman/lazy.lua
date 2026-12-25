local path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(path) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    path,
  })
  if vim.v.shell_error ~= 0 then
    error("No se pudo clonar lazy.nvim:\n" .. out)
  end
end
vim.opt.rtp:prepend(path)

require("lazy").setup({
  spec = { { import = "pacman.plugins" } },
  defaults = { lazy = true },
  install = { colorscheme = { "gruvbox", "habamax" } },
  -- Sin comprobaciones en segundo plano: se actualiza a mano con :Lazy update.
  checker = { enabled = false },
  change_detection = { enabled = false },
  rocks = { enabled = false },
  ui = { border = "rounded", title = " PACMAN · plugins " },
  performance = {
    cache = { enabled = vim.loader.enabled }, -- lo decide pacman.core.loader
    rtp = {
      disabled_plugins = { "gzip", "netrwPlugin", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
