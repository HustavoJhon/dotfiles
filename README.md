<div align="center">

<img src="assets/logo/ghost.png" alt="PACMAN" width="110" height="110">

<h1>PACMAN</h1>

<b>dotfiles con instalador TUI · edición Omarchy</b>

<a href="https://github.com/hustavojhon/dotfiles/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/hustavojhon/dotfiles/ci.yml?branch=main&style=for-the-badge&label=CI&labelColor=282828&color=b8bb26" alt="CI"></a>
<img src="https://img.shields.io/badge/Omarchy-4.x-8ec07c?style=for-the-badge&labelColor=282828" alt="Omarchy 4.x">
<img src="https://img.shields.io/badge/Hyprland-Lua-83a598?style=for-the-badge&labelColor=282828&logo=hyprland&logoColor=83a598" alt="Hyprland en Lua">
<img src="https://img.shields.io/badge/Neovim-0.12+-d3869b?style=for-the-badge&labelColor=282828&logo=neovim&logoColor=d3869b" alt="Neovim 0.12 o posterior">
<img src="https://img.shields.io/badge/Go-Bubble%20Tea-fe8019?style=for-the-badge&labelColor=282828&logo=go&logoColor=fe8019" alt="Go con Bubble Tea">
<a href="LICENSE"><img src="https://img.shields.io/badge/Licencia-GPLv3-fabd2f?style=for-the-badge&labelColor=282828" alt="Licencia GPLv3"></a>

Shell, terminales, Neovim, multiplexores y Hyprland, con un instalador que<br>
detecta tu sistema, te deja elegir y guarda lo que ya tenías.

**[Instalar](#instalar)** · **[Neovim](#neovim)** · **[Omarchy](#omarchy)** · **[Módulos](#módulos)** · **[Comandos](#comandos)** · **[Cómo funciona](#cómo-funciona)**

</div>

<img src="assets/screenshots/neovim.gif" alt="Recorrido por PACMAN Neovim: dashboard con paneles en vivo, buscador, código con las barras y explorador" width="100%">

## Instalar

```bash
curl -fsSL https://raw.githubusercontent.com/hustavojhon/dotfiles/main/install.sh | bash
```

Clona el repo en `~/.local/share/pacman-dotfiles`, compila el instalador y abre
la TUI. Nada se sobrescribe sin backup.

<div align="center">
<img src="assets/screenshots/instalador.webp" alt="Recorrido por el instalador: bienvenida, módulos, lenguajes, resumen y siguientes pasos" width="70%">
</div>

<table>
  <tr>
    <td width="50%"><img src="assets/screenshots/instalador-modulos.webp" alt="Pantalla para elegir módulos"></td>
    <td width="50%"><img src="assets/screenshots/instalador-lenguajes.webp" alt="Pantalla para elegir los lenguajes de Neovim"></td>
  </tr>
  <tr>
    <td align="center">Marca solo los módulos que quieras</td>
    <td align="center">Y los lenguajes que uses en Neovim</td>
  </tr>
</table>

¿Prefieres mirar antes de tocar nada? Con el repo clonado, `make dry-run` abre
la misma TUI sin modificar el sistema.

## Neovim

Configuración propia con lazy.nvim, LSP nativo, Gruvbox y acentos morados y
rosados. **`n` abre PACMAN Neovim y `nvim` sigue abriendo el tuyo**: no sustituye
`~/.config/nvim`.

El dashboard muestra en vivo el sistema, los procesos, el proyecto, git y las tareas
pendientes. Al editar, la barra superior lleva los archivos abiertos y la inferior,
git, diagnósticos y servidor de lenguaje.

<img src="assets/screenshots/neovim-codigo.webp" alt="Neovim con el explorador de archivos y código Lua" width="100%">

<img src="assets/screenshots/neovim-buscador.webp" alt="Buscador de archivos con vista previa" width="100%">

Los lenguajes se eligen al instalar, o después con `:PacmanInstall`:

`web` · `typescript` · `astro` · `php` · `python` · `rust` · `bash` · `lua` · `docker` · `sql`

```bash
bin/installer --list-langs
bin/installer --install nvim --nvim-langs php,typescript
```

Instalación, actualización y restauración: [docs/NEOVIM.md](docs/NEOVIM.md)

## Omarchy

En [Omarchy](https://omarchy.org) el instalador lo detecta solo y activa el
módulo **omarchy**: overrides de Hyprland en Lua, barra, temas y branding
PACMAN. No pisa los defaults, así que `omarchy update` sigue funcionando.

<div align="center">
<img src="assets/screenshots/fastfetch.webp" alt="Fastfetch con el logo del fantasma PACMAN" width="82%">
</div>

### Temas

<table>
  <tr>
    <td width="33%"><img src="assets/screenshots/tema-3z7dd3.webp" alt="Fondo y paleta del tema wallhaven-3z7dd3"></td>
    <td width="33%"><img src="assets/screenshots/tema-gjr6ke.webp" alt="Fondo y paleta del tema wallhaven-gjr6ke"></td>
    <td width="33%"><img src="assets/screenshots/tema-gwdvkd.webp" alt="Fondo y paleta del tema wallhaven-gwdvkd"></td>
  </tr>
  <tr>
    <td align="center"><code>wallhaven-3z7dd3</code></td>
    <td align="center"><code>wallhaven-gjr6ke</code></td>
    <td align="center"><code>wallhaven-gwdvkd</code></td>
  </tr>
</table>

```bash
make omarchy                         # instalar solo el módulo
omarchy theme set wallhaven-gjr6ke   # aplicar un tema PACMAN
make omarchy-sync                    # traer al repo cambios hechos en vivo
```

| Qué | Dónde |
|---|---|
| Hyprland (Lua): atajos, input, apariencia, idle, lock | [`platforms/omarchy/hypr/`](platforms/omarchy/hypr) |
| Barra, widgets e idle del shell | [`platforms/omarchy/config/`](platforms/omarchy/config) |
| Logo y salvapantallas PACMAN | [`platforms/omarchy/branding/`](platforms/omarchy/branding) |
| Temas propios con fondos | [`platforms/omarchy/themes/`](platforms/omarchy/themes) |
| Kitty, Ghostty y Fastfetch que siguen el tema | [`kitty`](platforms/omarchy/kitty) · [`ghostty`](platforms/omarchy/ghostty) · [`fastfetch`](platforms/omarchy/fastfetch) |

Guía completa: [docs/OMARCHY.md](docs/OMARCHY.md)

## Módulos

| Módulo | Qué incluye | Plataforma |
|---|---|---|
| **Omarchy** | Hyprland Lua, shell, temas, branding, terminales | Omarchy |
| **ZSH** | Shell modular, aliases, fzf, zoxide, Powerlevel10k | todas |
| **Zellij** · **Tmux** | Multiplexores de terminal | todas |
| **Starship** | Prompt multi-shell | todas |
| **WezTerm** | Terminal en Lua | todas |
| **Neovim** | Dashboard animado, LSP y lenguajes a elegir | todas (opcional) |
| **Kitty** · **Ghostty** · **Fastfetch** | Con tema propio | fuera de Omarchy |
| **Hyprland** | Config clásica `.conf` | fuera de Omarchy |

Detalle de rutas y paquetes: [docs/MODULES.md](docs/MODULES.md)

## Comandos

```bash
make run        # TUI interactiva
make dry-run    # TUI sin tocar nada
make list       # módulos disponibles en este sistema
make status     # qué está enlazado, ausente o en conflicto
make backup     # backup completo en ~/.dotfiles-backup/
make help       # todo lo demás
```

<details>
<summary><b>Sin TUI</b>: scripts, CI u otra máquina</summary>

```bash
bin/installer --install omarchy,zsh,zellij   # o --install all
bin/installer --install zsh --no-packages    # solo enlaces
bin/installer --install all --dry-run        # ver qué haría
bin/installer --restore latest               # devolver lo que había
bin/installer --uninstall nvim               # quitar un módulo
```

</details>

<details>
<summary><b>Desarrollo</b>: tests</summary>

```bash
make test       # tests Go
make nvim-test  # tests de la configuración de Neovim
make e2e        # tests end-to-end en Docker (Ubuntu limpio)
make e2e-nvim   # instalación real de Neovim en un contenedor
```

</details>

## Cómo funciona

- **Symlinks, nunca copias.** Editar en el repo es editar la config viva.
- **Todo tiene vuelta atrás.** Lo que ya existía se mueve a
  `~/.dotfiles-backup/links/<fecha>/` antes de enlazar. Reinstalar es idempotente.
- **Paquetes uno por uno.** Si uno no existe en tu distro es un aviso, no un
  error. Si el binario ya está en el `PATH` (Homebrew, mise…) no se reinstala.
- **`sudo` una sola vez**, y solo si falta algún paquete.

| Familia | Distros | Gestor |
|---|---|---|
| Arch | Omarchy, Arch, CachyOS, EndeavourOS, Manjaro | pacman + AUR |
| Debian | Debian, Ubuntu, Mint, Pop!_OS | apt |
| Fedora | Fedora | dnf |

<details>
<summary><b>Estructura del repo</b></summary>

```
config/
├── editor/nvim      PACMAN Neovim
├── shell/           ZSH modular
├── terminal/        Kitty, Ghostty, WezTerm, Fastfetch, Tmux, Zellij
├── window-manager/  Hyprland (.conf)
└── prompt/          Starship
platforms/
├── omarchy/         Hyprland Lua, shell, temas, branding
└── windows/         PowerShell, Windows Terminal, VS Code
cmd/ internal/       Instalador Go (Bubble Tea + Lip Gloss)
tests/e2e/           Tests end-to-end en Docker
scripts/             Instalación, mantenimiento, sync de Omarchy
assets/ docs/ skills/
```

`editor`, `omarchy`, `prompt`, `shell`, `term` y `wm` son enlaces a las rutas nuevas:
mantienen vivas las instalaciones anteriores.

</details>

## Licencia

[GNU GPL v3](LICENSE)

<br>

<img src="assets/banners/pacman.svg" alt="PACMAN: Pac-Man comiendo puntos seguido de cuatro fantasmas" width="100%">
