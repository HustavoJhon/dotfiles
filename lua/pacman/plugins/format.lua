-- Prioriza lo que define cada proyecto y recurre al LSP si no hay formateador.
local function web(buf)
  if vim.fs.root(buf, { "biome.json", "biome.jsonc" }) then
    return { "biome" }
  end
  return { "prettier" }
end

return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    keys = {
      {
        "<leader>cf",
        function() require("conform").format({ async = true }) end,
        desc = "Formatear",
        mode = { "n", "x" },
      },
    },
    opts = {
      default_format_opts = { lsp_format = "fallback", timeout_ms = 3000 },
      format_on_save = function()
        if vim.g.pacman_autoformat then
          return { timeout_ms = 3000 }
        end
      end,
      formatters_by_ft = {
        php = { "pint" }, -- vendor/bin/pint; sin el, formatea Intelephense
        javascript = web,
        javascriptreact = web,
        typescript = web,
        typescriptreact = web,
        json = web,
        jsonc = web,
        css = web,
        scss = { "prettier" },
        html = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },
        astro = { "prettier_astro" },
        python = { "ruff_organize_imports", "ruff_format" },
        rust = { "rustfmt" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        lua = { "stylua" },
      },
      formatters = {
        -- Prettier con el plugin de Astro (ver core/tools.lua). Respeta el
        -- .prettierrc del proyecto.
        prettier_astro = function()
          local dir = require("pacman.core.tools").astro_dir
          return {
            command = dir .. "/node_modules/.bin/prettier",
            args = {
              "--plugin",
              dir .. "/node_modules/prettier-plugin-astro/dist/index.js",
              "--stdin-filepath",
              "$FILENAME",
            },
          }
        end,
        shfmt = { prepend_args = { "-i", "2", "-ci" } },
        -- Pint es un script de PHP: solo sirve si PHP está instalado.
        pint = { condition = function() return vim.fn.executable("php") == 1 end },
      },
    },
  },
}
