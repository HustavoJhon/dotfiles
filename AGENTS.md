# PACMAN Dotfiles — Guía del repositorio

> Estructura y convenciones para trabajar en este repo.

## Estructura del Proyecto

```
omarchy/      # Overrides de Omarchy: Hyprland Lua, shell.json, temas, branding
shell/        # Shell configs (ZSH con Powerlevel10k)
term/         # Terminal emuladores (Kitty, WezTerm, Ghostty)
wm/           # Window manager + multiplexers (Hyprland, Tmux, Zellij)
editor/       # PACMAN Neovim (lazy.nvim, LSP nativo, dashboard)
prompt/       # Starship prompt
cmd/ internal/ # Go TUI installer (Bubble Tea + Lip Gloss)
e2e/          # Tests end-to-end (make e2e, Docker)
scripts/      # Shell + Python automation
assets/       # Logos, banners, wallpapers, fonts
docs/         # Documentación
shaders/      # GLSL effects
windows/      # Configs para Windows
```

## Stack

- **Go** — TUI installer con Bubble Tea + Lip Gloss
- **ZSH** — Modular shell con plugins (autocomplete, syntax highlighting, autosuggestions)
- **Neovim** — Config propia en Lua con lazy.nvim (0.12+)
- **Kitty/WezTerm/Ghostty** — Terminal emuladores
- **Hyprland** — Wayland compositor
- **Starship** — Cross-shell prompt
- **Tmux/Zellij** — Terminal multiplexers

## Convenciones

- Usar `make build` para compilar el instalador
- Usar `make run` para probar localmente
- Usar `make test` para tests Go y `make e2e` para tests en Docker
- Los módulos se definen en `internal/installer/modules.go` (cada uno con sus `Links`)
- En Omarchy: nunca enlazar `~/.config/hypr` entero; solo los `.lua` de usuario.
  Nunca tocar `/usr/share/omarchy/`. `monitors.lua` no se versiona.
- Neovim: se enlaza en `~/.config/nvim-pacman`, nunca en `~/.config/nvim`.
  Los lenguajes se definen solo en `config/editor/nvim/languages.json` (lo leen Neovim y
  el instalador). Formatear con `stylua config/editor/nvim` y probar con `make nvim-test`
- Nada de rutas absolutas de un usuario en las configs
- Un módulo nunca borra datos: lo que sustituye va a `~/.dotfiles-backup/`
- Commits cortos, uno por paso, sin líneas de coautoría
- Las configs van en sus carpetas categorizadas (`shell/`, `term/`, etc.)
- Los scripts van en `scripts/`
- Assets multimedia en `assets/`

## Skills Disponibles

| Skill | Descripción |
|-------|-------------|
| `tui-patterns` | Patrones Bubble Tea para el instalador |

Ver `skills/` para más detalles.
