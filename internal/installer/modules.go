package installer

import (
	"github.com/hustavojhon/dotfiles/internal/symlink"
)

// Platform restricts on which systems a component is offered.
type Platform int

const (
	Any         Platform = iota
	OmarchyOnly          // only on Omarchy
	NotOmarchy           // replaced by the Omarchy component on Omarchy
)

type Component struct {
	ID          string
	Name        string
	Description string
	// Packages are installed one by one; a missing package is a warning,
	// never a fatal error (names differ between distros).
	Packages []string
	// ExtraPackages adds packages that depend on the system or the selection.
	ExtraPackages func(inst *Installer) []string
	Links         []symlink.Link
	Platform      Platform
	// GUI components are hidden on WSL (no display server).
	GUI bool
	// Default marks the component as pre-selected in the menu.
	Default bool
	// PostInstall runs after links are in place (e.g. reload Hyprland). It is
	// also called on --dry-run and must only describe its work then.
	PostInstall func(inst *Installer, res *Result)
	// PostRemove undoes what PostInstall changed outside the links.
	PostRemove func(inst *Installer, res *Result)
}

func l(src, dest, desc string) symlink.Link { return symlink.Link{Src: src, Dest: dest, Desc: desc} }

var Components = []Component{
	{
		ID:          "omarchy",
		Name:        "Omarchy",
		Description: "Hyprland Lua, barra, temas, branding PACMAN y terminales",
		Platform:    OmarchyOnly,
		Default:     true,
		Links: []symlink.Link{
			l("platforms/omarchy/hypr/hyprland.lua", ".config/hypr/hyprland.lua", "Hyprland principal"),
			l("platforms/omarchy/hypr/bindings.lua", ".config/hypr/bindings.lua", "Atajos de teclado"),
			l("platforms/omarchy/hypr/input.lua", ".config/hypr/input.lua", "Teclado y touchpad"),
			l("platforms/omarchy/hypr/looknfeel.lua", ".config/hypr/looknfeel.lua", "Apariencia"),
			l("platforms/omarchy/hypr/autostart.lua", ".config/hypr/autostart.lua", "Autostart"),
			l("platforms/omarchy/hypr/hypridle.conf", ".config/hypr/hypridle.conf", "Hypridle"),
			l("platforms/omarchy/hypr/hyprlock.conf", ".config/hypr/hyprlock.conf", "Hyprlock"),
			l("platforms/omarchy/config/shell.json", ".config/omarchy/shell.json", "Barra / shell de Omarchy"),
			l("platforms/omarchy/config/shell.toml", ".config/omarchy/shell.toml", "Fuente del shell"),
			l("platforms/omarchy/branding/about.txt", ".config/omarchy/branding/about.txt", "Logo PACMAN (fastfetch/about)"),
			l("platforms/omarchy/branding/screensaver.txt", ".config/omarchy/branding/screensaver.txt", "Salvapantallas PACMAN"),
			l("platforms/omarchy/themes/wallhaven-3z7dd3", ".config/omarchy/themes/wallhaven-3z7dd3", "Tema wallhaven-3z7dd3"),
			l("platforms/omarchy/themes/wallhaven-gjr6ke", ".config/omarchy/themes/wallhaven-gjr6ke", "Tema wallhaven-gjr6ke"),
			l("platforms/omarchy/themes/wallhaven-gwdvkd", ".config/omarchy/themes/wallhaven-gwdvkd", "Tema wallhaven-gwdvkd"),
			l("platforms/omarchy/kitty/kitty.conf", ".config/kitty/kitty.conf", "Kitty (sigue el tema)"),
			l("platforms/omarchy/ghostty/config", ".config/ghostty/config", "Ghostty (sigue el tema)"),
			l("platforms/omarchy/fastfetch/config.jsonc", ".config/fastfetch/config.jsonc", "Fastfetch"),
		},
		PostInstall: reloadHyprland,
	},
	{
		ID:          "zsh",
		Name:        "ZSH",
		Description: "Shell modular: aliases, funciones, fzf, zoxide, Powerlevel10k",
		Packages:    []string{"zsh", "fzf", "zoxide", "fd", "bat", "eza"},
		Default:     true,
		Links: []symlink.Link{
			l("config/shell/.zshrc", ".zshrc", "ZSH"),
			l("config/shell/aliases.zsh", ".dotfiles/zsh/aliases.zsh", "Aliases"),
			l("config/shell/exports.zsh", ".dotfiles/zsh/exports.zsh", "Exports"),
			l("config/shell/functions.zsh", ".dotfiles/zsh/functions.zsh", "Funciones"),
			l("config/shell/paths.zsh", ".dotfiles/zsh/paths.zsh", "PATH"),
			l("config/shell/p10k.zsh", ".p10k.zsh", "Powerlevel10k"),
			l("assets/banners/banner.txt", ".dotfiles/banner.txt", "Banner de inicio"),
		},
	},
	{
		ID:          "zellij",
		Name:        "Zellij",
		Description: "Multiplexor de terminal con layouts",
		Packages:    []string{"zellij"},
		Default:     true,
		Links:       []symlink.Link{l("config/terminal/zellij", ".config/zellij", "Zellij")},
	},
	{
		ID:          "tmux",
		Name:        "Tmux",
		Description: "Multiplexor de terminal",
		Packages:    []string{"tmux"},
		Default:     true,
		Links:       []symlink.Link{l("config/terminal/tmux/.tmux.conf", ".config/tmux/tmux.conf", "Tmux")},
	},
	{
		ID:          "starship",
		Name:        "Starship",
		Description: "Prompt multi-shell",
		Packages:    []string{"starship"},
		Links:       []symlink.Link{l("config/prompt/starship.toml", ".config/starship.toml", "Starship")},
	},
	{
		ID:          "kitty",
		GUI:         true,
		Name:        "Kitty",
		Description: "Terminal acelerada por GPU (tema propio)",
		Packages:    []string{"kitty"},
		Platform:    NotOmarchy,
		Default:     true,
		Links:       []symlink.Link{l("config/terminal/kitty", ".config/kitty", "Kitty")},
	},
	{
		ID:          "ghostty",
		GUI:         true,
		Name:        "Ghostty",
		Description: "Terminal nativa por GPU",
		Packages:    []string{"ghostty"},
		Platform:    NotOmarchy,
		Links:       []symlink.Link{l("config/terminal/ghostty/config", ".config/ghostty/config", "Ghostty")},
	},
	{
		ID:          "wezterm",
		GUI:         true,
		Name:        "WezTerm",
		Description: "Terminal configurable en Lua",
		Packages:    []string{"wezterm"},
		Links:       []symlink.Link{l("config/terminal/wezterm/.wezterm.lua", ".wezterm.lua", "WezTerm")},
	},
	{
		ID:          "fastfetch",
		Name:        "Fastfetch",
		Description: "Información del sistema",
		Packages:    []string{"fastfetch"},
		Platform:    NotOmarchy,
		Default:     true,
		Links:       []symlink.Link{l("config/terminal/fastfetch", ".config/fastfetch", "Fastfetch")},
	},
	{
		ID:          "hyprland",
		GUI:         true,
		Name:        "Hyprland",
		Description: "Compositor Wayland (config clásica .conf, fuera de Omarchy)",
		Packages:    []string{"hyprland", "hyprlock", "hypridle", "hyprpaper", "waybar", "wofi", "dunst"},
		Platform:    NotOmarchy,
		Links:       []symlink.Link{l("config/window-manager/hypr", ".config/hypr", "Hyprland")},
	},
	{
		ID:            "nvim",
		Name:          "Neovim",
		Description:   "PACMAN Neovim: se abre con n y convive con ~/.config/nvim",
		ExtraPackages: nvimPackages,
		Links:         []symlink.Link{l(nvimSrc, nvimDest, "PACMAN Neovim")},
		PostInstall:   setupNvim,
		PostRemove: func(inst *Installer, res *Result) {
			inst.removeShellFunction(res)
			res.logf("  - plugins y herramientas se conservan en ~/.local/share/%s", nvimApp)
		},
	},
}
