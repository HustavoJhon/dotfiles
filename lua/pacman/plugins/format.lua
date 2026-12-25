-- Prioriza lo que define cada proyecto y recurre al LSP si no hay formateador.
local function formatter(buf, biome)
  if vim.fs.root(buf, { ".oxfmtrc.json", ".oxfmtrc.jsonc" }) then
    return { "oxfmt" }
  end
  if biome and vim.fs.root(buf, { "biome.json", "biome.jsonc" }) then
    return { "biome" }
  end
  return { "prettier" }
end

local function web(buf) return formatter(buf, true) end
local function markup(buf) return formatter(buf, false) end

-- El estilo de Prettier (comillas, punto y coma) reescribiría archivos enteros
-- en un proyecto que no lo usa. Ahí formatea TypeScript, que solo ajusta
-- sangría y espacios. Los archivos sueltos sí usan Prettier.
local function code(buf)
  local found = web(buf)
  if found[1] == "prettier" and vim.fs.root(buf, ".git") then
    local name = vim.api.nvim_buf_get_name(buf)
    if
      not require("conform.formatters.prettier").cwd(nil, { filename = name, dirname = vim.fs.dirname(name) })
    then
      return {}
    end
  end
  return found
end

-- El Prettier del proyecto conoce sus propios plugins (por ejemplo, Tailwind).
local function astro(buf)
  local plugin = vim.fs.find("node_modules/prettier-plugin-astro", {
    path = vim.fs.dirname(vim.api.nvim_buf_get_name(buf)),
    upward = true,
  })[1]
  return { plugin and "prettier" or "prettier_astro" }
end

-- Sin PHP no hay Pint, y el estilo de Intelephense contradice el suyo: en esos
-- proyectos es mejor no formatear que desordenar el archivo.
local function php(buf)
  if vim.fs.root(buf, { "vendor/bin/pint", "pint.json" }) then
    return { "pint", lsp_format = "never" }
  end
  return {}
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
        php = php,
        javascript = code,
        javascriptreact = code,
        typescript = code,
        typescriptreact = code,
        json = web,
        jsonc = web,
        css = web,
        scss = markup,
        html = markup,
        yaml = markup,
        markdown = markup,
        astro = astro,
        python = { "ruff_organize_imports", "ruff_format" },
        rust = { "rustfmt" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        lua = { "stylua" },
      },
      formatters = {
        -- Para proyectos Astro sin Prettier propio (ver core/tools.lua).
        prettier_astro = function()
          local dir = require("pacman.core.tools").npm_dir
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
        -- La configuración puede estar por encima de un vite.config.ts.
        oxfmt = {
          cwd = function(_, ctx) return vim.fs.root(ctx.dirname, { ".oxfmtrc.json", ".oxfmtrc.jsonc" }) end,
        },
        shfmt = { prepend_args = { "-i", "2", "-ci" } },
        -- Pint es un script de PHP: solo sirve si PHP está instalado.
        pint = { condition = function() return vim.fn.executable("php") == 1 end },
      },
    },
  },
}
