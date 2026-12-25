-- Herramientas externas. Se instalan solo dentro de stdpath("data") y solo
-- cuando se pide con :PacmanInstall; el arranque nunca descarga nada.
local M = {}

M.mason = {
  -- Servidores LSP
  "intelephense",
  "vtsls",
  "astro-language-server",
  "basedpyright",
  "ruff",
  "rust-analyzer",
  "bash-language-server",
  "lua-language-server",
  "css-lsp",
  "html-lsp",
  "json-lsp",
  -- Formato
  "prettier",
  "stylua",
  "shfmt",
  -- Lint
  "shellcheck",
  "hadolint",
}

-- El paquete de Prettier de Mason no incluye el plugin de Astro.
M.astro_dir = vim.fn.stdpath("data") .. "/prettier-astro"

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

function M.install()
  local headless = #vim.api.nvim_list_uis() == 0
  local pending, failed = 0, {}
  local registry = require("mason-registry")

  registry.refresh(vim.schedule_wrap(function()
    for _, name in ipairs(M.mason) do
      local ok, pkg = pcall(registry.get_package, name)
      if not ok then
        failed[#failed + 1] = name
      elseif not pkg:is_installed() then
        pending = pending + 1
        pkg:install(
          {},
          vim.schedule_wrap(function(success)
            pending = pending - 1
            if not success then
              failed[#failed + 1] = name
            end
            vim.notify((success and "Instalado: " or "Fallo: ") .. name)
          end)
        )
      end
    end
    M._queued = true
  end))

  if not vim.uv.fs_stat(M.astro_dir .. "/node_modules/prettier-plugin-astro") then
    vim.fn.mkdir(M.astro_dir, "p")
    pending = pending + 1
    vim.system(
      {
        "npm",
        "install",
        "--prefix",
        M.astro_dir,
        "--no-audit",
        "--no-fund",
        "prettier@3",
        "prettier-plugin-astro",
      },
      { text = true },
      vim.schedule_wrap(function(res)
        pending = pending - 1
        if res.code ~= 0 then
          failed[#failed + 1] = "prettier-plugin-astro"
        end
        vim.notify((res.code == 0 and "Instalado: " or "Fallo: ") .. "prettier-plugin-astro")
      end)
    )
  end

  local parsers = require("nvim-treesitter").install(M.parsers)
  if headless then
    vim.wait(600000, function() return M._queued and pending == 0 end, 200)
    parsers:wait(600000)
    print(#failed == 0 and "\nHerramientas listas" or "\nFallaron: " .. table.concat(failed, ", "))
  end
end

function M.setup()
  vim.api.nvim_create_user_command("PacmanInstall", M.install, {
    desc = "Instala los servidores, formateadores y parsers que falten",
  })
end

return M
