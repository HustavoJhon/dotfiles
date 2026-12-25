local LEFT, RIGHT = "\u{e0b6}", "\u{e0b4}"

-- Los paneles de lualine (quickfix, lazy, mason) con los mismos extremos.
local function rounded(name)
  local ext = vim.deepcopy(require("lualine.extensions." .. name))
  local a = ext.sections.lualine_a
  if a and a[1] then
    a[1] = vim.tbl_extend(
      "force",
      type(a[1]) == "table" and a[1] or { a[1] },
      { separator = { left = LEFT, right = RIGHT } }
    )
  end
  local z = ext.sections.lualine_z
  if z and z[#z] then
    z[#z] = vim.tbl_extend(
      "force",
      type(z[#z]) == "table" and z[#z] or { z[#z] },
      { separator = { left = LEFT, right = RIGHT } }
    )
  end
  return ext
end

-- Resultado actual y total de la búsqueda resaltada.
local function search()
  if vim.v.hlsearch == 0 then
    return ""
  end
  local ok, found = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 100 })
  if not ok or (found.total or 0) == 0 then
    return ""
  end
  return ("%d/%s"):format(found.current, found.incomplete == 2 and "999+" or found.total)
end

-- Líneas (y caracteres) seleccionados en modo visual.
local function selection()
  local mode = vim.fn.mode()
  if not mode:find("[vV\22]") then
    return ""
  end
  local lines = math.abs(vim.fn.line("v") - vim.fn.line(".")) + 1
  if mode == "v" then
    return ("%d lín · %d car"):format(lines, vim.fn.wordcount().visual_chars or 0)
  end
  return lines .. " lín"
end

local function indent()
  local bo = vim.bo
  local width = bo.shiftwidth > 0 and bo.shiftwidth or bo.tabstop
  return bo.expandtab and "󱁐 " .. width or "󰌒 " .. bo.tabstop
end

-- Solo cuando se sale de lo normal: UTF-8 y saltos de línea de Unix.
local function unusual()
  local enc, out = vim.bo.fileencoding, {}
  if enc ~= "" and enc ~= "utf-8" then
    out[#out + 1] = enc
  end
  if vim.bo.fileformat ~= "unix" then
    out[#out + 1] = vim.bo.fileformat == "dos" and "CRLF" or "CR"
  end
  return table.concat(out, " ")
end

-- Lo secundario desaparece en ventanas estrechas.
local function wide() return vim.o.columns >= 100 end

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
          section_separators = { left = RIGHT, right = LEFT },
          -- La barra se actualiza por eventos; el sondeo queda al minimo.
          refresh = { statusline = 1000, tabline = 5000, winbar = 5000, refresh_time = 100 },
        },
        sections = {
          lualine_a = { { "mode", icon = "󰮯", separator = { left = LEFT, right = RIGHT } } },
          lualine_b = {
            { "branch", icon = "\u{e725}" },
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
          lualine_c = {
            {
              "filename",
              path = 1,
              symbols = { modified = "●", readonly = "󰌾", unnamed = "sin nombre" },
            },
            { "diagnostics", symbols = { error = "󰅚 ", warn = "󰀪 ", info = "󰋽 ", hint = "󰌶 " } },
          },
          lualine_x = {
            { search, icon = "󰍉", color = { fg = p.yellow } },
            { selection, icon = "󰒉", color = { fg = p.pink } },
            { unusual, color = { fg = p.orange } },
            {
              function() return "󰉶 auto" end,
              cond = function() return vim.g.pacman_autoformat end,
              color = { fg = p.green },
            },
            {
              "lsp_status",
              icon = "󰊠",
              color = { fg = p.lilac },
              symbols = { done = "", separator = " " },
            },
          },
          lualine_y = {
            { "filetype", colored = false, cond = wide },
            { indent, cond = wide },
            "progress",
          },
          lualine_z = { { "location", separator = { left = LEFT, right = RIGHT } } },
        },
        extensions = { rounded("quickfix"), rounded("lazy"), rounded("mason") },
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
