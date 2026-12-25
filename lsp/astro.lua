local fallback = vim.fn.stdpath("data")
  .. "/mason/packages/vtsls/node_modules/@vtsls/language-server/node_modules/typescript/lib"

return {
  cmd = { "astro-ls", "--stdio" },
  filetypes = { "astro" },
  root_markers = { { "astro.config.mjs", "astro.config.ts", "astro.config.js" }, "package.json", ".git" },
  init_options = { typescript = {} },
  -- Usa el TypeScript del proyecto y, si no hay, el que trae vtsls.
  before_init = function(params, config)
    local tsdk = fallback
    if config.root_dir then
      for dir in vim.iter({ config.root_dir, vim.iter(vim.fs.parents(config.root_dir)):totable() }):flatten() do
        local lib = dir .. "/node_modules/typescript/lib"
        if vim.uv.fs_stat(lib .. "/typescript.js") then
          tsdk = lib
          break
        end
      end
    end
    params.initializationOptions = { typescript = { tsdk = tsdk } }
  end,
}
