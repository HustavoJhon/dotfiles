#!/usr/bin/env bash
# E2E del módulo Neovim: instala de verdad (paquetes, plugins y herramientas)
# en un sistema limpio. Usa red y sudo: ejecútalo solo en un contenedor.
#   docker build -t pacman-nvim -f tests/e2e/Dockerfile.nvim --build-arg IMAGE=fedora:latest .
#   docker run --rm pacman-nvim
set -uo pipefail

[ -f /.dockerenv ] || [ -f /run/.containerenv ] || [ -n "${PACMAN_E2E:-}" ] || {
    echo "Solo dentro de un contenedor (o con PACMAN_E2E=1)" >&2
    exit 2
}

DOTFILES="${PACMAN_DOTFILES:-$HOME/dotfiles}"
BIN="$DOTFILES/bin/installer"
DATA="$HOME/.local/share/nvim-pacman"
export PACMAN_DOTFILES="$DOTFILES" TERM=xterm-256color

PASSED=0 FAILED=0
pass() { printf '\033[32m[PASS]\033[0m %s\n' "$1"; PASSED=$((PASSED + 1)); }
fail() { printf '\033[31m[FAIL]\033[0m %s\n' "$1"; FAILED=$((FAILED + 1)); }
check() { local desc="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi; }
n() { bash -ic "n $*" 2>/dev/null; }

# Una configuración ajena y una versión anterior de la nuestra.
mkdir -p "$HOME/.config/nvim" "$HOME/.config/nvim-pacman" "$DATA" "$HOME/.local/state/nvim"
echo 'vim.g.ajena = 1' > "$HOME/.config/nvim/init.lua"
echo 'vim.g.anterior = 1' > "$HOME/.config/nvim-pacman/init.lua"
echo dato > "$DATA/dato"
echo estado > "$HOME/.local/state/nvim/estado"
touch "$HOME/.bashrc"
before=$(find "$HOME" -path "$DOTFILES" -prune -o -path "$HOME/.cache" -prune -o -type f -print0 | sort -z | xargs -0 sha256sum)

"$BIN" --install nvim --nvim-langs lua --dry-run
after=$(find "$HOME" -path "$DOTFILES" -prune -o -path "$HOME/.cache" -prune -o -type f -print0 | sort -z | xargs -0 sha256sum)
check "--dry-run no cambia nada"            test "$before" = "$after"
check "lenguaje desconocido falla"          bash -c "! '$BIN' --install nvim --nvim-langs cobol"

"$BIN" --install nvim --nvim-langs lua --no-backup | tee /tmp/install.log
# lazygit es opcional y no está en todas las distribuciones.
check "instala sin avisos"                  bash -c "! grep -E '⚠|✗' /tmp/install.log | grep -v lazygit"
check "configuración enlazada al repo"      test "$(readlink "$HOME/.config/nvim-pacman")" = "$DOTFILES/config/editor/nvim"
check ".config/nvim intacta"                grep -q ajena "$HOME/.config/nvim/init.lua"
check "datos anteriores intactos"           grep -q dato "$DATA/dato"
check "estado anterior intacto"             grep -q estado "$HOME/.local/state/nvim/estado"
check "configuración anterior respaldada"   bash -c "grep -q anterior '$HOME'/.dotfiles-backup/links/*/.config/nvim-pacman/init.lua"
check "instala el lenguaje elegido"         test -d "$DATA/mason/packages/lua-language-server"
check "no instala los demás"                test ! -e "$DATA/mason/packages/intelephense" -a ! -e "$DATA/npm"
check "lazy-lock.json sin cambios"          bash -c "sha256sum < '$DOTFILES/config/editor/nvim/lazy-lock.json' | grep -qf <(sha256sum < '$DOTFILES/.lock-original')"
check "n abre PACMAN Neovim"                bash -c "bash -ic 'n --headless +\"lua io.write(vim.fn.stdpath([[config]]))\" +qa' 2>/dev/null | grep -q nvim-pacman"

# Teclea "n" en una Bash interactiva, como en el uso diario, y mira la pantalla.
cat > /tmp/dashboard.lua <<'LUA'
local screen = ""
local job = vim.fn.jobstart({ "bash", "-i" }, {
  pty = true, width = 120, height = 50,
  env = { TERM = "xterm-256color", COLORTERM = "truecolor" },
  on_stdout = function(_, data) screen = screen .. table.concat(data, "\n") end,
})
vim.fn.chansend(job, "n\r")
local ok = vim.wait(15000, function()
  return screen:find("▀", 1, true) ~= nil and screen:find("Buscar archivo", 1, true) ~= nil
end, 50)
vim.fn.jobstop(job)
os.exit(ok and 0 or 1)
LUA
check "teclear n muestra el dashboard"      n -l /tmp/dashboard.lua

# lua-language-server solo analiza archivos dentro de un proyecto.
git init -q "$HOME/proyecto"
printf 'local x = 1\nreturn y\n' > "$HOME/proyecto/prueba.lua"
cat > /tmp/lsp.lua <<'LUA'
vim.wait(30000, function() return #vim.diagnostic.get(0) > 0 end, 100)
io.write("diagnosticos=" .. #vim.diagnostic.get(0) .. " mensajes=[" .. vim.fn.execute("messages") .. "]")
vim.cmd("qa!")
LUA
out=$(n --headless "$HOME/proyecto/prueba.lua" "+'luafile /tmp/lsp.lua'")
echo "  $out"
check "el LSP elegido da diagnósticos"      bash -c "[[ '$out' =~ diagnosticos=[1-9] ]]"
check "abre sin mensajes de error"          bash -c "[[ '$out' == *'mensajes=[]'* ]]"
check "pruebas de la configuración"         n -l "$DOTFILES/config/editor/nvim/tests/run.lua"

"$BIN" --install nvim --nvim-langs docker --no-backup > /tmp/update.log
check "actualizar añade otro lenguaje"      test -d "$DATA/mason/packages/hadolint" -a -d "$DATA/mason/packages/lua-language-server"
check "actualizar no crea más respaldos"    test "$(find "$HOME/.dotfiles-backup/links" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1
check "la función n no se duplica"          test "$(grep -c '>>> pacman nvim' "$HOME/.bashrc")" -eq 1

check "desinstala"                          "$BIN" --uninstall nvim
check "desinstalar conserva los datos"      test -d "$DATA/lazy/lazy.nvim"
check "restaura el respaldo"                "$BIN" --restore latest
check "configuración anterior de vuelta"    grep -q anterior "$HOME/.config/nvim-pacman/init.lua"

echo
echo "Resultados: $PASSED ok, $FAILED fallos"
exit $((FAILED > 0))
