-- Datos del proyecto: lenguajes, git y tareas pendientes. Todo asíncrono.
local M = {}

-- Exige ":" o "(" detrás para no confundir la palabra suelta con una tarea.
M.TASKS = "\\b(TODO|FIXME|HACK)\\b[:(]"

local LANGS = {
  lua = "Lua",
  go = "Go",
  rs = "Rust",
  py = "Python",
  php = "PHP",
  js = "JavaScript",
  mjs = "JavaScript",
  cjs = "JavaScript",
  jsx = "JavaScript",
  ts = "TypeScript",
  tsx = "TypeScript",
  astro = "Astro",
  vue = "Vue",
  svelte = "Svelte",
  html = "HTML",
  css = "CSS",
  scss = "CSS",
  sh = "Shell",
  bash = "Shell",
  zsh = "Shell",
  sql = "SQL",
  c = "C",
  h = "C",
  cpp = "C++",
  hpp = "C++",
  cs = "C#",
  java = "Java",
  kt = "Kotlin",
  rb = "Ruby",
  qml = "QML",
  ps1 = "PowerShell",
  vim = "Vim",
}

local MANIFESTS = {
  { "Makefile", "make" },
  { "package.json", "npm" },
  { "composer.json", "composer" },
  { "go.mod", "go" },
  { "Cargo.toml", "cargo" },
  { "pyproject.toml", "python" },
  { "Dockerfile", "docker" },
  { "compose.yaml", "compose" },
  { "docker-compose.yml", "compose" },
}

-- Reparto por número de archivos de código.
---@param text string salida de "git ls-files -z"
function M.parse_files(text)
  local files, code, count = 0, 0, {}
  for path in text:gmatch("[^%z]+") do
    files = files + 1
    local lang = LANGS[(path:match("%.([%w]+)$") or ""):lower()]
    if lang then
      code = code + 1
      count[lang] = (count[lang] or 0) + 1
    end
  end
  local langs = {}
  for name, n in pairs(count) do
    langs[#langs + 1] = { name = name, share = n / code }
  end
  table.sort(langs, function(a, b)
    if a.share ~= b.share then
      return a.share > b.share
    end
    return a.name < b.name
  end)
  return files, langs
end

---@param text string salida de "git status --porcelain=v2 --branch --show-stash"
function M.parse_status(text)
  local s = { staged = 0, changed = 0, untracked = 0, conflicts = 0, stash = 0 }
  for line in vim.gsplit(text, "\n", { plain = true }) do
    local x, y = line:match("^[12] (.)(.)")
    if x then
      s.staged = s.staged + (x ~= "." and 1 or 0)
      s.changed = s.changed + (y ~= "." and 1 or 0)
    elseif line:find("^u ") then
      s.conflicts = s.conflicts + 1
    elseif line:find("^%? ") then
      s.untracked = s.untracked + 1
    elseif line:find("^# branch%.head ") then
      s.branch = line:sub(15)
    elseif line:find("^# branch%.ab ") then
      local ahead, behind = line:match("%+(%d+) %-(%d+)")
      s.ahead, s.behind = tonumber(ahead), tonumber(behind)
    elseif line:find("^# stash ") then
      s.stash = tonumber(line:match("%d+"))
    end
  end
  return s
end

---@param text string salida de git log con campos separados por \31
function M.parse_log(text)
  local out = {}
  for line in vim.gsplit(text, "\n", { plain = true, trimempty = true }) do
    local hash, time, subject = line:match("^(%x+)\31(%d+)\31(.*)$")
    if hash then
      out[#out + 1] = { hash = hash, time = tonumber(time), subject = subject }
    end
  end
  return out
end

---@param text string salida de "git grep -nz"
function M.parse_tasks(text)
  local out = {}
  for line in vim.gsplit(text, "\n", { plain = true, trimempty = true }) do
    local path, lnum, code = line:match("^([^%z]+)%z(%d+)%z(.*)$")
    if path then
      for _, kind in ipairs({ "FIXME", "TODO", "HACK" }) do
        local note = code:match("%f[%w_]" .. kind .. "[:(]%s*(.*)$")
        if note then
          -- Sin el cierre del comentario ni el autor que va entre paréntesis.
          note = vim.trim((note:gsub("^[%w_.@-]+%):?%s*", ""):gsub("%s*[%*%-]+/?>?%s*$", "")))
          out[#out + 1] = { kind = kind, path = path, lnum = tonumber(lnum), note = note }
          break
        end
      end
    end
  end
  local rank = { FIXME = 1, TODO = 2, HACK = 3 }
  for i, task in ipairs(out) do
    task.order = i
  end
  table.sort(out, function(a, b)
    if a.kind ~= b.kind then
      return rank[a.kind] < rank[b.kind]
    end
    return a.order < b.order
  end)
  return out
end

-- Proyecto de la carpeta actual o, fuera de un repositorio, el más reciente.
function M.root()
  local cwd = vim.fn.getcwd()
  return vim.fs.root(cwd, ".git") or require("pacman.dashboard.data").recent_projects(1)[1] or cwd
end

---@param root string
---@param done fun(field: string, value: any) se llama una vez por dato
function M.load(root, done)
  local tools = {}
  for _, m in ipairs(MANIFESTS) do
    if not vim.tbl_contains(tools, m[2]) and vim.uv.fs_stat(root .. "/" .. m[1]) then
      tools[#tools + 1] = m[2]
    end
  end
  done("tools", tools)
  if vim.fn.executable("git") == 0 or not vim.uv.fs_stat(root .. "/.git") then
    return done("git", false)
  end

  local function git(args, callback)
    -- Sin bloqueos opcionales: no estorba a un git que esté trabajando.
    local cmd = vim.list_extend({ "git", "--no-optional-locks", "-C", root }, args)
    vim.system(
      cmd,
      { text = true, timeout = 5000 },
      vim.schedule_wrap(function(res) callback(res.code, res.stdout or "") end)
    )
  end
  git(
    { "status", "--porcelain=v2", "--branch", "--show-stash" },
    function(code, out) done("git", code == 0 and M.parse_status(out) or false) end
  )
  git({ "log", "-n12", "--format=%h%x1f%ct%x1f%s" }, function(_, out) done("log", M.parse_log(out)) end)
  git({ "ls-files", "-z" }, function(_, out)
    local files, langs = M.parse_files(out)
    done("files", { count = files, langs = langs })
  end)
  git({ "grep", "-nzIE", "--untracked", "--max-count=20", "-e", M.TASKS }, function(code, out)
    -- 1 es "sin resultados"; otro código, un fallo o que tardó demasiado.
    done("tasks", code <= 1 and M.parse_tasks(out) or false)
  end)
end

return M
