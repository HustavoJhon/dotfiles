-- Pruebas de la configuración. No necesitan red ni plugins:
--   nvim -l editor/nvim/tests/run.lua
local root = vim.fs.dirname(vim.fs.dirname(vim.fs.abspath(debug.getinfo(1, "S").source:sub(2))))
vim.opt.rtp:prepend(root)
package.path = root .. "/lua/?.lua;" .. root .. "/lua/?/init.lua;" .. package.path

local failed, total = 0, 0
local function test(name, fn)
  total = total + 1
  local ok, err = xpcall(fn, debug.traceback)
  if not ok then
    failed = failed + 1
  end
  io.stdout:write((ok and "ok    " or "FALLO ") .. name .. (ok and "" or "\n      " .. err) .. "\n")
end
local function eq(got, want, what)
  if not vim.deep_equal(got, want) then
    error(("%s: %s, se esperaba %s"):format(what or "valor", vim.inspect(got), vim.inspect(want)), 2)
  end
end
local function files(dir)
  return vim.fs.find(
    function() return true end,
    { path = root .. "/" .. dir, type = "file", limit = math.huge }
  )
end
local function read(path) return table.concat(vim.fn.readfile(path), "\n") end
local function project(paths)
  local dir = vim.fn.tempname()
  for _, path in ipairs(paths) do
    vim.fn.mkdir(vim.fs.dirname(dir .. "/" .. path), "p")
    vim.fn.writefile({ "" }, dir .. "/" .. path)
  end
  return dir
end

test("la versión mínima coincide en init.lua y languages.json", function()
  local min = require("pacman.core.tools").spec().min_neovim
  assert(read(root .. "/init.lua"):find("nvim-" .. min:gsub("%.0$", ""), 1, true), min)
end)

test("todos los archivos Lua compilan", function()
  for _, path in ipairs(files(".")) do
    if path:match("%.lua$") then
      assert(loadfile(path))
    end
  end
end)

test("sin rutas absolutas de usuario", function()
  for _, path in ipairs(files(".")) do
    if not path:match("/tests/") and not path:match("%.git/") then
      assert(not read(path):find("/home/%w"), path)
    end
  end
end)

test("cada servidor tiene archivo y pertenece a un lenguaje", function()
  local declared = {}
  for _, lang in ipairs(require("pacman.core.tools").spec().languages) do
    for _, server in ipairs(lang.servers) do
      declared[server] = true
    end
  end
  local listed = {}
  for _, server in ipairs(require("pacman.core.lsp").servers) do
    listed[server] = true
    assert(vim.uv.fs_stat(root .. "/lsp/" .. server .. ".lua"), server)
  end
  eq(declared, listed, "servidores")
end)

test("lenguajes: selección, all y desconocidos", function()
  local tools = require("pacman.core.tools")
  eq(#tools.resolve({ "php", "rust" }), 2)
  eq(#tools.resolve({ "all" }), #tools.ids())
  local langs, unknown = tools.resolve({ "php", "cobol" })
  eq(langs, nil)
  eq(unknown, "cobol")
  eq(tools.resolve({}), {}, "sin lenguajes")
end)

test("fotogramas del pingüino completos", function()
  local sprite = require("pacman.dashboard.sprite")
  for name, count in pairs({ grande = 98, mediano = 98, mini = 1 }) do
    local s = sprite.load(name)
    eq(s.count, count, name)
    eq(#s.lines, 1 + s.count * s.rows, name .. " (filas)")
    for frame = 0, s.count - 1 do
      for r = 1, s.rows do
        local width = 0
        for _, chunk in ipairs(sprite.decode(sprite.row(s, frame, r))) do
          width = width + vim.api.nvim_strwidth(chunk[1])
        end
        assert(width <= s.cols, ("%s: fotograma %d, fila %d"):format(name, frame, r))
      end
    end
  end
end)

test("el renderizador reproduce los fotogramas guardados", function()
  local copy = vim.fn.tempname()
  vim.fn.mkdir(copy .. "/scripts", "p")
  assert(vim.uv.fs_copyfile(root .. "/scripts/render_pinguino.lua", copy .. "/scripts/render_pinguino.lua"))
  local res = vim.system({ vim.v.progpath, "-l", copy .. "/scripts/render_pinguino.lua", "mini" }):wait(60000)
  eq(res.code, 0, "salida")
  local path = "/lua/pacman/dashboard/frames/mini.txt"
  eq(read(copy .. path), read(root .. path), "mini.txt")
end)

test("la animación usa imagen fija en terminales limitadas", function()
  local motion = require("pacman.dashboard.motion")
  local names = { "TERM", "COLORTERM", "SSH_TTY", "SSH_CONNECTION", "WT_SESSION", "PACMAN_REDUCED_MOTION" }
  local saved = {}
  for _, name in ipairs(names) do
    saved[name] = vim.env[name]
  end
  local function reduced(env)
    for _, name in ipairs(names) do
      vim.env[name] = env[name]
    end
    return motion.limited() ~= nil
  end
  eq(reduced({ TERM = "foot", COLORTERM = "truecolor" }), false, "foot")
  eq(reduced({ TERM = "tmux-256color", COLORTERM = "truecolor" }), false, "tmux")
  eq(reduced({ TERM = "xterm-256color", WT_SESSION = "x" }), false, "Windows Terminal")
  eq(reduced({ TERM = "linux" }), true, "consola")
  eq(reduced({ TERM = "xterm-256color" }), true, "sin color de 24 bits")
  eq(reduced({ TERM = "foot", COLORTERM = "truecolor", SSH_TTY = "/dev/pts/1" }), true, "SSH")
  local result
  vim.env.PACMAN_REDUCED_MOTION = "0"
  motion.reduced(function(value) result = value end)
  eq(result, false, "la variable manda sobre la detección")
  for _, name in ipairs(names) do
    vim.env[name] = saved[name]
  end
end)

test("PHP: solo usa lo que el proyecto y el equipo tienen", function()
  local detect = require("pacman.core.php").detect
  local real = vim.fn.executable
  local function with(available, paths)
    local dir = project(vim.list_extend({ "src/a.php" }, paths))
    ---@diagnostic disable-next-line: duplicate-set-field
    vim.fn.executable = function(name) return vim.tbl_contains(available, name) and 1 or 0 end
    local got = detect(vim.fn.bufadd(dir .. "/src/a.php"))
    vim.fn.executable = real
    return got
  end
  local laravel = { "composer.json", "pint.json", "phpstan.neon", "vendor/bin/pint", "vendor/bin/phpstan" }

  local without = with({}, laravel)
  eq({ without.uses_pint, without.pint, without.phpstan_root }, { true, false, nil }, "sin PHP")
  local full = with({ "php", "composer" }, laravel)
  eq({ full.composer, full.pint, full.phpstan_root ~= nil }, { true, true, true }, "con PHP")
  local plain = with({ "php" }, { "composer.json" })
  eq({ plain.uses_pint, plain.pint, plain.phpstan_root }, { false, false, nil }, "sin herramientas")
end)

test("barra superior: nombres repetidos llevan su carpeta", function()
  local names = require("pacman.tabline").names
  eq(names({ "/a/x/init.lua", "/a/y/init.lua", "/a/main.go", "" }), {
    "x/init.lua",
    "y/init.lua",
    "main.go",
    "sin nombre",
  })
end)

test("barra superior: el archivo activo siempre cabe", function()
  local fit = require("pacman.tabline").fit
  eq({ fit({ 10, 10, 10 }, 2, 40) }, { 1, 3 }, "caben todos")
  eq({ fit({ 10, 10, 10, 10 }, 4, 20) }, { 3, 4 }, "último activo")
  eq({ fit({ 10, 10, 10 }, 2, 5) }, { 2, 2 }, "sin espacio")
end)

test("barra superior: se dibuja y escapa los nombres", function()
  local tabline = require("pacman.tabline")
  local buf = vim.fn.bufadd(vim.fn.tempname() .. "/100%l.txt")
  vim.bo[buf].buflisted = true
  local res = vim.api.nvim_eval_statusline(tabline.render(), { use_tabline = true, maxwidth = 200 })
  assert(res.str:find("100%l.txt", 1, true), res.str)
end)

test("barra superior: función bajo el cursor", function()
  local buf = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "function M:play()", "  local x = 1", "end", "", "y = 2" })
  vim.treesitter.start(buf, "lua")
  vim.treesitter.get_parser(buf, "lua"):parse()
  vim.api.nvim_win_set_cursor(0, { 2, 4 })
  eq(require("pacman.tabline").symbol(buf), "M:play")
  vim.api.nvim_win_set_cursor(0, { 5, 0 })
  eq(require("pacman.tabline").symbol(buf), "")
end)

io.stdout:write(("\n%d pruebas, %d fallos\n"):format(total, failed))
os.exit(failed == 0 and 0 or 1)
