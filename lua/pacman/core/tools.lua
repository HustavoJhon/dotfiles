-- Herramientas externas. Se instalan solo dentro de stdpath("data") y solo
-- cuando se pide con :PacmanInstall; el arranque nunca descarga nada.
local M = {}

M.mason = {
  -- Servidores LSP
  "intelephense",
  "vtsls",
  "astro-language-server",
  "ruff",
  "rust-analyzer",
  "bash-language-server",
  "lua-language-server",
  -- Formato
  "stylua",
  "shfmt",
  -- Lint
  "shellcheck",
  "hadolint",
}

-- Paquetes que en Mason ocuparían mucho más: instala vscode-langservers-extracted
-- tres veces (CSS, HTML y JSON), basedpyright con su propio Node, y Prettier sin
-- el plugin de Astro. Aquí comparten una sola carpeta.
M.npm = {
  "basedpyright",
  "vscode-langservers-extracted",
  "htmlhint",
  "prettier",
  "prettier-plugin-astro",
}
M.npm_dir = vim.fn.stdpath("data") .. "/npm"

M.parsers = {
  "astro",
  "bash",
  "blade",
  "css",
  "diff",
  "dockerfile",
  "git_rebase",
  "gitcommit",
  "gitignore",
  "html",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "luadoc",
  "markdown",
  "markdown_inline",
  "php",
  "phpdoc",
  "python",
  "query",
  "regex",
  "rust",
  "scss",
  "sql",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
}

local function npm_missing()
  return vim.tbl_filter(
    function(name) return not vim.uv.fs_stat(M.npm_dir .. "/node_modules/" .. name) end,
    M.npm
  )
end

---@param update? boolean actualiza también los paquetes de npm ya instalados
function M.install(update)
  local headless = #vim.api.nvim_list_uis() == 0
  local pending, queued, failed = 0, false, {}
  local function track(name)
    pending = pending + 1
    return vim.schedule_wrap(function(ok)
      pending = pending - 1
      if not ok then
        failed[#failed + 1] = name
      end
      vim.notify(
        (ok and "Instalado: " or "Falló: ") .. name,
        ok and vim.log.levels.INFO or vim.log.levels.ERROR
      )
    end)
  end

  local registry = require("mason-registry")
  registry.refresh(vim.schedule_wrap(function()
    for _, name in ipairs(M.mason) do
      local ok, pkg = pcall(registry.get_package, name)
      if not ok then
        failed[#failed + 1] = name
      elseif not pkg:is_installed() then
        pkg:install({}, track(name))
      end
    end
    queued = true
  end))

  local packages = update and M.npm or npm_missing()
  if #packages > 0 then
    vim.fn.mkdir(M.npm_dir, "p")
    local done = track("npm: " .. table.concat(packages, ", "))
    local cmd = { "npm", "install", "--prefix", M.npm_dir, "--no-audit", "--no-fund" }
    for _, name in ipairs(packages) do
      cmd[#cmd + 1] = name .. "@latest"
    end
    vim.system(cmd, { text = true }, function(res) done(res.code == 0) end)
  end

  local parsers = require("nvim-treesitter").install(M.parsers)
  if headless then
    vim.wait(600000, function() return queued and pending == 0 end, 200)
    parsers:wait(600000)
    print(#failed == 0 and "\nHerramientas listas" or "\nFallaron: " .. table.concat(failed, ", "))
  end
end

function M.setup()
  vim.api.nvim_create_user_command("PacmanInstall", function(cmd) M.install(cmd.bang) end, {
    bang = true,
    desc = "Instala las herramientas que falten (con ! actualiza las de npm)",
  })
end

return M
