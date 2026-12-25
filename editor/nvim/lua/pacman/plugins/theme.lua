return {
  {
    "ellisonleao/gruvbox.nvim",
    lazy = false,
    priority = 1100,
    config = function() require("pacman.theme").setup() end,
  },
}
