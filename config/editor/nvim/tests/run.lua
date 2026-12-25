-- Pruebas de la configuración. No necesitan red ni plugins:
--   nvim -l config/editor/nvim/tests/run.lua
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

test("dashboard: los paneles caben y no se pisan en ningún tamaño", function()
  local view = require("pacman.dashboard.view")
  local modes = {}
  for cols = 30, 280, 7 do
    for rows = 10, 75, 5 do
      local v = view.compose(cols, rows)
      local size = cols .. "x" .. rows
      modes[v.mode] = true
      if rows >= 20 and cols >= 50 then
        assert(#v.lines <= rows, size .. ": sobran filas")
        for _, line in ipairs(v.lines) do
          assert(vim.api.nvim_strwidth(line) <= cols, size .. ": línea demasiado ancha")
        end
      end
      eq(v.items[1].key, "f", size)
      if v.mode ~= "pequeña" then
        assert(table.concat(v.lines, "\n"):find("Buscar archivo", 1, true), size .. ": acceso cortado")
      end
      -- El hueco de un panel en vivo debe estar libre en el texto de debajo.
      for name, slot in pairs(v.slots) do
        for i = 1, name ~= "logo" and slot.rows or 0 do
          local text = vim.fn.strcharpart(v.lines[slot.row + i], slot.col, slot.w)
          eq(vim.trim(text), "", size .. " " .. name)
        end
        local art = v.art
        if art then
          local aw = require("pacman.dashboard.sprite").size(art.name)
          local apart = slot.col >= art.col + aw or slot.col + slot.w <= art.col
          apart = apart or slot.row >= art.row + art.rows or slot.row + slot.rows <= art.row
          assert(apart, size .. ": " .. name .. " pisa el pingüino")
        end
      end
    end
  end
  for _, mode in ipairs({ "completa", "doble", "ancha", "alta", "pequeña" }) do
    assert(modes[mode], "nunca se usa: " .. mode)
  end
end)

test("dashboard: las flechas siguen la disposición", function()
  local step = require("pacman.dashboard.view").step
  local items = { { line = 1, x = 0 }, { line = 1, x = 20 }, { line = 2, x = 0 }, { line = 2, x = 20 } }
  eq(step(items, 1, "down"), 3, "abajo")
  eq(step(items, 1, "right"), 2, "derecha")
  eq(step(items, 4, "left"), 3, "izquierda")
  eq(step(items, 3, "down"), 1, "da la vuelta abajo")
  eq(step(items, 1, "up"), 3, "da la vuelta arriba")
  eq(step(items, 2, "right"), 2, "sin nada a la derecha")
end)

test("dashboard: lectura de CPU y procesos", function()
  local system = require("pacman.dashboard.system")
  eq({ system.parse_cpu("cpu  10 0 5 80 5 0 0 0 7 7\ncpu0 1 1 1 1") }, { 100, 85 }, "cpu")
  local fields = "S 1 1 1 0 -1 0 0 0 0 0 30 12 0 0 20 0 1 0 5 1000 77 9"
  eq({ system.parse_process("42 (Web (a) b) " .. fields) }, { "Web (a) b", 42, 77 }, "proceso")
  local before = { ["1"] = { name = "a", ticks = 10 }, ["2"] = { name = "b", ticks = 0 } }
  local now = {
    ["1"] = { pid = "1", name = "a", ticks = 60, pages = 1 },
    ["2"] = { pid = "2", name = "b", ticks = 0, pages = 9 },
    ["3"] = { pid = "3", name = "nuevo", ticks = 900, pages = 5 },
  }
  local top = system.top(before, now, 400, 4, 2)
  eq({ top[1].name, top[1].cpu, top[2].name }, { "a", 50, "b" }, "orden")
end)

test("dashboard: lectura de git, lenguajes y tareas", function()
  local project = require("pacman.dashboard.project")
  local s = project.parse_status(table.concat({
    "# branch.oid abc",
    "# branch.head main",
    "# branch.ab +2 -1",
    "# stash 3",
    "1 .M N... a",
    "1 M. N... b",
    "2 MM N... c",
    "u UU N... d",
    "? nuevo",
  }, "\n"))
  eq(s, {
    branch = "main",
    ahead = 2,
    behind = 1,
    stash = 3,
    changed = 2,
    staged = 2,
    conflicts = 1,
    untracked = 1,
  })
  local count, langs = project.parse_files("a.lua\0b/c.lua\0d.go\0LICENSE\0e.GO\0")
  eq({ count, langs[1].name, langs[1].share, langs[2].name }, { 5, "Go", 0.5, "Lua" }, "lenguajes")
  eq(project.parse_log("abc\0315\031uno\n"), { { hash = "abc", time = 5, subject = "uno" } }, "log")
  local tasks = project.parse_tasks(
    "a.lua\0"
      .. "3\0-- TO"
      .. "DO(ana): revisar\nb.c\0"
      .. "9\0/* FIX"
      .. "ME: roto */\nc.sh\0"
      .. "1\0# MITO"
      .. "DO: no\n"
  )
  eq(#tasks, 2, "tareas")
  eq({ tasks[1].kind, tasks[1].note, tasks[1].path, tasks[1].lnum }, { "FIXME", "roto", "b.c", 9 })
  eq({ tasks[2].kind, tasks[2].note }, { "TODO", "revisar" })
end)

test("dashboard: los paneles en vivo miden lo que deben", function()
  local panels = require("pacman.dashboard.panels")
  local d = {
    root = "/proyectos/uno",
    history = { 0, 0.5, 1 },
    shown = { cpu = 0.5, mem = 0.8, disk = 1 },
    system = {
      cpu = 1,
      temp = 101,
      cores = 128,
      mem_used = 2 ^ 40,
      mem_total = 2 ^ 41,
      disk_used = 2 ^ 43,
      disk_total = 2 ^ 44,
      load = { 120.5, 99.1, 80 },
      uptime = 1e7,
      top = { { name = ("largo"):rep(20), cpu = 12800, mem = 2 ^ 41 } },
    },
    git = {
      branch = ("rama"):rep(30),
      ahead = 3,
      behind = 2,
      staged = 1,
      changed = 1,
      untracked = 1,
      conflicts = 1,
      stash = 1,
    },
    log = { { hash = "abc1234", subject = ("ñandú "):rep(20), time = 0 } },
    tasks = { { kind = "TODO", path = "a/" .. ("x"):rep(60), lnum = 1, note = ("nota "):rep(20) } },
    files = { count = 9, langs = { { name = "Lua", share = 0.99 }, { name = "Go", share = 0.01 } } },
    tools = { "make" },
  }
  for _, w in ipairs({ 38, 54, 60 }) do
    for name, draw in pairs(panels.live) do
      for _, row in ipairs(draw(d, w, 5)) do
        eq(panels.width(panels.fit(row, w)), w, name)
      end
      draw({ root = "/", history = {}, shown = {} }, w, 5) -- aún sin datos
    end
  end
  eq(panels.cut("ñandú", 3), "ña…")
end)

io.stdout:write(("\n%d pruebas, %d fallos\n"):format(total, failed))
os.exit(failed == 0 and 0 or 1)
