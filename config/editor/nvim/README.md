# Neovim PACMAN

Configuración propia para Neovim 0.12+ con lazy.nvim, Gruvbox y acentos morados y rosados.

Es el módulo `nvim` de los dotfiles PACMAN. Se instala como `~/.config/nvim-pacman`, aparte de
`~/.config/nvim`, así que convive con el Neovim de Omarchy o con cualquier otro.

```bash
n               # PACMAN Neovim
nvim            # tu Neovim de siempre
```

La guía de instalación, actualización y restauración está en
[docs/NEOVIM.md](../../../docs/NEOVIM.md).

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
| `lua/pacman/tabline.lua` | Barra superior |
| `lua/pacman/dashboard/` | Vista, paneles, datos del sistema y del proyecto, animación y fotogramas |
| `lua/pacman/plugins/` | Un archivo por área |
| `lsp/` | Un archivo por servidor |
| `languages.json` | Herramientas de cada lenguaje; lo leen Neovim y el instalador |
| `shell/n.sh` | Función `n` para Bash y Zsh |
| `tests/run.lua` | Pruebas sin red: `nvim -l tests/run.lua` |
| `scripts/render_pinguino.lua` | Renderizador 3D que genera los fotogramas |

## Barras

Arriba, de izquierda a derecha:

- el proyecto;
- los archivos abiertos, con `●` si falta guardar y el número de errores. Se cambia con
  `Shift+h`/`Shift+l` o con un clic, y el botón central cierra. Si no caben, `‹2` y `3›`
  cuentan los ocultos;
- la función o clase donde está el cursor (necesita el parser del lenguaje);
- las pestañas, si hay más de una.

Abajo: modo, rama y cambios de git, ruta, diagnósticos, búsqueda, selección, formato al
guardar si está activo, servidor LSP, tipo de archivo, sangría y posición. La codificación y
los saltos de línea solo salen si no son UTF-8 y Unix.

## Dashboard

Las flechas (o `j`/`k`) y `Enter` para navegar, letras y números para ir directo, `m` pausa la
animación. Se vuelve a él con `<leader>h`.

| Panel | Muestra | Tecla |
|---|---|---|
| Sistema | CPU con su historial, temperatura, memoria, disco y carga | `b` abre btop, htop o top |
| Procesos | Los que más CPU usan (100 % es un núcleo). Solo en Linux | |
| Proyecto | Lenguajes por número de archivos y herramientas | |
| Git | Rama, commits por subir o bajar, cambios y últimos commits | `G` abre lazygit |
| Tareas | Comentarios `TODO`, `FIXME` y `HACK` seguidos de `:` o `(` | `t` los busca |

El proyecto es el de la carpeta actual o, si no es un repositorio, el más reciente. «Por
bajar» depende del último `git fetch`: el dashboard no usa la red. Los paneles que no caben se
ocultan, empezando por los menos importantes.

Sistema y procesos se leen cada 2 segundos, y git cada 20 o al volver a la ventana. Sin foco no
se lee nada.

La animación se detiene sin foco, con otra ventana encima o al salir. Movimiento reducido:
`PACMAN_REDUCED_MOTION=1`, `vim.g.pacman_reduced_motion = true` o las animaciones del
escritorio desactivadas. También queda fija por SSH y en terminales que no declaran color de
24 bits; `m` la activa y `PACMAN_REDUCED_MOTION=0` la fuerza siempre.

Para cambiar el pingüino, edita la escena y ejecuta:

```bash
nvim -l scripts/render_pinguino.lua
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
