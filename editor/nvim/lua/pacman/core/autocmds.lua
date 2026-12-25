local group = vim.api.nvim_create_augroup("pacman_core", { clear = true })
local function on(event, opts)
  vim.api.nvim_create_autocmd(event, vim.tbl_extend("force", { group = group }, opts))
end

on("TextYankPost", {
  callback = function() vim.hl.on_yank({ higroup = "PacmanYank", timeout = 160 }) end,
})

-- Volver a la última posición
on("BufReadPost", {
  callback = function(ev)
    if vim.bo[ev.buf].filetype == "gitcommit" then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Recargar archivos cambiados fuera de Neovim
on({ "FocusGained", "TermClose" }, {
  callback = function()
    if vim.bo.buftype == "" then
      vim.cmd("checktime")
    end
  end,
})

-- Crear las carpetas que falten al guardar
on("BufWritePre", {
  callback = function(ev)
    if not ev.match:match("^%w%w+:[\\/][\\/]") then
      vim.fn.mkdir(vim.fn.fnamemodify(ev.match, ":p:h"), "p")
    end
  end,
})

on("FileType", {
  pattern = { "help", "qf", "checkhealth", "man", "gitsigns-blame", "nvim-undotree" },
  callback = function(ev)
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true, nowait = true })
  end,
})

on("FileType", {
  pattern = { "markdown", "gitcommit", "text" },
  callback = function() vim.wo[0][0].wrap = true end,
})

on("FileType", {
  pattern = { "php", "python", "rust", "blade" },
  callback = function() vim.bo.shiftwidth = 4 end,
})

on("VimResized", { command = "tabdo wincmd =" })

vim.filetype.add({
  pattern = {
    [".*%.blade%.php"] = "blade",
    [".*/%.env%..*"] = "sh",
  },
})
