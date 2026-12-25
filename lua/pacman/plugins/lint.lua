-- Solo lo que no cubre ya un servidor LSP. Ruff, ShellCheck (via bashls) y
-- Clippy (via rust-analyzer) publican sus avisos por LSP: aquí se duplicarian.
local ESLINT = {
  "eslint.config.js",
  "eslint.config.mjs",
  "eslint.config.cjs",
  "eslint.config.ts",
  ".eslintrc.js",
  ".eslintrc.cjs",
  ".eslintrc.json",
  ".eslintrc.yml",
}

local function eslint(buf)
  local root = vim.fs.root(buf, ESLINT)
  local bin = root and vim.fs.find("node_modules/.bin/eslint", { path = root, upward = true })[1]
  if bin then
    return "eslint", root
  end
end

local function phpstan(buf)
  local root = vim.fs.root(buf, { "phpstan.neon", "phpstan.neon.dist" })
  if root and vim.fn.executable("php") == 1 and vim.uv.fs_stat(root .. "/vendor/bin/phpstan") then
    return "phpstan", root
  end
end

local by_ft = {
  javascript = eslint,
  javascriptreact = eslint,
  typescript = eslint,
  typescriptreact = eslint,
  astro = eslint,
  php = phpstan,
  html = function(buf)
    if vim.fn.executable("htmlhint") == 1 then
      return "htmlhint", vim.fs.root(buf, { ".htmlhintrc", ".git" })
    end
  end,
  dockerfile = function(buf)
    if vim.fn.executable("hadolint") == 1 then
      return "hadolint", vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
    end
  end,
}

local function run(buf)
  local resolve = by_ft[vim.bo[buf].filetype]
  if not resolve or vim.bo[buf].buftype ~= "" then
    return
  end
  local name, cwd = resolve(buf)
  if name then
    vim.api.nvim_buf_call(buf, function() require("lint").try_lint(name, { cwd = cwd }) end)
  end
end

return {
  {
    "mfussenegger/nvim-lint",
    ft = vim.tbl_keys(by_ft),
    keys = { { "<leader>cl", function() run(0) end, desc = "Lint" } },
    config = function()
      -- Solo errores de estructura: las reglas de estilo por defecto (doctype,
      -- título...) no sirven en fragmentos. Un .htmlhintrc del proyecto manda.
      local htmlhint = require("lint").linters.htmlhint
      local args = htmlhint.args
      htmlhint.args = vim.list_extend({
        function()
          if vim.fs.root(0, ".htmlhintrc") then
            return "--nocolor"
          end
          return "--rules=tag-pair,attr-no-duplication,id-unique,spec-char-escape,src-not-empty"
        end,
      }, args)
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
        group = vim.api.nvim_create_augroup("pacman_lint", { clear = true }),
        callback = function(ev) run(ev.buf) end,
      })
      run(vim.api.nvim_get_current_buf())
    end,
  },
}
