-- Tipos, navegación y documentación. Lint, formato e imports: ruff.
return {
  cmd = { "basedpyright-langserver", "--stdio" },
  filetypes = { "python" },
  root_markers = { "pyrightconfig.json", "pyproject.toml", "setup.py", "requirements.txt", ".git" },
  settings = {
    basedpyright = {
      disableOrganizeImports = true,
      analysis = {
        typeCheckingMode = "standard",
        diagnosticMode = "openFilesOnly",
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticSeverityOverrides = {
          -- Ya las informa ruff (F401, F841, F821)
          reportUnusedImport = "none",
          reportUnusedVariable = "none",
          reportUndefinedVariable = "none",
        },
      },
    },
  },
}
