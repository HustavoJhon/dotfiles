return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "\u{f0da}" },
        topdelete = { text = "\u{f0da}" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      preview_config = { border = "rounded" },
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc }) end
        map("n", "]h", function() gs.nav_hunk("next") end, "Cambio siguiente")
        map("n", "[h", function() gs.nav_hunk("prev") end, "Cambio anterior")
        map("n", "<leader>gp", gs.preview_hunk, "Ver cambio")
        map("n", "<leader>ga", gs.stage_hunk, "Preparar o quitar cambio")
        map("n", "<leader>gr", gs.reset_hunk, "Descartar cambio")
        map(
          "x",
          "<leader>ga",
          function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end,
          "Preparar selección"
        )
        map("n", "<leader>gA", gs.stage_buffer, "Preparar archivo")
        map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "Autor de la línea")
        map("n", "<leader>gt", gs.toggle_current_line_blame, "Autoría en línea")
        map("n", "<leader>gd", gs.diffthis, "Comparar con el índice")
        map({ "o", "x" }, "ih", gs.select_hunk, "Cambio de git")
      end,
    },
  },
}
