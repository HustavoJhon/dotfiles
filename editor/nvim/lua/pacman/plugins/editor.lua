return {
  {
    "nvim-mini/mini.nvim",
    event = { "BufReadPre", "BufNewFile", "InsertEnter" },
    init = function()
      -- Iconos: se cargan cuando alguien pide nvim-web-devicons o mini.icons.
      package.preload["nvim-web-devicons"] = function()
        require("mini.icons").mock_nvim_web_devicons()
        return package.loaded["nvim-web-devicons"]
      end
    end,
    config = function()
      require("mini.icons").setup()
      require("mini.pairs").setup()
      require("mini.ai").setup({ n_lines = 300 })
      require("mini.surround").setup({
        mappings = {
          add = "gsa",
          delete = "gsd",
          replace = "gsr",
          find = "gsf",
          find_left = "gsF",
          highlight = "gsh",
          update_n_lines = "",
        },
      })
    end,
  },
}
