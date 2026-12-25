-- Caché de bytecode de Neovim, con escritura atómica.
--
-- vim.loader trunca cada archivo y lo rellena en dos pasos. Si se abren varios
-- Neovim a la vez con la caché fría (p. ej. al restaurar tmux), uno puede leer
-- lo que otro tiene a medias y cargar módulos vacíos. Aquí se escribe en un
-- temporal y se renombra. Si el interior de vim.loader cambia, se desactiva:
-- arranca unos milisegundos más lento, pero nunca a medias.
pcall(vim.fn.mkdir, vim.loader.path or (vim.fn.stdpath("cache") .. "/luac"), "p")
vim.loader.enable()

local load, patched = _G.loadfile, false
for i = 1, 60 do
  local name, write = debug.getupvalue(load, i)
  if not name then
    break
  end
  if name == "write_cachefile" and type(write) == "function" then
    debug.setupvalue(load, i, function(cname, hash, chunk)
      local tmp = ("%s.%d.tmp"):format(cname, vim.uv.os_getpid())
      write(tmp, hash, chunk)
      vim.uv.fs_rename(tmp, cname)
    end)
    patched = true
    break
  end
end

if not patched then
  vim.loader.enable(false)
end

return { safe = patched }
