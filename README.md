# Neovim PACMAN

Configuración propia para Neovim 0.12+ con lazy.nvim, Gruvbox y acentos morados y rosados.

```bash
NVIM_APPNAME=nvim-pacman nvim
```

## Instalación en otro equipo

Requiere git, curl, un compilador de C, `tree-sitter` CLI, ripgrep, fd, Node y una Nerd Font.

```bash
NVIM_APPNAME=nvim-pacman nvim --headless "+Lazy! restore" +qa
NVIM_APPNAME=nvim-pacman nvim --headless "+PacmanInstall" +qa
```

`:PacmanInstall` instala lo que falte (LSP, formateadores y parsers) en
`~/.local/share/nvim-pacman`. El arranque nunca descarga herramientas.

## Actualización

| Qué | Cómo |
|---|---|
| Plugins | `:Lazy update` (y confirmar `lazy-lock.json`) |
| Volver atrás | `git checkout lazy-lock.json` y `:Lazy restore` |
| LSP y formateadores | `:Mason`, tecla `U` |
| Parsers | `:TSUpdate` |

## Estructura

| Ruta | Contenido |
|---|---|
| `lua/pacman/core/` | Opciones, atajos, autocomandos, herramientas y activación de LSP |
| `lua/pacman/theme/` | Paleta única y grupos de color |
| `lua/pacman/dashboard/` | Vista, datos, animación y fotogramas |
| `lua/pacman/plugins/` | Un archivo por área |
| `lsp/` | Un archivo por servidor |
| `scripts/render_pinguino.lua` | Renderizador 3D que genera los fotogramas |

## Dashboard

`j`/`k` y `Enter` para navegar, letras y números para ir directo, `m` pausa la animación.
Se vuelve a él con `<leader>h`.

La animación se detiene sin foco, con otra ventana encima o al salir. Movimiento reducido:
`PACMAN_REDUCED_MOTION=1`, `vim.g.pacman_reduced_motion = true` o las animaciones del
escritorio desactivadas.

Para cambiar el pingüino, edita la escena y ejecuta:

```bash
nvim -l scripts/render_pinguino.lua
```

## Atajos

`<leader>` es espacio; al pulsarlo se muestran todos.
