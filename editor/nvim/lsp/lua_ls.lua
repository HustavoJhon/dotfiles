return {
  cmd = { "lua-language-server" },
  filetypes = { "lua" },
  root_markers = { { ".luarc.json", ".luarc.jsonc" }, { "stylua.toml", ".stylua.toml" }, ".git" },
  settings = {
    Lua = {
      telemetry = { enable = false },
      format = { enable = false }, -- stylua
      workspace = { checkThirdParty = false },
      hint = { enable = true, setType = true },
    },
  },
  -- La API de Neovim solo interesa al editar configuraciones de Neovim.
  before_init = function(_, config)
    local root = config.root_dir or ""
    if root:find("nvim", 1, true) or vim.uv.fs_stat(root .. "/lazy-lock.json") then
      config.settings.Lua = vim.tbl_deep_extend("force", config.settings.Lua, {
        runtime = { version = "LuaJIT", path = { "lua/?.lua", "lua/?/init.lua" } },
        diagnostics = { globals = { "Snacks" } },
        workspace = { library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" } },
      })
    end
  end,
}
