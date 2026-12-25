return {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.lock", "Cargo.toml", ".git" },
  settings = {
    ["rust-analyzer"] = {
      check = { command = "clippy" },
      cargo = { buildScripts = { enable = true } },
      procMacro = { enable = true },
    },
  },
  -- rust-analyzer también lee estos ajustes al inicializar.
  before_init = function(params, config) params.initializationOptions = config.settings["rust-analyzer"] end,
}
