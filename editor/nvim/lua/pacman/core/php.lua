-- Qué herramientas de PHP puede usar un proyecto. Ninguna es obligatoria y
-- nunca se instala nada en el proyecto.
local M = {}

---@param buf integer
---@return { php: boolean, composer: boolean, root?: string, uses_pint: boolean, pint: boolean, phpstan_root?: string }
function M.detect(buf)
  local php = vim.fn.executable("php") == 1
  local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
  local pint = vim.fs.find("vendor/bin/pint", { path = dir, upward = true })[1]
  local stan_root = vim.fs.root(buf, { "phpstan.neon", "phpstan.neon.dist" })
  local has_stan = stan_root and vim.uv.fs_stat(stan_root .. "/vendor/bin/phpstan") ~= nil
  return {
    php = php,
    composer = vim.fn.executable("composer") == 1,
    root = vim.fs.root(buf, "composer.json"),
    uses_pint = pint ~= nil or vim.fs.root(buf, "pint.json") ~= nil,
    pint = php and (pint ~= nil or vim.fn.executable("pint") == 1),
    phpstan_root = php and has_stan and stan_root or nil,
  }
end

return M
