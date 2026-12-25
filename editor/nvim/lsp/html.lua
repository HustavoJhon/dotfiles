-- El servidor valida el CSS y el JavaScript incrustados. Necesita recibir los
-- ajustes de CSS: sin ellos falla por dentro y descarta todos los diagnósticos.
-- La estructura del HTML la revisa htmlhint (plugins/lint.lua).
return {
  cmd = { "vscode-html-language-server", "--stdio" },
  filetypes = { "html", "blade" },
  root_markers = { "package.json", ".git" },
  settings = {
    html = { validate = { scripts = true, styles = true } },
    css = { validate = true, lint = { unknownAtRules = "ignore" } },
    javascript = { validate = { enable = true } },
  },
  init_options = {
    provideFormatter = false,
    embeddedLanguages = { css = true, javascript = true },
    configurationSection = { "html", "css", "javascript" },
  },
}
