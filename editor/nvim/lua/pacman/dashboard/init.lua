-- Dashboard PACMAN: ventana, navegación y ciclo de vida de la animación.
local M = {}

local ns = vim.api.nvim_create_namespace("pacman_dashboard")
local ns_select = vim.api.nvim_create_namespace("pacman_select")
local FT = "pacman-dashboard"
local state -- { buf, win, items, anim, live, focused, reduced, saved }

local function sync()
  if not state then
    return
  end
  local visible = state.focused and vim.api.nvim_get_current_buf() == state.buf
  local animated = visible and state.reduced == false and not state.stopped
  if state.anim then
    if animated and state.anim.sprite.count > 1 then
      state.anim:play()
    else
      state.anim:pause()
    end
  end
  -- Con la animación en pausa los datos siguen al día, a menor ritmo.
  if visible then
    -- lualine puede cargarse con el dashboard abierto y mostrar sus barras.
    vim.o.laststatus, vim.o.showtabline = 0, 0
    state.live:play(animated)
  else
    state.live:pause()
  end
end

-- Mueve el cursor al elemento elegido y lo resalta.
local function select()
  local it = state.items[state.index]
  vim.api.nvim_buf_clear_namespace(state.buf, ns_select, 0, -1)
  if it then
    vim.api.nvim_win_set_cursor(state.win, { it.line, it.col })
    vim.api.nvim_buf_set_extmark(state.buf, ns_select, it.line - 1, it.col, {
      end_col = it.stop,
      hl_group = "PacmanCursorLine",
      hl_mode = "combine",
      priority = 50, -- bajo el color de los textos
    })
  end
end

local function render()
  local s = state
  if not s or not vim.api.nvim_buf_is_valid(s.buf) then
    return
  end
  local win = vim.fn.bufwinid(s.buf)
  if win == -1 then
    return
  end
  s.win = win
  local view = require("pacman.dashboard.view").compose(
    vim.api.nvim_win_get_width(win),
    vim.api.nvim_win_get_height(win)
  )
  local frame = s.anim and s.anim.frame or 0
  if s.anim then
    s.anim:destroy()
    s.anim = nil
  end

  vim.bo[s.buf].modifiable = true
  vim.api.nvim_buf_set_lines(s.buf, 0, -1, false, view.lines)
  vim.bo[s.buf].modifiable = false
  vim.bo[s.buf].modified = false
  vim.api.nvim_buf_clear_namespace(s.buf, ns, 0, -1)
  for _, m in ipairs(view.marks) do
    vim.api.nvim_buf_set_extmark(s.buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end

  s.items, s.mode = view.items, view.mode
  s.index = math.min(s.index or 1, #s.items)
  select()

  if view.art then
    s.anim = require("pacman.dashboard.animation").new(s.buf, view.art.name, view.art.row, view.art.col)
    s.anim.frame = frame % s.anim.sprite.count
    s.anim:draw()
  end
  s.live:attach(s.buf, view.slots)
  sync()
end

-- Un solo redibujo aunque lleguen varios eventos de tamaño seguidos.
local function queue_render()
  if state and not state.queued then
    state.queued = true
    vim.schedule(function()
      if state then
        state.queued = false
        render()
      end
    end)
  end
end

local function move(dir)
  if #state.items > 0 then
    state.index = require("pacman.dashboard.view").step(state.items, state.index, dir)
    select()
  end
end

local function cycle(step)
  if #state.items > 0 then
    state.index = (state.index - 1 + step) % #state.items + 1
    select()
  end
end

local function nearest()
  local pos = vim.api.nvim_win_get_cursor(0)
  local best
  for i, it in ipairs(state.items) do
    if it.line == pos[1] and it.col <= pos[2] and pos[2] < it.stop then
      best = i
    end
  end
  return best
end

local function run(it)
  if it then
    it.run()
  end
end

local function set_keys(buf)
  local function map(lhs, rhs) vim.keymap.set("n", lhs, rhs, { buffer = buf, silent = true, nowait = true }) end
  for _, action in ipairs(require("pacman.dashboard.view").actions) do
    map(action.key, action.run)
  end
  for i = 1, 9 do
    map(tostring(i), function()
      for _, it in ipairs(state.items) do
        if it.key == tostring(i) then
          return run(it)
        end
      end
    end)
  end
  for key, dir in pairs({
    j = "down",
    k = "up",
    ["<Down>"] = "down",
    ["<Up>"] = "up",
    ["<Left>"] = "left",
    ["<Right>"] = "right",
  }) do
    map(key, function() move(dir) end)
  end
  map("<Tab>", function() cycle(1) end)
  map("<S-Tab>", function() cycle(-1) end)
  map("<CR>", function() run(state.items[state.index]) end)
  map("<LeftRelease>", function()
    local i = nearest()
    if i then
      state.index = i
      run(state.items[i])
    end
  end)
  -- Pausar o reanudar a mano
  map("m", function()
    if state.reduced then
      state.reduced, state.stopped = false, false
    else
      state.stopped = not state.stopped
    end
    sync()
  end)
  for _, key in ipairs({ "i", "a", "o", "h", "v", "V", "x", "d", "s" }) do
    map(key, "<Nop>")
  end
end

local function close()
  local s = state
  if not s then
    return
  end
  state = nil
  if s.anim then
    s.anim:pause()
  end
  s.live:destroy()
  vim.api.nvim_del_augroup_by_id(s.group)
  vim.o.laststatus, vim.o.showtabline = s.saved.laststatus, s.saved.showtabline
  require("pacman.dashboard.sprite").unload()
  vim.schedule(
    function() vim.api.nvim_exec_autocmds("User", { pattern = "PacmanDashboardClosed", modeline = false }) end
  )
end

function M.open()
  if state then
    local win = vim.fn.bufwinid(state.buf)
    if win ~= -1 then
      vim.api.nvim_set_current_win(win)
    end
    return
  end

  require("pacman.dashboard.data").reset()
  require("pacman.dashboard.view").set_highlights()
  require("pacman.dashboard.sprite").set_highlights()

  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  local group = vim.api.nvim_create_augroup("pacman_dashboard", { clear = true })
  state = {
    buf = buf,
    win = win,
    group = group,
    focused = true,
    live = require("pacman.dashboard.live").new(),
    saved = { laststatus = vim.o.laststatus, showtabline = vim.o.showtabline },
  }

  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_win_set_buf(win, buf)
  vim.bo[buf].filetype = FT
  vim.bo[buf].swapfile = false
  vim.bo[buf].undolevels = -1
  vim.o.laststatus, vim.o.showtabline = 0, 0

  -- Opciones locales a este buffer: no se heredan al abrir un archivo.
  local wo = vim.wo[win][0]
  wo.number, wo.relativenumber = false, false
  wo.cursorline, wo.cursorcolumn = false, false
  wo.list, wo.wrap, wo.spell = false, false, false
  wo.signcolumn, wo.foldcolumn, wo.statuscolumn = "no", "0", ""
  wo.scrolloff, wo.sidescrolloff = 0, 0
  wo.winhighlight = "Normal:Normal"

  set_keys(buf)

  local function on(event, opts)
    opts.group = group
    vim.api.nvim_create_autocmd(event, opts)
  end
  on({ "FocusLost", "VimSuspend" }, {
    callback = function()
      state.focused = false
      sync()
    end,
  })
  on({ "FocusGained", "VimResume" }, {
    callback = function()
      state.focused = true
      state.live:refresh()
      sync()
    end,
  })
  on({ "WinLeave", "BufLeave" }, { callback = function() vim.schedule(sync) end })
  on({ "WinEnter", "BufEnter" }, {
    callback = function()
      state.live:refresh()
      vim.schedule(sync)
    end,
  })
  -- Al cerrar btop o lazygit no siempre llega WinEnter.
  on({ "WinClosed", "TermClose" }, {
    callback = function()
      vim.defer_fn(function()
        if state then
          state.live:refresh()
          sync()
        end
      end, 60)
    end,
  })
  on({ "VimResized", "WinResized" }, { callback = queue_render })
  on("ColorScheme", {
    callback = function()
      require("pacman.dashboard.view").set_highlights()
      require("pacman.dashboard.sprite").set_highlights()
    end,
  })
  on("User", { pattern = "LazyVimStarted", callback = queue_render })
  on({ "BufWipeout", "VimLeavePre" }, {
    callback = function(ev)
      if ev.event == "VimLeavePre" or ev.buf == buf then
        close()
      end
    end,
  })

  render()
  require("pacman.dashboard.motion").reduced(function(reduced)
    if state and state.buf == buf then
      state.reduced = reduced
      sync()
    end
  end)
end

-- Estado para pruebas y diagnóstico: :lua =require("pacman.dashboard").status()
function M.status()
  if not state then
    return { open = false }
  end
  return {
    open = true,
    mode = state.mode,
    playing = state.anim ~= nil and state.anim:running(),
    live = state.live:running(),
    frame = state.anim and state.anim.frame,
    draws = state.anim and state.anim.draws,
    focused = state.focused,
    reduced = state.reduced,
  }
end

function M.setup()
  -- "nvim ." en la carpeta actual equivale a abrir Neovim sin argumentos.
  if vim.fn.argc(-1) == 1 and vim.fs.normalize(vim.fn.argv(0)) == "." then
    vim.cmd("%argdelete")
    vim.api.nvim_buf_set_name(0, "") -- el buffer inicial ya lleva el nombre de la carpeta
  end

  local stdin = false
  vim.api.nvim_create_autocmd("StdinReadPre", { once = true, callback = function() stdin = true end })
  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    nested = true,
    callback = function()
      local empty = vim.api.nvim_buf_line_count(0) == 1
        and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == ""
      if stdin or vim.fn.argc(-1) > 0 or #vim.api.nvim_list_uis() == 0 then
        return
      end
      if vim.api.nvim_buf_get_name(0) ~= "" or vim.bo.modified or vim.bo.filetype ~= "" or not empty then
        return
      end
      M.open()
    end,
  })
end

return M
