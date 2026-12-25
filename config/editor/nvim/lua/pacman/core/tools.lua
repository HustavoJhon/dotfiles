-- Herramientas externas, agrupadas por lenguaje en languages.json (el mismo
-- archivo que lee el instalador). Se guardan solo dentro de stdpath("data") y
-- solo cuando se piden con :PacmanInstall; el arranque nunca descarga nada.
local M = {}

local data = vim.fn.stdpath("data")
local root =
  vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)))))

M.root = vim.fs.abspath(root)

-- Paquetes que en Mason ocuparían mucho más: instala vscode-langservers-extracted
-- tres veces (CSS, HTML y JSON), basedpyright con su propio Node, y Prettier sin
-- el plugin de Astro. Aquí comparten una sola carpeta.
M.npm_dir = data .. "/npm"

local spec
function M.spec()
  if not spec then
    local file = assert(io.open(M.root .. "/languages.json"))
    spec = vim.json.decode(file:read("*a"))
    file:close()
  end
  return spec
end

function M.ids()
  return vim.tbl_map(function(lang) return lang.id end, M.spec().languages)
end

---@param ids string[] identificadores, o "all"
---@return table[]|nil langs, string|nil desconocido
function M.resolve(ids)
  local by_id, out = {}, {}
  for _, lang in ipairs(M.spec().languages) do
    by_id[lang.id] = lang
  end
  for _, id in ipairs(ids) do
    if id == "all" then
      return M.spec().languages
    end
    if not by_id[id] then
      return nil, id
    end
    out[#out + 1] = by_id[id]
  end
  return out
end

local function has_npm(name) return vim.uv.fs_stat(M.npm_dir .. "/node_modules/" .. name) ~= nil end
local function has_mason(name) return vim.uv.fs_stat(data .. "/mason/packages/" .. name) ~= nil end

---@return boolean true si todas las herramientas del lenguaje están en disco
function M.installed(lang)
  return vim.iter(lang.mason):all(has_mason)
    and vim.iter(lang.npm):all(has_npm)
    and vim
      .iter(lang.parsers)
      :all(function(name) return vim.uv.fs_stat(data .. "/site/parser/" .. name .. ".so") ~= nil end)
end

-- nvim-treesitter compila los parsers con esta versión o una posterior. La de
-- muchas distribuciones es más antigua: entonces se usa la de Mason.
function M.tree_sitter_ok()
  if vim.fn.executable("tree-sitter") == 0 then
    return false
  end
  local res = vim.system({ "tree-sitter", "--version" }, { text = true }):wait(5000)
  local version = res.code == 0 and vim.version.parse(res.stdout or "", { strict = false })
  return version ~= nil and version ~= false and vim.version.ge(version, "0.26.1")
end

local function union(groups, key)
  local out, seen = {}, {}
  for _, group in ipairs(groups) do
    for _, name in ipairs(group[key]) do
      if not seen[name] then
        seen[name] = true
        out[#out + 1] = name
      end
    end
  end
  return out
end

---@param langs table[] lenguajes de languages.json
---@param update? boolean actualiza también los paquetes de npm ya instalados
---@return boolean ok solo es definitivo sin interfaz
function M.install(langs, update)
  local headless = #vim.api.nvim_list_uis() == 0
  local groups = vim.list_extend({ M.spec().base }, langs)
  local mason, npm = union(groups, "mason"), union(groups, "npm")
  local failed = {}
  local pending = 0

  local function finish(name, ok)
    if not ok then
      failed[#failed + 1] = name
    end
    vim.notify(
      (ok and "Instalado: " or "Falló: ") .. name,
      ok and vim.log.levels.INFO or vim.log.levels.ERROR
    )
  end

  local function parsers()
    local ok, task = pcall(function() return require("nvim-treesitter").install(union(groups, "parsers")) end)
    if not ok then
      return finish("parsers: " .. tostring(task), false)
    end
    pending = pending + 1
    task:await(vim.schedule_wrap(function(err, done)
      finish("parsers", not err and done ~= false)
      pending = pending - 1
      require("pacman.core.lsp").enable()
    end))
  end

  local need_cli = not M.tree_sitter_ok()
  if need_cli then
    mason[#mason + 1] = "tree-sitter-cli"
  end

  if #mason > 0 then
    pending = pending + 1
    local registry = require("mason-registry")
    registry.refresh(vim.schedule_wrap(function()
      for _, name in ipairs(mason) do
        local ok, pkg = pcall(registry.get_package, name)
        if not ok then
          finish(name, false)
        elseif not pkg:is_installed() then
          pending = pending + 1
          pkg:install(
            {},
            vim.schedule_wrap(function(done)
              finish(name, done)
              if name == "tree-sitter-cli" then
                parsers()
              end
              pending = pending - 1
            end)
          )
        elseif name == "tree-sitter-cli" then
          parsers()
        end
      end
      pending = pending - 1
    end))
  end
  if not need_cli then
    parsers()
  end

  npm = vim.tbl_filter(function(name) return update or not has_npm(name) end, npm)
  if #npm > 0 then
    local bin = vim.fn.exepath("npm")
    if bin == "" then
      finish("npm (hace falta Node.js): " .. table.concat(npm, ", "), false)
    else
      vim.fn.mkdir(M.npm_dir, "p")
      local cmd = { bin, "install", "--prefix", M.npm_dir, "--no-audit", "--no-fund" }
      for _, name in ipairs(npm) do
        cmd[#cmd + 1] = name .. "@latest"
      end
      pending = pending + 1
      vim.system(
        cmd,
        { text = true },
        vim.schedule_wrap(function(res)
          finish("npm: " .. table.concat(npm, ", "), res.code == 0)
          pending = pending - 1
        end)
      )
    end
  end

  if headless then
    if not vim.wait(900000, function() return pending == 0 end, 200) then
      failed[#failed + 1] = "tiempo agotado"
    end
    print(#failed == 0 and "\nHerramientas listas" or "\nFallaron: " .. table.concat(failed, ", "))
  end
  return #failed == 0
end

local function choose()
  vim.ui.select(M.spec().languages, {
    prompt = "Instalar lenguaje",
    format_item = function(lang)
      return ("%s %s (%d MB)"):format(M.installed(lang) and "✓" or "○", lang.name, lang.mb)
    end,
  }, function(lang)
    if lang then
      M.install({ lang })
    end
  end)
end

function M.setup()
  vim.api.nvim_create_user_command("PacmanInstall", function(cmd)
    local headless = #vim.api.nvim_list_uis() == 0
    local langs, unknown
    if #cmd.fargs > 0 then
      langs, unknown = M.resolve(cmd.fargs)
    elseif cmd.bang then
      langs = vim.tbl_filter(M.installed, M.spec().languages)
    elseif headless then
      langs = {}
    else
      return choose()
    end
    if not langs then
      vim.notify(
        "Lenguaje desconocido: " .. unknown .. ". Disponibles: " .. table.concat(M.ids(), " "),
        vim.log.levels.ERROR
      )
      return headless and vim.cmd("cquit 2")
    end
    if not M.install(langs, cmd.bang) and headless then
      vim.cmd("cquit 1")
    end
  end, {
    bang = true,
    nargs = "*",
    complete = function(lead)
      return vim.tbl_filter(
        function(id) return vim.startswith(id, lead) end,
        vim.list_extend({ "all" }, M.ids())
      )
    end,
    desc = "Instala las herramientas de los lenguajes indicados (con ! actualiza las de npm)",
  })
end

return M
