-- Atajos generales. Los de cada plugin viven junto a su plugin.
local map = function(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

-- Movimiento por líneas visuales
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", "Abajo", { expr = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", "Arriba", { expr = true })

-- Ventanas
map("n", "<C-h>", "<C-w>h", "Ventana izquierda")
map("n", "<C-j>", "<C-w>j", "Ventana inferior")
map("n", "<C-k>", "<C-w>k", "Ventana superior")
map("n", "<C-l>", "<C-w>l", "Ventana derecha")
map("n", "<leader>-", "<cmd>split<cr>", "Dividir abajo")
map("n", "<leader>|", "<cmd>vsplit<cr>", "Dividir a la derecha")

-- Buffers
map("n", "<S-h>", "<cmd>bprevious<cr>", "Buffer anterior")
map("n", "<S-l>", "<cmd>bnext<cr>", "Buffer siguiente")
map("n", "<leader>bb", "<cmd>e #<cr>", "Alternar buffer")

-- Edición
map({ "n", "i", "x" }, "<C-s>", "<cmd>w<cr><esc>", "Guardar")
map("n", "<esc>", "<cmd>nohlsearch<cr><esc>", "Quitar resaltado")
map("x", "<", "<gv", "Reducir sangría")
map("x", ">", ">gv", "Aumentar sangría")
map("x", "J", ":m '>+1<cr>gv=gv", "Mover selección abajo")
map("x", "K", ":m '<-2<cr>gv=gv", "Mover selección arriba")
map("x", "p", '"_dP', "Pegar sin perder el registro")

-- Diagnósticos
map("n", "<leader>cd", vim.diagnostic.open_float, "Diagnóstico de la línea")

-- Interruptores
local function toggle(name, get, set)
  return function()
    local value = not get()
    set(value)
    vim.notify(name .. (value and " activado" or " desactivado"))
  end
end
local function toggle_opt(name, opt)
  return toggle(name, function() return vim.wo[opt] end, function(v) vim.wo[opt] = v end)
end
map(
  "n",
  "<leader>uf",
  toggle(
    "Formato al guardar",
    function() return vim.g.pacman_autoformat end,
    function(v) vim.g.pacman_autoformat = v end
  ),
  "Formato al guardar"
)
map(
  "n",
  "<leader>ud",
  toggle("Diagnósticos", vim.diagnostic.is_enabled, function(v) vim.diagnostic.enable(v) end),
  "Diagnósticos"
)
map(
  "n",
  "<leader>uh",
  toggle(
    "Inlay hints",
    function() return vim.lsp.inlay_hint.is_enabled() end,
    function(v) vim.lsp.inlay_hint.enable(v) end
  ),
  "Inlay hints"
)
map("n", "<leader>uw", toggle_opt("Ajuste de línea", "wrap"), "Ajuste de línea")
map("n", "<leader>ur", toggle_opt("Números relativos", "relativenumber"), "Números relativos")

-- Sesión
map("n", "<leader>qq", "<cmd>qa<cr>", "Salir")
map("n", "<leader>l", "<cmd>Lazy<cr>", "Plugins")
map("n", "<leader>h", function() require("pacman.dashboard").open() end, "Inicio (dashboard)")
map("t", "<esc><esc>", "<C-\\><C-n>", "Salir del modo terminal")
