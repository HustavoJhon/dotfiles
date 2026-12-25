vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Ajustes propios. Se pueden cambiar en caliente con :lua vim.g.<nombre> = ...
vim.g.pacman_autoformat = false -- formatear al guardar (<leader>uf)
vim.g.pacman_project_dirs = { "~/Projects", "~/Work" } -- donde buscar proyectos
-- vim.g.pacman_reduced_motion = true -- fuerza el dashboard estatico

-- Proveedores remotos que no se usan: evita buscarlos.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

local o = vim.o

-- Interfaz
-- La consola de Linux y terminales muy básicas no entienden color de 24 bits.
local term = vim.env.TERM or ""
o.termguicolors = not (term == "linux" or term == "dumb" or term:find("^vt%d"))
o.background = "dark"
o.number = true
o.relativenumber = false
o.cursorline = true
o.signcolumn = "yes"
o.laststatus = 3
o.showmode = false
o.ruler = false
o.cmdheight = 1
o.pumheight = 12
o.guicursor = "n-v-c-sm:block-Cursor,i-ci-ve-t:ver25-Cursor,r-cr-o:hor20-Cursor"
o.scrolloff = 6
o.sidescrolloff = 8
o.winborder = "rounded"
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.wrap = false
o.linebreak = true
o.breakindent = true
o.list = true
vim.opt.listchars = { tab = "  ", trail = "·", nbsp = "␣", extends = "›", precedes = "‹" }
vim.opt.fillchars =
  { eob = " ", fold = " ", foldopen = "\u{f47c}", foldclose = "\u{f460}", foldsep = " ", diff = "╱" }
vim.opt.shortmess:append({ I = true, W = true, c = true, S = true })

-- Edición
o.expandtab = true
o.tabstop = 4
o.shiftwidth = 2
o.softtabstop = -1
o.shiftround = true
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.virtualedit = "block"
o.confirm = true
o.undofile = true
o.undolevels = 10000
o.updatetime = 250
o.timeoutlen = 400
o.mouse = "a"
o.foldlevel = 99
o.foldlevelstart = 99
o.foldtext = ""

if vim.fn.executable("rg") == 1 then
  o.grepprg = "rg --vimgrep --smart-case"
  o.grepformat = "%f:%l:%c:%m"
end

-- Herramientas de Mason disponibles sin tener que cargar el plugin.
-- Las de npm van al final para no tapar las del sistema.
local data = vim.fn.stdpath("data")
local sep = vim.fn.has("win32") == 1 and ";" or ":"
vim.env.PATH = table.concat({ data .. "/mason/bin", vim.env.PATH, data .. "/npm/node_modules/.bin" }, sep)
