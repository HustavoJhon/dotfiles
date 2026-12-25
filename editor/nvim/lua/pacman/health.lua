-- :checkhealth pacman
local M = {}
local health = vim.health

local function program(names, label, required, advice)
  for _, name in ipairs(names) do
    if vim.fn.executable(name) == 1 then
      return health.ok(label .. ": " .. vim.fn.exepath(name))
    end
  end
  health[required and "error" or "warn"](label .. ": no encontrado", advice)
end

function M.check()
  local tools = require("pacman.core.tools")

  health.start("PACMAN: requisitos")
  local min = tools.spec().min_neovim
  if vim.version.ge(vim.version(), min) then
    health.ok("Neovim " .. tostring(vim.version()))
  else
    health.error("Hace falta Neovim " .. min .. " o superior")
  end
  program({ "git" }, "git", true)
  program({ "curl" }, "curl", true)
  program(
    { "cc", "gcc", "clang", "zig" },
    "compilador de C",
    true,
    "Necesario para los parsers de Treesitter"
  )
  if tools.tree_sitter_ok() then
    health.ok("tree-sitter CLI")
  else
    health.warn("tree-sitter CLI ausente o anterior a 0.26.1", "Ejecuta :PacmanInstall")
  end

  health.start("PACMAN: opcionales")
  program({ "rg" }, "ripgrep", false, "Buscar texto en el proyecto")
  program({ "fd", "fdfind" }, "fd", false, "Buscar archivos más rápido")
  program({ "lazygit" }, "lazygit", false, "<leader>gg")
  program({ "node" }, "Node.js", false, "Lo usan varios servidores de lenguaje")

  health.start("PACMAN: lenguajes")
  for _, lang in ipairs(tools.spec().languages) do
    if tools.installed(lang) then
      health.ok(lang.name)
    else
      health.info(("%s: sin instalar (:PacmanInstall %s)"):format(lang.name, lang.id))
    end
  end

  health.start("PACMAN: PHP en este proyecto")
  local php = require("pacman.core.php").detect(vim.api.nvim_get_current_buf())
  if not php.root then
    php = require("pacman.core.php").detect(vim.fn.bufadd(vim.fn.getcwd() .. "/index.php"))
  end
  if not php.root then
    health.info("No es un proyecto de Composer")
  else
    local function say(ok, yes, no) health[ok and "ok" or "info"](ok and yes or no) end
    say(php.php, "PHP disponible", "Sin PHP: hay LSP, pero no Pint ni PHPStan")
    say(php.composer, "Composer disponible", "Composer no encontrado")
    say(php.pint, "Pint formatea este proyecto", "Pint no disponible aquí")
    say(php.phpstan_root ~= nil, "PHPStan analiza este proyecto", "PHPStan no disponible aquí")
  end

  health.start("PACMAN: terminal")
  local reason = require("pacman.dashboard.motion").limited()
  if reason then
    health.info("Dashboard estático (" .. reason .. "); la tecla m activa la animación")
  else
    health.ok("Dashboard animado")
  end
end

return M
