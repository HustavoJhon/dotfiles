# Módulos de PACMAN

Definidos en `internal/installer/modules.go`. `make list` muestra los
disponibles en el sistema actual.

| ID | Paquetes | Origen → destino | Plataforma | Por defecto |
|---|---|---|---|---|
| omarchy | — | `platforms/omarchy/*` → `~/.config/{hypr,omarchy,kitty,ghostty,fastfetch}` | solo Omarchy | ✓ |
| zsh | zsh fzf zoxide fd bat eza | `config/shell/*` → `~/.zshrc`, `~/.dotfiles/zsh/` | todas | ✓ |
| zellij | zellij | `config/terminal/zellij` → `~/.config/zellij` | todas | ✓ |
| tmux | tmux | `config/terminal/tmux/.tmux.conf` → `~/.config/tmux/tmux.conf` | todas | ✓ |
| starship | starship | `config/prompt/starship.toml` → `~/.config/starship.toml` | todas | |
| kitty | kitty | `config/terminal/kitty` → `~/.config/kitty` | no Omarchy | ✓ |
| ghostty | ghostty | `config/terminal/ghostty/config` → `~/.config/ghostty/config` | no Omarchy | |
| wezterm | wezterm | `config/terminal/wezterm/.wezterm.lua` → `~/.wezterm.lua` | todas | |
| fastfetch | fastfetch | `config/terminal/fastfetch` → `~/.config/fastfetch` | no Omarchy | ✓ |
| hyprland | hyprland hyprlock hypridle hyprpaper waybar wofi dunst | `config/window-manager/hypr` → `~/.config/hypr` | no Omarchy | |
| nvim | neovim git curl tar unzip gcc ripgrep fd lazygit (y nodejs npm según lenguaje) | `config/editor/nvim` → `~/.config/nvim-pacman` | todas | |

El módulo `nvim` tiene guía propia: [NEOVIM.md](NEOVIM.md).

## Paquetes

- Se instalan uno a uno; si uno no existe en la distro es un **aviso**, no un error.
- Un paquete cuenta como instalado si el gestor lo conoce **o** su binario ya
  está en el `PATH` (Homebrew, mise, …).
- En Arch/Omarchy se intenta el repo oficial y luego el AUR (yay/paru).
- `sudo` se pide una sola vez, con la terminal real, y solo si falta algo.

## Backups

- Cada archivo existente se mueve a `~/.dotfiles-backup/links/<AAAAMMDD-HHMMSS>/` (misma ruta relativa) antes de enlazar.
- `--restore latest` los devuelve a su sitio y `--uninstall <id>` quita los enlaces de un módulo.
- Backup completo opcional en `~/.dotfiles-backup/<AAAAMMDD_HHMMSS>/`
  (lista en `internal/backup/backup.go`).

## Añadir un módulo

1. Pon la config en su carpeta (`config/<categoría>/` o `platforms/<plataforma>/`).
2. Añade un `Component` en `modules.go` con sus `Links`.
3. `make test`: comprueba que las rutas existen y que ningún destino se repite.
