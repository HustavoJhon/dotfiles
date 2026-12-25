# shellcheck shell=bash
# PACMAN Neovim para Bash y Zsh.
#   n [archivos]   abre PACMAN Neovim
#   nvim           sigue abriendo tu Neovim de siempre (en Omarchy, el suyo)
unalias n 2>/dev/null || true
function n {
    # Neovim que instala PACMAN cuando el de la distribución es antiguo.
    local bin="${XDG_DATA_HOME:-$HOME/.local/share}/pacman-nvim/current/bin/nvim"
    [ -x "$bin" ] || bin=nvim
    NVIM_APPNAME=nvim-pacman command "$bin" "$@"
}
