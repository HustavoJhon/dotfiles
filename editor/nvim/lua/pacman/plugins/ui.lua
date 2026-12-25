return {
  {
    "nvim-lualine/lualine.nvim",
    -- No se carga en el dashboard, que no muestra barra de estado.
    event = { "BufReadPost", "BufNewFile", "InsertEnter", "User PacmanDashboardClosed" },
    opts = function()
      local p = require("pacman.theme.palette")
      return {
        options = {
          theme = require("pacman.theme").lualine(),
          globalstatus = true,
          -- Con el buscador o el explorador delante, sigue mostrando el archivo.
          ignore_focus = {
            "snacks_picker_input",
            "snacks_picker_list",
            "snacks_picker_preview",
            "snacks_input",
            "snacks_notif",
          },
          component_separators = "",
          section_separators = { left = "\u{e0b4}", right = "\u{e0b6}" },
          -- La barra se actualiza por eventos; el sondeo queda al minimo.
          refresh = { statusline = 1000, tabline = 5000, winbar = 5000, refresh_time = 100 },
        },
        sections = {
          lualine_a = { { "mode", icon = "󰮯" } },
          lualine_b = { { "branch", icon = "\u{e725}" } },
          lualine_c = {
            { "filetype", icon_only = true, padding = { left = 1, right = 0 } },
            {
              "filename",
              path = 1,
              symbols = { modified = "●", readonly = "󰌾", unnamed = "sin nombre" },
            },
            {
              "diff",
              symbols = { added = "+", modified = "~", removed = "-" },
              diff_color = { added = { fg = p.green }, modified = { fg = p.lilac }, removed = { fg = p.red } },
              source = function()
                local s = vim.b.gitsigns_status_dict
                return s and { added = s.added, modified = s.changed, removed = s.removed }
              end,
            },
          },
          lualine_x = {
            { "diagnostics", symbols = { error = "󰅚 ", warn = "󰀪 ", info = "󰋽 ", hint = "󰌶 " } },
            {
              "lsp_status",
              icon = "󰊠",
              color = { fg = p.lilac },
              symbols = { done = "", separator = " " },
            },
          },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
        extensions = { "quickfix", "lazy", "mason" },
      }
    end,
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "helix",
      delay = 300,
      icons = { mappings = false },
      win = { border = "rounded" },
      spec = {
        { "<leader>b", group = "buffers" },
        { "<leader>c", group = "código", mode = { "n", "x" } },
        { "<leader>f", group = "archivos" },
        { "<leader>g", group = "git", mode = { "n", "x" } },
        { "<leader>q", group = "sesión" },
        { "<leader>s", group = "buscar", mode = { "n", "x" } },
        { "<leader>u", group = "interruptores" },
        { "gs", group = "rodear", mode = { "n", "x" } },
      },
    },
    keys = {
      {
        "<leader>?",
        function() require("which-key").show({ global = false }) end,
        desc = "Atajos del buffer",
      },
    },
  },
}
