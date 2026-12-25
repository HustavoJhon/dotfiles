# PACMAN Neovim

Módulo `nvim` de los dotfiles. La configuración vive en [`editor/nvim`](../editor/nvim) y se
enlaza en `~/.config/nvim-pacman`. No toca `~/.config/nvim`: el Neovim de Omarchy, o el que ya
tuvieras, sigue funcionando.

| Comando | Abre |
|---|---|
| `n` | PACMAN Neovim |
| `nvim` | tu Neovim de siempre (en Omarchy, el suyo) |

`n` es una función de shell que usa `NVIM_APPNAME=nvim-pacman`. En Omarchy sustituye a la `n`
que trae de serie.

## Instalar

```bash
curl -fsSL https://raw.githubusercontent.com/hustavojhon/dotfiles/main/install.sh | bash
```

Marca **Neovim** y, en la pantalla siguiente, los lenguajes que uses. Sin TUI:

```bash
make build
bin/installer --install nvim --nvim-langs php,typescript --dry-run   # ver qué haría
bin/installer --install nvim --nvim-langs php,typescript
```

Abre una terminal nueva y escribe `n`.

| Opción | Efecto |
|---|---|
| `--nvim-langs ids` | Lenguajes, `all` o `none` (por defecto, ninguno) |
| `--list-langs` | Lista los lenguajes y su tamaño |
| `--no-alias` | No añade la función `n` a `~/.bashrc` |
| `--no-packages` | Solo enlaza: sin paquetes, plugins ni herramientas |
| `--no-backup` | Omite la copia completa; lo sustituido se respalda igual |

## Qué hace el instalador

1. Instala con el gestor del sistema los paquetes que falten.
2. Comprueba Neovim. Si la distribución trae uno anterior a 0.12, descarga la versión oficial en
   `~/.local/share/pacman-nvim`, verifica su SHA-256 y la usa solo `n`.
3. Mueve cualquier `~/.config/nvim-pacman` anterior a `~/.dotfiles-backup/links/<fecha>/` y crea
   el enlace.
4. Añade a `~/.bashrc` un bloque marcado que carga la función `n`, con copia previa. En Zsh la
   carga el módulo `zsh`; si tu `~/.zshrc` es propio, muestra la línea que debes añadir.
5. Instala los plugins con las versiones de `lazy-lock.json`.
6. Instala las herramientas de los lenguajes elegidos.

Nunca borra datos, estado ni caché de Neovim.

## Lenguajes

| ID | Incluye | Tamaño |
|---|---|---|
| `web` | HTML, CSS y JSON: servidores de VS Code, htmlhint, Prettier | ~75 MB |
| `typescript` | JavaScript, TypeScript y React: vtsls, Prettier | ~45 MB |
| `astro` | astro-ls, Prettier con su plugin | ~100 MB |
| `php` | PHP y Laravel: Intelephense | ~145 MB |
| `python` | basedpyright, Ruff | ~70 MB |
| `rust` | rust-analyzer | ~45 MB |
| `bash` | bash-language-server, ShellCheck, shfmt | ~40 MB |
| `lua` | lua-language-server, StyLua | ~35 MB |
| `docker` | hadolint | ~50 MB |
| `sql` | solo colores | ~5 MB |

Para añadir uno después: `:PacmanInstall php` dentro de Neovim, o repite el instalador. La lista
está en `editor/nvim/languages.json`, que leen tanto Neovim como el instalador.

**Rust** usa tu propio `rustfmt` y Clippy (rustup). **TypeScript** usa ESLint, oxlint, oxfmt o
Biome si el proyecto los trae.

### PHP

PHP no es obligatorio. Con `php` instalado y las herramientas en `vendor/bin`, Pint formatea y
PHPStan analiza. Sin PHP hay autocompletado, navegación y diagnósticos, y los proyectos con Pint
no se formatean para no romper su estilo. Nunca se añade nada a tus proyectos.
`:checkhealth pacman` muestra qué hay disponible en el proyecto actual.

## Dependencias por distribución

| | Arch / Omarchy | Debian / Ubuntu | Fedora |
|---|---|---|---|
| Neovim ≥ 0.12 | `neovim` | binario oficial si `apt` trae uno anterior | `neovim`, o binario oficial |
| **Obligatorias** | `git curl tar unzip gcc` | `git curl tar unzip gcc` | `git curl tar unzip gcc` |
| Buscar (recomendadas) | `ripgrep fd` | `ripgrep fd-find` | `ripgrep fd-find` |
| Git en pantalla (opcional) | `lazygit` | `lazygit` (Debian 13+, Ubuntu 25.10+) | `lazygit` |
| Node, según lenguaje | `nodejs npm` | `nodejs npm` | `nodejs nodejs-npm` |

- En Arch, si un paquete no está en los repositorios se busca en el AUR con yay o paru.
- Un paquete que falte es un aviso, no un error: el resto se instala.
- `tree-sitter` se descarga solo si el del sistema falta o es antiguo.
- Hace falta una [Nerd Font](https://www.nerdfonts.com) en la terminal para ver los iconos.

## Actualizar

```bash
make update                                      # git pull y recompilar
bin/installer --install nvim --nvim-langs php    # plugins fijados y herramientas que falten
```

| Qué | Cómo |
|---|---|
| Plugins a su última versión | `:Lazy update` y confirmar `editor/nvim/lazy-lock.json` |
| Volver atrás | `git checkout editor/nvim/lazy-lock.json` y `:Lazy restore` |
| Servidores de Mason | `:Mason`, tecla `U` |
| Servidores de npm | `:PacmanInstall!` |

### Si usabas la configuración antigua

El módulo anterior enlazaba `~/.config/nvim` al repo. Al instalar, ese enlace se mueve al
respaldo y `~/.config/nvim` queda libre. Sus plugins siguen en `~/.local/share/nvim`.

## Restaurar o desinstalar

```bash
bin/installer --restore list                  # respaldos disponibles
bin/installer --restore latest --dry-run      # ver qué cambiaría
bin/installer --restore latest                # devolver lo que había
bin/installer --uninstall nvim                # quitar el enlace y la función n
```

`--restore` solo sustituye enlaces de PACMAN: si después pusiste otra cosa en su lugar, no la
toca. Los respaldos no se borran nunca. El respaldo de `~/.bashrc` está en
`~/.dotfiles-backup/bashrc-<fecha>`.

Tras desinstalar, plugins y herramientas quedan en `~/.local/share/nvim-pacman` y
`~/.local/share/pacman-nvim`; puedes borrarlos a mano.

## Terminales

![Banner de PACMAN Neovim](../assets/neovim-banner.gif)

El banner se dibuja con medios bloques y color, sin protocolos de imagen: funciona igual en
foot, Kitty, Ghostty, WezTerm o dentro de tmux. Hay cuatro tamaños y se elige según la
ventana; donde no cabe ninguno queda un rótulo de texto con los accesos. La animación dura
2,6 segundos, corre una vez y no gasta CPU después. Se muestra directamente la imagen final:

- con las animaciones del escritorio desactivadas o `PACMAN_REDUCED_MOTION=1`;
- por SSH;
- en la consola de Linux y en terminales que no declaran color de 24 bits (`COLORTERM`);
- si la terminal va tan lenta que se pierden fotogramas.

`m` repite o pausa la animación y `PACMAN_REDUCED_MOTION=0` la activa siempre. Por SSH, lo
copiado llega a tu equipo con OSC 52.

## WSL y Windows

En **WSL** se instala igual que en Linux.

En **Windows nativo** no hay instalador. La configuración está preparada, pero no se ha probado:

```powershell
New-Item -ItemType Junction -Path "$env:LOCALAPPDATA\nvim-pacman" -Target "C:\ruta\dotfiles\editor\nvim"
function n { $env:NVIM_APPNAME = 'nvim-pacman'; try { nvim @args } finally { $env:NVIM_APPNAME = $null } }
```

## Desarrollo

```bash
make test         # instalador
make nvim-test    # configuración, sin red
make e2e-nvim     # instalación real en contenedor (IMAGE=fedora:latest)
```

El banner se regenera con `nvim -l editor/nvim/scripts/render_banner.lua`.
