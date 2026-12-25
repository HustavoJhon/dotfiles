local language = {
  -- El servidor parcial responde antes de cargar el proyecto, pero "ir a la
  -- definición" se queda en el import. Sin él, la respuesta llega igual de pronto.
  tsserver = { useSyntaxServer = "never" },
  updateImportsOnFileMove = { enabled = "always" },
  inlayHints = {
    parameterNames = { enabled = "literals" },
    variableTypes = { enabled = false },
    functionLikeReturnTypes = { enabled = true },
  },
}

return {
  cmd = { "vtsls", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  -- En monorepos, un único servidor en la raiz del gestor de paquetes.
  root_markers = {
    { "pnpm-lock.yaml", "package-lock.json", "yarn.lock", "bun.lock", "bun.lockb" },
    { "tsconfig.json", "jsconfig.json", "package.json" },
    ".git",
  },
  settings = {
    vtsls = { autoUseWorkspaceTsdk = true },
    typescript = language,
    javascript = language,
  },
  -- Solo en proyectos Astro: entiende las importaciones de archivos .astro.
  before_init = function(_, config)
    local root = config.root_dir
    if root and vim.uv.fs_stat(root .. "/node_modules/astro") then
      config.settings.vtsls.tsserver = {
        globalPlugins = {
          {
            name = "@astrojs/ts-plugin",
            location = vim.fn.stdpath("data") .. "/mason/packages/astro-language-server/node_modules",
            enableForWorkspaceTypeScriptVersions = true,
          },
        },
      }
    end
  end,
}
