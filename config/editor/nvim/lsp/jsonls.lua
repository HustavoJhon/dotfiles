return {
  cmd = { "vscode-json-language-server", "--stdio" },
  filetypes = { "json", "jsonc" },
  root_markers = { ".git" },
  init_options = { provideFormatter = false },
  settings = { json = { validate = { enable = true } } },
  before_init = function(_, config) config.settings.json.schemas = require("schemastore").json.schemas() end,
}
