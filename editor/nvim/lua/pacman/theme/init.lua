local p = require("pacman.theme.palette")
local M = {}

-- Mezcla dos colores #rrggbb; t = 0 devuelve a, t = 1 devuelve b.
function M.blend(a, b, t)
  local function ch(c, i) return tonumber(c:sub(i, i + 1), 16) end
  local out = "#"
  for i = 2, 6, 2 do
    out = out .. ("%02x"):format(math.floor(ch(a, i) + (ch(b, i) - ch(a, i)) * t + 0.5))
  end
  return out
end

function M.highlights()
  return {
    -- Editor
    Normal = { fg = p.fg, bg = p.bg },
    NormalFloat = { fg = p.fg, bg = p.bg },
    FloatBorder = { fg = p.purple, bg = p.bg },
    FloatTitle = { fg = p.bg, bg = p.pink, bold = true },
    FloatFooter = { fg = p.lilac, bg = p.bg },
    WinSeparator = { fg = p.bg2, bg = p.bg },
    SignColumn = { bg = p.bg },
    FoldColumn = { fg = p.bg3, bg = p.bg },
    Folded = { fg = p.lilac, bg = p.bg_soft },
    CursorLine = { bg = p.bg_soft },
    CursorLineNr = { fg = p.pink, bg = p.bg_soft, bold = true },
    LineNr = { fg = p.bg3 },
    Cursor = { fg = p.bg, bg = p.pink },
    Visual = { bg = p.plum },
    Search = { fg = p.bg, bg = p.lilac },
    IncSearch = { fg = p.bg, bg = p.pink, bold = true },
    CurSearch = { link = "IncSearch" },
    MatchParen = { fg = p.pink, bg = p.bg2, bold = true },
    Directory = { fg = p.lilac },
    Title = { fg = p.pink, bold = true },
    PacmanYank = { fg = p.bg, bg = p.lilac },
    StatusLine = { fg = p.fg_dim, bg = p.bg },
    StatusLineNC = { fg = p.gray, bg = p.bg },
    TabLineFill = { fg = p.gray, bg = p.bg },
    TabLineSel = { fg = p.bg, bg = p.pink, bold = true },
    QuickFixLine = { bg = p.plum },

    -- Barra superior: cada píldora y sus extremos redondeados
    PacmanTab = { fg = p.fg_dim, bg = p.bg1 },
    PacmanTabCap = { fg = p.bg1, bg = p.bg },
    PacmanTabActive = { fg = p.bg, bg = p.pink, bold = true },
    PacmanTabActiveCap = { fg = p.pink, bg = p.bg },
    PacmanTabProject = { fg = p.bg, bg = p.lilac, bold = true },
    PacmanTabProjectCap = { fg = p.lilac, bg = p.bg },
    PacmanTabSymbol = { fg = p.lilac, bg = p.bg1 },
    PacmanTabSymbolCap = { fg = p.bg1, bg = p.bg },
    PacmanTabMore = { fg = p.gray, bg = p.bg },

    -- Diagnósticos sin fondo en la columna de signos
    DiagnosticSignError = { fg = p.red },
    DiagnosticSignWarn = { fg = p.yellow },
    DiagnosticSignInfo = { fg = p.blue },
    DiagnosticSignHint = { fg = p.lilac },
    DiagnosticHint = { fg = p.lilac },
    DiagnosticVirtualTextHint = { fg = p.lilac },
    LspInlayHint = { fg = p.bg3, italic = true },
    LspReferenceText = { bg = p.bg1 },
    LspReferenceRead = { bg = p.bg1 },
    LspReferenceWrite = { bg = p.plum },

    -- Menus y autocompletado
    Pmenu = { fg = p.fg, bg = p.bg },
    PmenuSel = { bg = p.plum, bold = true },
    PmenuBorder = { fg = p.purple, bg = p.bg },
    PmenuThumb = { bg = p.purple },
    BlinkCmpMenu = { fg = p.fg, bg = p.bg },
    BlinkCmpMenuBorder = { fg = p.purple, bg = p.bg },
    BlinkCmpMenuSelection = { bg = p.plum, bold = true },
    BlinkCmpDocBorder = { fg = p.bg3, bg = p.bg },
    BlinkCmpLabelMatch = { fg = p.pink, bold = true },
    BlinkCmpKind = { fg = p.lilac },
    BlinkCmpGhostText = { fg = p.bg3, italic = true },

    -- Snacks: buscador, explorador, avisos
    SnacksPicker = { fg = p.fg, bg = p.bg },
    SnacksPickerBorder = { fg = p.purple, bg = p.bg },
    SnacksPickerTitle = { fg = p.bg, bg = p.pink, bold = true },
    SnacksPickerPrompt = { fg = p.pink },
    SnacksPickerMatch = { fg = p.pink, bold = true },
    SnacksPickerDir = { fg = p.gray },
    SnacksPickerDirectory = { fg = p.lilac },
    SnacksPickerTree = { fg = p.bg2 },
    SnacksPickerListCursorLine = { bg = p.plum },
    SnacksIndent = { fg = p.bg1 },
    SnacksIndentScope = { fg = p.purple },
    SnacksInputBorder = { fg = p.purple, bg = p.bg },
    SnacksInputTitle = { fg = p.bg, bg = p.pink, bold = true },
    SnacksInputIcon = { fg = p.pink },
    SnacksNotifierInfo = { fg = p.fg, bg = p.bg },
    SnacksNotifierBorderInfo = { fg = p.purple, bg = p.bg },
    SnacksNotifierIconInfo = { fg = p.lilac },
    SnacksNotifierTitleInfo = { fg = p.pink },

    -- which-key, git, lazy, mason
    WhichKey = { fg = p.pink },
    WhichKeyGroup = { fg = p.lilac },
    WhichKeyDesc = { fg = p.fg },
    WhichKeySeparator = { fg = p.bg3 },
    GitSignsAdd = { fg = p.green, bg = p.bg },
    GitSignsChange = { fg = p.lilac, bg = p.bg },
    GitSignsDelete = { fg = p.red, bg = p.bg },
    GitSignsCurrentLineBlame = { fg = p.bg3, italic = true },
    LazyH1 = { fg = p.bg, bg = p.pink, bold = true },
    LazyButtonActive = { fg = p.bg, bg = p.lilac, bold = true },
    LazySpecial = { fg = p.lilac },
    MasonHeader = { fg = p.bg, bg = p.pink, bold = true },
    MasonHighlight = { fg = p.lilac },
    MasonHighlightBlockBold = { fg = p.bg, bg = p.lilac, bold = true },

    -- Dashboard
    PacmanTitle = { fg = p.pink, bold = true },
    PacmanKey = { fg = p.yellow, bold = true },
    PacmanIcon = { fg = p.lilac },
    PacmanText = { fg = p.fg },
    PacmanDim = { fg = p.gray },
    PacmanRule = { fg = p.bg2 },
    PacmanDot = { fg = p.fg_soft },
    PacmanYellow = { fg = p.yellow },
    PacmanCursorLine = { bg = p.plum },
    PacmanBorder = { fg = M.blend(p.purple, p.bg, 0.45) },
    PacmanPink = { fg = p.pink },
    PacmanRed = { fg = p.red },
    PacmanOrange = { fg = p.orange },
    PacmanGreen = { fg = p.green },
    PacmanAqua = { fg = p.aqua },
  }
end

-- El margen de la terminal también usa el fondo PACMAN mientras Neovim esta
-- abierto (OSC 11) y recupera el suyo al salir o suspender (OSC 111).
local function sync_terminal()
  local group = vim.api.nvim_create_augroup("pacman_terminal_bg", { clear = true })
  local function on(events, sequence)
    vim.api.nvim_create_autocmd(events, {
      group = group,
      callback = function()
        if #vim.api.nvim_list_uis() > 0 then
          vim.api.nvim_ui_send(sequence)
        end
      end,
    })
  end
  on({ "UIEnter", "VimResume" }, "\27]11;" .. p.bg .. "\27\\")
  on({ "VimLeavePre", "VimSuspend" }, "\27]111\27\\")
end

function M.setup()
  require("gruvbox").setup({
    contrast = "",
    transparent_mode = false,
    italic = { strings = false, comments = true, emphasis = true, folds = false, operators = false },
    palette_overrides = {
      dark0 = p.bg,
      bright_purple = p.pink,
      neutral_purple = p.purple,
    },
    overrides = M.highlights(),
  })
  vim.cmd.colorscheme("gruvbox")
  sync_terminal()
end

function M.lualine()
  local function mode(color)
    return {
      a = { fg = p.bg, bg = color, gui = "bold" },
      b = { fg = p.fg_soft, bg = p.bg1 },
      c = { fg = p.fg_dim, bg = p.bg },
    }
  end
  return {
    normal = mode(p.pink),
    insert = mode(p.lilac),
    visual = mode(p.purple),
    replace = mode(p.orange),
    command = mode(p.yellow),
    terminal = mode(p.aqua),
    inactive = mode(p.bg3),
  }
end

return M
