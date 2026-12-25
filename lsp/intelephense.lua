return {
  cmd = { "intelephense", "--stdio" },
  filetypes = { "php", "blade" },
  root_markers = { "composer.json", ".git" },
  init_options = {
    globalStoragePath = vim.fn.stdpath("data") .. "/intelephense",
    storagePath = vim.fn.stdpath("cache") .. "/intelephense",
  },
  settings = {
    intelephense = {
      telemetry = { enabled = false },
      files = { maxSize = 3000000 },
      format = { braces = "psr12" },
    },
  },
}
