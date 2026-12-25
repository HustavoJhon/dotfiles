# PACMAN Dotfiles — Guía del repositorio

> Estructura y convenciones para trabajar en este repo.

## Estructura del Proyecto

```
config/              # Configs generales, una carpeta por categoría
├── editor/nvim      # PACMAN Neovim (lazy.nvim, LSP nativo, dashboard)
├── shell/           # ZSH modular con Powerlevel10k
├── terminal/        # Kitty, Ghostty, WezTerm, Fastfetch, Tmux, Zellij
├── window-manager/  # Hyprland clásico (.conf)
└── prompt/          # Starship
platforms/
├── omarchy/         # Overrides de Omarchy: Hyprland Lua, shell.json, temas, branding
└── windows/         # PowerShell, Windows Terminal, VS Code (sin instalador)
cmd/ internal/       # Go TUI installer (Bubble Tea + Lip Gloss)
tests/e2e/           # Tests end-to-end en Docker (make e2e, make e2e-nvim)
scripts/             # Shell + Python automation
assets/              # Banners, fuentes, logo, capturas, shaders, wallpapers
docs/                # Documentación
skills/              # Guías de trabajo del repo
```

En la raíz, `editor`, `omarchy`, `prompt`, `shell`, `term` y `wm` son enlaces de
compatibilidad (ver [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#compatibility-links)).
No pongas nada nuevo ahí ni los uses en código.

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
- Las configs van en su categoría de `config/` o `platforms/`
- Los scripts van en `scripts/`
- Assets multimedia en `assets/`

## Skills Disponibles

| Skill | Descripción |
|-------|-------------|
| `tui-patterns` | Patrones Bubble Tea para el instalador |

Ver `skills/` para más detalles.
