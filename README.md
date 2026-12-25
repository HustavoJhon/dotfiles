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
`~/.local/share/nvim-pacman` (unos 730 MB). El arranque nunca descarga herramientas.

## Actualización

| Qué | Cómo |
|---|---|
| Plugins | `:Lazy update` (y confirmar `lazy-lock.json`) |
| Volver atrás | `git checkout lazy-lock.json` y `:Lazy restore` |
| LSP y formateadores de Mason | `:Mason`, tecla `U` |
| Python, CSS/HTML/JSON, Prettier y htmlhint | `:PacmanInstall!` |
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

## Notas

- **Intelephense:** la versión gratuita no incluye renombrar ni acciones de código.
- **Rust:** un error de tipos puede salir dos veces: rust-analyzer lo marca al escribir y
  Clippy lo confirma al guardar.
- **Pint y PHPStan** se usan solos si hay PHP y están en `vendor/bin`.
- **Formato al guardar:** desactivado; `<leader>uf` lo activa en la sesión.
- **Qué formateador se usa:** oxfmt, Biome o Prettier, según la configuración del
  proyecto. Un proyecto JS/TS que no configura ninguno se formatea con
  TypeScript, que solo ajusta sangría y espacios.
- **Lint JS/TS:** ESLint u oxlint, si el proyecto lo configura y lo tiene
  instalado. oxlint lee el archivo guardado, así que se actualiza al guardar.
- **Laravel con Pint:** hace falta PHP para formatear. Sin él no se formatea,
  porque el estilo de Intelephense contradice el de Pint.
- **TypeScript recién abierto:** las definiciones y el formato esperan unos
  segundos a que cargue el proyecto.

## Atajos

`<leader>` es espacio; al pulsarlo se muestran todos.
