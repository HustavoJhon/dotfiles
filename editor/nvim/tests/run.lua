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

test("fotogramas del banner completos", function()
  local sprite = require("pacman.dashboard.sprite")
  for _, name in ipairs({ "grande", "mediano", "pequeno", "mini" }) do
    local s = sprite.load(name)
    eq(s.count, sprite.load("grande").count, name)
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

test("el dashboard cabe y conserva los accesos en cualquier tamaño", function()
  package.loaded.lazy = package.loaded.lazy
    or { stats = function() return { loaded = 0, count = 0, startuptime = 0 } end }
  local view, sprite = require("pacman.dashboard.view"), require("pacman.dashboard.sprite")
  for cols = 24, 240, 9 do
    for rows = 8, 80, 3 do
      local v, at = view.compose(cols, rows), cols .. "x" .. rows
      assert(#v.items >= #view.actions, at .. ": faltan accesos")
      if rows >= 12 and cols >= 50 then
        assert(#v.lines <= rows, at .. ": más alto que la ventana")
        for _, line in ipairs(v.lines) do
          assert(vim.api.nvim_strwidth(line) <= cols, at .. ": más ancho que la ventana")
        end
      end
      if v.art then
        local w, h = sprite.size(v.art.name)
        assert(v.art.col >= 0 and v.art.col + w <= cols and v.art.row >= 0 and v.art.row + h <= rows, at)
      end
    end
  end
  eq(view.compose(145, 59).art.name, "grande", "145x59")
  eq(view.compose(80, 23).art.name, "pequeno", "80x24")
  eq(view.compose(60, 18).art.name, "mini", "60x19")
  eq(view.compose(40, 12).art, nil, "40x12")
end)

test("la animación corre una vez y no deja temporizador", function()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ "" }, 20))
  local anim = require("pacman.dashboard.animation").new(buf, "mini", 0, 0)
  anim:seek(0)
  anim:play()
  assert(anim:running(), "no arranca")
  assert(vim.wait(6000, function() return not anim:running() end, 10), "no termina")
  eq(anim.frame, anim.sprite.count - 1, "imagen final")
  anim:play()
  eq(anim:running(), false, "no se repite sola")
end)

test("el renderizador reproduce los fotogramas guardados", function()
  local copy = vim.fn.tempname()
  vim.fn.mkdir(copy .. "/scripts", "p")
  for _, path in ipairs({
    "/scripts/render_banner.lua",
    "/lua/pacman/dashboard/banner_colors.lua",
    "/lua/pacman/theme/palette.lua",
  }) do
    vim.fn.mkdir(vim.fs.dirname(copy .. path), "p")
    assert(vim.uv.fs_copyfile(root .. path, copy .. path))
  end
  vim.fn.mkdir(copy .. "/lua/pacman/dashboard/frames", "p")
  local res = vim.system({ vim.v.progpath, "-l", copy .. "/scripts/render_banner.lua", "mini" }):wait(60000)
  eq(res.code, 0, "salida")
  local path = "/lua/pacman/dashboard/frames/banner_mini.txt"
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

io.stdout:write(("\n%d pruebas, %d fallos\n"):format(total, failed))
os.exit(failed == 0 and 0 or 1)
