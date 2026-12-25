-- Cada servidor se define una sola vez en lsp/<nombre>.lua; aquí se activan.
local M = {}

M.servers = {
  "astro",
  "basedpyright",
  "bashls",
  "cssls",
  "html",
  "intelephense",
  "jsonls",
  "lua_ls",
  "ruff",
  "rust_analyzer",
  "vtsls",
}

-- Solo los que están instalados: cada lenguaje es opcional.
function M.enable()
  for _, name in ipairs(M.servers) do
    local config = vim.lsp.config[name]
    if config and type(config.cmd) == "table" and vim.fn.executable(config.cmd[1]) == 1 then
      vim.lsp.enable(name)
    end
  end
end

local function on_attach(ev)
  local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
  local function map(lhs, rhs, desc, mode)
    vim.keymap.set(mode or "n", lhs, rhs, { buffer = ev.buf, desc = desc })
  end
  local function pick(source)
    return function() Snacks.picker[source]() end
  end

  map("gd", pick("lsp_definitions"), "Ir a la definición")
  map("gD", pick("lsp_declarations"), "Ir a la declaración")
  map("grr", pick("lsp_references"), "Referencias")
  map("gri", pick("lsp_implementations"), "Implementaciones")
  map("grt", pick("lsp_type_definitions"), "Tipo")
  map("<leader>ss", pick("lsp_symbols"), "Símbolos del archivo")
  map("<leader>sS", pick("lsp_workspace_symbols"), "Símbolos del proyecto")
  map("<leader>ca", vim.lsp.buf.code_action, "Acciones", { "n", "x" })
  map("<leader>cr", vim.lsp.buf.rename, "Renombrar")

  -- Ruff aporta reglas y acciones; la documentación la da basedpyright.
  if client.name == "ruff" then
    client.server_capabilities.hoverProvider = false
  end
end

function M.setup()
  vim.diagnostic.config({
    severity_sort = true,
    underline = true,
    update_in_insert = false,
    -- Las pistas quedan en el signo y el subrayado; el texto, con <leader>cd.
    virtual_text = {
      severity = { min = vim.diagnostic.severity.INFO },
      spacing = 3,
      prefix = "●",
      source = "if_many",
    },
    float = { source = true, border = "rounded" },
    signs = {
      text = {
        [vim.diagnostic.severity.ERROR] = "󰅚",
        [vim.diagnostic.severity.WARN] = "󰀪",
        [vim.diagnostic.severity.INFO] = "󰋽",
        [vim.diagnostic.severity.HINT] = "󰌶",
      },
    },
  })

  vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("pacman_lsp", { clear = true }),
    callback = on_attach,
  })

  -- Con el primer archivo, no al arrancar: el dashboard no necesita LSP.
  vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
    once = true,
    callback = function()
      require("blink.cmp") -- registra sus capacidades en vim.lsp.config("*")
      vim.lsp.config("*", { root_markers = { ".git" } })
      M.enable()
    end,
  })
end

return M
