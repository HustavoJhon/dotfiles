return {
  {
    "mason-org/mason.nvim",
    cmd = { "Mason", "MasonInstall", "MasonUninstall", "MasonUpdate", "MasonLog" },
    opts = {
      PATH = "skip", -- ya se anade en pacman.core.options
      ui = { border = "rounded", backdrop = 100 },
    },
  },
  { "b0o/SchemaStore.nvim", version = false }, -- esquemas JSON; lo carga lsp/jsonls.lua
}
