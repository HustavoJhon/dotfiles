# PACMAN Architecture

## Overview

PACMAN is a modern dotfiles management platform built with:

- **Go** — TUI installer with Bubble Tea
- **ZSH** — Modular shell configuration
- **Python** — Auxiliary automation scripts
- **GLSL** — Terminal/ compositor shaders

## Project Structure

```
cmd/installer/     ← Go entrypoint
internal/          ← Go packages
├── distro/        ← Multi-distro adapter pattern
├── installer/     ← Orchestrator + module definitions
├── tui/           ← Bubble Tea screens
├── backup/        ← Timestamped backup system
├── symlink/       ← Symlink management layer
└── assets/        ← Pacman Ghost ASCII art

config/            ← General configs, by category
├── editor/nvim    ← Linked as ~/.config/nvim-pacman
├── shell/         ← ZSH
├── terminal/      ← Terminal emulators, multiplexers, Fastfetch
├── window-manager/ ← Classic Hyprland (.conf)
└── prompt/        ← Starship
platforms/
├── omarchy/       ← Omarchy overrides (Hyprland Lua, shell, themes, branding)
└── windows/       ← PowerShell, Windows Terminal, VS Code (manual setup)
tests/e2e/         ← Docker end-to-end tests
scripts/           ← Shell + Python automation
assets/            ← Banners, fonts, logo, screenshots, shaders, wallpapers
docs/              ← Documentation
```

## Distro Adapter Pattern

```go
type DistroAdapter interface {
    Name() string
    PackageManager() string
    IsInstalled(pkg string) bool
    InstallPackage(pkg string) error // sudo -n: credentials cached beforehand
}
```

Each distro family implements this interface:

| Adapter | Package Manager | Distros |
|---|---|---|
| ArchAdapter | pacman (+AUR) | Arch, Omarchy, CachyOS, EndeavourOS, Manjaro |
| DebianAdapter | apt | Debian, Ubuntu, Pop, Mint, Kali |
| FedoraAdapter | dnf | Fedora, RHEL |

Detection reads `/etc/os-release` at runtime. `DistroInfo.IsOmarchy()` switches
the component set (Omarchy-aware), and `distro.IsWSL()` hides GUI components;
see [OMARCHY.md](OMARCHY.md).

## TUI Flow

```
Welcome → Component Select → Summary/Backup → sudo -v (only if packages missing) → Install → Done
```

The language screen appears after Component Select when Neovim is marked.

## Neovim module

`config/editor/nvim/languages.json` is the single source for languages: the installer reads it to
offer a selection, and Neovim to install servers, formatters and parsers (`:PacmanInstall`).
`internal/installer/nvim.go` finds a compatible Neovim (downloading a pinned, checksummed
build when the distro is behind), restores plugins from `lazy-lock.json` and delegates the
rest to Neovim itself. See [NEOVIM.md](NEOVIM.md).

## Symlink Management

Files are NEVER copied. The symlink manager creates `ln -sf` relationships:

```
dotfiles/config/shell/.zshrc          → ~/.zshrc
dotfiles/platforms/omarchy/hypr/*.lua → ~/.config/hypr/*.lua
```

Pre-existing files are moved to `~/.dotfiles-backup/links/<timestamp>/`. Re-running is
idempotent. Nothing is printed to stdout while the TUI runs: output goes to an
`io.Writer` and is shown inside the TUI.

### Compatibility links

Installed links hold absolute repo paths, so moving a directory would break them on the next
`git pull`. These symlinks keep the previous paths valid:

| Old path | Now |
|---|---|
| `editor` | `config/editor` |
| `shell` | `config/shell` |
| `term` | `config/terminal` |
| `wm/{tmux,zellij}` | `config/terminal/{tmux,zellij}` |
| `wm/hypr` | `config/window-manager/hypr` |
| `prompt` | `config/prompt` |
| `omarchy` | `platforms/omarchy` |

The installer counts links through an old path as its own, and reinstalling a module points
them at the new one without creating a backup. Remove a compatibility link only when no
installation uses it.

## CLI

```
installer               TUI
installer --list        components for this system
installer --status      link state
installer --install omarchy,zsh [--dry-run] [--no-packages] [--no-backup]
installer --install nvim --nvim-langs php,rust [--no-alias]
installer --list-langs
installer --uninstall nvim
installer --restore list|latest|<name> [--dry-run]
installer --backup-only
```
