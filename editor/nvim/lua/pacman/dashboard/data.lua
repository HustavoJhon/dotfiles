-- Archivos y proyectos recientes.
local M = {}

-- Se calculan una vez por apertura: redimensionar no vuelve a leer el disco.
local cache = {}
local MAX_FILES, MAX_PROJECTS = 5, 4

function M.reset() cache = {} end

local ROOTS = { ".git", "composer.json", "package.json", "Cargo.toml", "pyproject.toml" }

local function find_files(limit)
  local out, seen = {}, {}
  for _, file in ipairs(vim.v.oldfiles) do
    if #out >= limit then
      break
    end
    local path = vim.fs.normalize(file)
    if not seen[path] and not path:find("/%.git/") and not path:find("^/tmp/") then
      seen[path] = true
      local stat = vim.uv.fs_stat(path)
      if stat and stat.type == "file" then
        out[#out + 1] = path
      end
    end
  end
  return out
end

-- Primero los proyectos de los archivos recientes; el resto se completa con los
-- repositorios de vim.g.pacman_project_dirs ordenados por actividad de git.
local function find_projects(limit)
  local out, seen = {}, {}
  local function add(root)
    if root and not seen[root] and root ~= vim.env.HOME and #out < limit then
      seen[root] = true
      out[#out + 1] = root
    end
  end
  for i = 1, math.min(#vim.v.oldfiles, 40) do
    local path = vim.fs.normalize(vim.v.oldfiles[i])
    if not path:find("^/tmp/") and vim.uv.fs_stat(path) then
      add(vim.fs.root(path, ".git") or vim.fs.root(path, ROOTS))
    end
  end
  if #out < limit then
    local repos = {}
    for _, base in ipairs(vim.g.pacman_project_dirs or {}) do
      base = vim.fs.normalize(base)
      for name, kind in vim.fs.dir(base, { depth = 2 }) do
        if kind == "directory" then
          local stat = vim.uv.fs_stat(base .. "/" .. name .. "/.git/index")
          if stat then
            repos[#repos + 1] = { path = base .. "/" .. name, time = stat.mtime.sec }
          end
        end
      end
    end
    table.sort(repos, function(a, b) return a.time > b.time end)
    for _, repo in ipairs(repos) do
      add(repo.path)
    end
  end
  return out
end

function M.recent_files(limit)
  cache.files = cache.files or find_files(MAX_FILES)
  return vim.list_slice(cache.files, 1, limit)
end

function M.recent_projects(limit)
  cache.projects = cache.projects or find_projects(MAX_PROJECTS)
  return vim.list_slice(cache.projects, 1, limit)
end

-- Acorta por la izquierda conservando el nombre del archivo.
function M.shorten(path, width)
  path = vim.fn.fnamemodify(path, ":~")
  if vim.fn.strdisplaywidth(path) <= width then
    return path
  end
  local parts = vim.split(path, "/")
  while #parts > 2 and vim.fn.strdisplaywidth("…/" .. table.concat(parts, "/")) > width do
    table.remove(parts, 1)
  end
  local short = "…/" .. table.concat(parts, "/")
  local n = vim.fn.strchars(short)
  return n <= width and short or "…" .. vim.fn.strcharpart(short, n - width + 1)
end

return M
