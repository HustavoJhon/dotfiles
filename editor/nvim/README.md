# Neovim PACMAN

Configuración propia para Neovim 0.12+ con lazy.nvim, Gruvbox y acentos morados y rosados.

Es el módulo `nvim` de los dotfiles PACMAN. Se instala como `~/.config/nvim-pacman`, aparte de
`~/.config/nvim`, así que convive con el Neovim de Omarchy o con cualquier otro.

```bash
n               # PACMAN Neovim
nvim            # tu Neovim de siempre
```

La guía de instalación, actualización y restauración está en
[docs/NEOVIM.md](../../docs/NEOVIM.md).

## Lenguajes

`:PacmanInstall` abre una lista para elegir. También acepta nombres:

```vim
:PacmanInstall php rust
:PacmanInstall all
```

Cada lenguaje trae su servidor LSP, formateador, linter y parsers, definidos en
`languages.json`. Todo se guarda en `~/.local/share/nvim-pacman`; el arranque nunca descarga
herramientas. `:checkhealth pacman` muestra qué hay instalado y qué falta.

## Actualización

| Qué | Cómo |
|---|---|
| Plugins | `:Lazy update` (y confirmar `lazy-lock.json`) |
| Volver atrás | `git checkout lazy-lock.json` y `:Lazy restore` |
| LSP y formateadores de Mason | `:Mason`, tecla `U` |
| Python, CSS/HTML/JSON, Prettier y htmlhint | `:PacmanInstall!` (solo los lenguajes instalados) |
| Parsers | `:TSUpdate` |

## Estructura

| Ruta | Contenido |
|---|---|
| `lua/pacman/core/` | Opciones, atajos, autocomandos, herramientas y activación de LSP |
| `lua/pacman/theme/` | Paleta única y grupos de color |
| `lua/pacman/dashboard/` | Vista, datos, animación y fotogramas |
| `lua/pacman/plugins/` | Un archivo por área |
| `lsp/` | Un archivo por servidor |
| `languages.json` | Herramientas de cada lenguaje; lo leen Neovim y el instalador |
| `shell/n.sh` | Función `n` para Bash y Zsh |
| `tests/run.lua` | Pruebas sin red: `nvim -l tests/run.lua` |
| `scripts/render_banner.lua` | Renderizador 3D que genera los fotogramas |

## Dashboard

`j`/`k` y `Enter` para navegar, letras y números para ir directo, `m` pausa o repite la animación.
Se vuelve a él con `<leader>h`.

El banner se anima una vez al abrir y se queda fijo. La animación se detiene sin foco, con otra ventana encima o al salir. Movimiento reducido:
`PACMAN_REDUCED_MOTION=1`, `vim.g.pacman_reduced_motion = true` o las animaciones del
escritorio desactivadas. También queda fija por SSH y en terminales que no declaran color de
24 bits; `m` la reproduce y `PACMAN_REDUCED_MOTION=0` la fuerza siempre.

Para cambiar el banner, edita la escena y ejecuta:

```bash
nvim -l scripts/render_banner.lua
```

## Notas

- **Intelephense:** la versión gratuita no incluye renombrar ni acciones de código.
- **Rust:** un error de tipos puede salir dos veces: rust-analyzer lo marca al escribir y
  Clippy lo confirma al guardar.
- **Pint y PHPStan** se usan solos si hay PHP y están en `vendor/bin`. PHP es opcional.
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
