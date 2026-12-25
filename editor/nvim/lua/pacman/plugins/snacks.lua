-- Un solo plugin para buscador, explorador, avisos, lazygit y terminal.
local TITLES = {
  buffers = "Buffers",
  command_history = "Historial de comandos",
  diagnostics = "Diagnósticos",
  explorer = "Explorador",
  files = "Archivos",
  git_branches = "Ramas",
  git_files = "Archivos de git",
  git_log = "Historial",
  git_log_file = "Historial del archivo",
  git_status = "Estado de git",
  grep = "Buscar texto",
  grep_word = "Buscar palabra",
  help = "Ayuda",
  keymaps = "Atajos",
  lines = "Líneas",
  lsp_declarations = "Declaraciones",
  lsp_definitions = "Definiciones",
  lsp_implementations = "Implementaciones",
  lsp_references = "Referencias",
  lsp_symbols = "Símbolos",
  lsp_type_definitions = "Tipos",
  lsp_workspace_symbols = "Símbolos del proyecto",
  projects = "Proyectos",
  recent = "Recientes",
  undo = "Historial de cambios",
}

local function pick(source, opts)
  return function() Snacks.picker[source](opts) end
end

local function with_titles(sources)
  for source, title in pairs(TITLES) do
    sources[source] = vim.tbl_extend("force", { title = title }, sources[source] or {})
  end
  return sources
end

-- Snacks busca proyectos justo debajo de cada carpeta; aquí hay un nivel más.
local function project_dirs()
  local dirs = {}
  for _, base in ipairs(vim.g.pacman_project_dirs or {}) do
    base = vim.fs.normalize(base)
    for name, kind in vim.fs.dir(base) do
      if kind == "directory" then
        dirs[#dirs + 1] = base .. "/" .. name
      end
    end
  end
  return dirs
end

return {
  {
    "folke/snacks.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      bigfile = { enabled = true },
      quickfile = { enabled = true },
      explorer = { enabled = true, replace_netrw = true },
      indent = { enabled = true, animate = { enabled = false }, scope = { enabled = true } },
      input = { enabled = true },
      notifier = { enabled = true, style = "compact", timeout = 2500 },
      picker = {
        enabled = true,
        prompt = "󰮯 ",
        -- Los ocultos se muestran siempre: su indicador solo estorba.
        toggles = { hidden = false },
        sources = with_titles({
          files = { hidden = true },
          grep = { hidden = true },
          explorer = { hidden = true, layout = { layout = { width = 34 } } },
          projects = {
            dev = project_dirs,
            confirm = function(picker, item)
              picker:close()
              if item then
                vim.fn.chdir(item.file)
                Snacks.picker.files({ cwd = item.file })
              end
            end,
          },
        }),
      },
      dashboard = { enabled = false }, -- el dashboard es propio
      scroll = { enabled = false },
      image = { enabled = false },
    },
    keys = {
      { "<leader><space>", pick("files"), desc = "Buscar archivo" },
      { "<leader>/", pick("grep"), desc = "Buscar texto" },
      { "<leader>,", pick("buffers"), desc = "Buffers" },
      { "<leader>:", pick("command_history"), desc = "Historial de comandos" },
      { "<leader>e", function() Snacks.explorer() end, desc = "Explorador" },

      { "<leader>ff", pick("files"), desc = "Archivos" },
      { "<leader>fr", pick("recent"), desc = "Recientes" },
      { "<leader>fp", pick("projects"), desc = "Proyectos" },
      { "<leader>fg", pick("git_files"), desc = "Archivos de git" },
      {
        "<leader>fc",
        function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end,
        desc = "Configuración",
      },
      { "<leader>fR", function() Snacks.rename.rename_file() end, desc = "Renombrar archivo" },

      { "<leader>sg", pick("grep"), desc = "Texto" },
      { "<leader>sw", pick("grep_word"), desc = "Palabra o selección", mode = { "n", "x" } },
      { "<leader>sb", pick("lines"), desc = "Líneas del buffer" },
      { "<leader>sd", pick("diagnostics"), desc = "Diagnósticos" },
      { "<leader>sh", pick("help"), desc = "Ayuda" },
      { "<leader>sk", pick("keymaps"), desc = "Atajos" },
      { "<leader>sr", pick("resume"), desc = "Reanudar búsqueda" },
      { "<leader>su", pick("undo"), desc = "Historial de cambios" },
      { "<leader>sn", function() Snacks.notifier.show_history() end, desc = "Avisos" },

      { "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
      { "<leader>gs", pick("git_status"), desc = "Estado" },
      { "<leader>gl", pick("git_log"), desc = "Historial" },
      { "<leader>gf", pick("git_log_file"), desc = "Historial del archivo" },
      { "<leader>gB", pick("git_branches"), desc = "Ramas" },

      { "<leader>bd", function() Snacks.bufdelete() end, desc = "Cerrar buffer" },
      { "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Cerrar los demas" },
      { "<C-/>", function() Snacks.terminal() end, desc = "Terminal", mode = { "n", "t" } },
      { "<C-_>", function() Snacks.terminal() end, desc = "which_key_ignore", mode = { "n", "t" } },
    },
  },
}
