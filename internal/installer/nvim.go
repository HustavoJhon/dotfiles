package installer

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/hustavojhon/dotfiles/internal/distro"
	"github.com/hustavojhon/dotfiles/internal/symlink"
)

const (
	nvimSrc  = "config/editor/nvim"
	nvimApp  = "nvim-pacman"
	nvimDest = ".config/" + nvimApp
	// legacyNvimDest is where this module used to be linked.
	legacyNvimDest = ".config/nvim"
)

// Language is one entry of config/editor/nvim/languages.json, the same file the
// Neovim config reads. Everything in it is optional.
type Language struct {
	ID   string `json:"id"`
	Name string `json:"name"`
	MB   int    `json:"mb"`
	Node bool   `json:"node"`
}

type nvimSpec struct {
	MinNeovim string     `json:"min_neovim"`
	Languages []Language `json:"languages"`
}

func (inst *Installer) loadNvimSpec() (nvimSpec, error) {
	var spec nvimSpec
	data, err := os.ReadFile(filepath.Join(inst.DotfilesDir, nvimSrc, "languages.json"))
	if err != nil {
		return spec, err
	}
	err = json.Unmarshal(data, &spec)
	return spec, err
}

// NvimLanguages lists the languages that can be selected.
func (inst *Installer) NvimLanguages() ([]Language, error) {
	spec, err := inst.loadNvimSpec()
	return spec.Languages, err
}

// SelectNvimLanguages validates and stores a comma separated selection:
// "all", "none" (or empty), or ids such as "php,rust".
func (inst *Installer) SelectNvimLanguages(list string) error {
	inst.NvimLangs = nil
	list = strings.TrimSpace(list)
	if list == "" || list == "none" {
		return nil
	}
	langs, err := inst.NvimLanguages()
	if err != nil {
		return err
	}
	var ids []string
	known := map[string]bool{}
	for _, l := range langs {
		ids = append(ids, l.ID)
		known[l.ID] = true
	}
	if list == "all" {
		inst.NvimLangs = ids
		return nil
	}
	for _, id := range strings.Split(list, ",") {
		id = strings.TrimSpace(id)
		if !known[id] {
			return fmt.Errorf("lenguaje desconocido: %q (disponibles: %s)", id, strings.Join(ids, " "))
		}
		inst.NvimLangs = append(inst.NvimLangs, id)
	}
	return nil
}

// ---------------------------------------------------------------- versions

var versionRe = regexp.MustCompile(`(\d+)\.(\d+)(?:\.(\d+))?`)

// atLeast compares the first x.y.z found in each string.
func atLeast(version, minimum string) bool {
	v, m := versionRe.FindStringSubmatch(version), versionRe.FindStringSubmatch(minimum)
	if v == nil || m == nil {
		return false
	}
	for i := 1; i <= 3; i++ {
		a, _ := strconv.Atoi(v[i])
		b, _ := strconv.Atoi(m[i])
		if a != b {
			return a > b
		}
	}
	return true
}

func (inst *Installer) dataDir() string {
	if dir := os.Getenv("XDG_DATA_HOME"); filepath.IsAbs(dir) {
		return dir
	}
	return filepath.Join(inst.HomeDir, ".local", "share")
}

// managedNvim is the private Neovim used when the distro ships an old one.
// It never shadows the system `nvim`: only the `n` function uses it.
func (inst *Installer) managedNvim() string {
	return filepath.Join(inst.dataDir(), "pacman-nvim", "current", "bin", "nvim")
}

// findNvim returns a compatible Neovim, or "" plus a description of what was
// found instead.
func (inst *Installer) findNvim(minimum string) (bin, found string) {
	found = "no instalado"
	for _, name := range []string{inst.managedNvim(), "nvim"} {
		path, err := exec.LookPath(name)
		if err != nil {
			continue
		}
		out, err := exec.Command(path, "--version").Output()
		if err != nil {
			continue
		}
		version := versionRe.FindString(string(out))
		if atLeast(version, minimum) {
			return path, version
		}
		found = version
	}
	return "", found
}

// ---------------------------------------------------------------- packages

// nvimPackages returns the packages for the current selection. Only the ones
// that apply are listed: Node is skipped unless a language needs it, and
// Neovim itself when the distro version would be too old.
func nvimPackages(inst *Installer) []string {
	pkgs := []string{"git", "curl", "tar", "unzip", "gcc", "ripgrep", "fd", "lazygit"}
	spec, err := inst.loadNvimSpec()
	if err != nil {
		return pkgs
	}
	for _, l := range spec.Languages {
		if l.Node && contains(inst.NvimLangs, l.ID) {
			pkgs = append(pkgs, "nodejs", "npm")
			break
		}
	}
	if inst.nvimFromDistro(spec.MinNeovim) {
		pkgs = append([]string{"neovim"}, pkgs...)
	}
	return pkgs
}

// nvimFromDistro reports whether the package manager can provide a compatible
// Neovim. An existing older one is never upgraded: on Arch that would be a
// partial upgrade, and elsewhere the repositories have nothing newer.
func (inst *Installer) nvimFromDistro(minimum string) bool {
	if inst.nvimCandidate == nil {
		ok := false
		if _, err := exec.LookPath("nvim"); err != nil {
			if bin, _ := inst.findNvim(minimum); bin == "" {
				ok = atLeast(distro.CandidateVersion(inst.Distro.PackageManager(), "neovim"), minimum)
			}
		}
		inst.nvimCandidate = &ok
	}
	return *inst.nvimCandidate
}

func contains(list []string, s string) bool {
	for _, v := range list {
		if v == s {
			return true
		}
	}
	return false
}

// ---------------------------------------------------------------- install

// setupNvim runs after the config is linked.
func setupNvim(inst *Installer, res *Result) {
	inst.retireLegacyNvim(res)
	if !inst.NoAlias {
		inst.addShellFunction(res)
	}
	if inst.LinksOnly {
		res.logf("  - plugins y herramientas sin instalar (--no-packages)")
		return
	}

	spec, err := inst.loadNvimSpec()
	if err != nil {
		res.warnf("languages.json: %v", err)
		return
	}
	bin, found := inst.findNvim(spec.MinNeovim)
	switch {
	case bin != "":
		res.logf("  ✓ Neovim %s (%s)", found, bin)
	case inst.DryRun && inst.nvimFromDistro(spec.MinNeovim):
		// Already announced as a package.
	case inst.DryRun:
		res.logf("  ~ descargaría Neovim %s en %s (actual: %s)", managedNvimVersion, filepath.Dir(filepath.Dir(inst.managedNvim())), found)
	default:
		res.logf("  ~ Neovim %s o superior necesario (actual: %s): se descarga uno propio", spec.MinNeovim, found)
		if err := inst.installManagedNvim(); err != nil {
			res.warnf("Neovim: %v", err)
			return
		}
		if bin, found = inst.findNvim(spec.MinNeovim); bin == "" {
			res.warnf("Neovim %s descargado, pero no se pudo ejecutar", managedNvimVersion)
			return
		}
		res.logf("  ✓ Neovim %s (%s)", found, bin)
	}

	langs := "ninguno"
	if len(inst.NvimLangs) > 0 {
		langs = strings.Join(inst.NvimLangs, " ")
	}
	if inst.DryRun {
		res.logf("  ~ instalaría los plugins de lazy-lock.json")
		res.logf("  ~ instalaría herramientas de lenguajes: %s (~%d MB)", langs, inst.nvimSize(spec))
		return
	}

	if out, err := inst.runNvim(bin, 10*time.Minute, "+Lazy! restore", "+qa"); err != nil {
		res.warnf("plugins: %v: %s", err, lastLine(out))
		return
	}
	if missing := inst.missingPlugins(); len(missing) > 0 {
		res.warnf("plugins sin instalar: %s", strings.Join(missing, " "))
		return
	}
	res.logf("  ✓ plugins instalados")

	command := strings.TrimSpace("+PacmanInstall " + strings.Join(inst.NvimLangs, " "))
	if out, err := inst.runNvim(bin, 20*time.Minute, command, "+qa"); err != nil {
		res.warnf("herramientas: %v: %s", err, failureLine(out))
		return
	}
	res.logf("  ✓ herramientas de lenguajes: %s", langs)
	if len(inst.NvimLangs) == 0 {
		res.logf("    añádelas cuando quieras con :PacmanInstall")
	}
}

func (inst *Installer) nvimSize(spec nvimSpec) int {
	total := 0
	for _, l := range spec.Languages {
		if contains(inst.NvimLangs, l.ID) {
			total += l.MB
		}
	}
	return total
}

func (inst *Installer) runNvim(bin string, timeout time.Duration, args ...string) (string, error) {
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	cmd := exec.CommandContext(ctx, bin, append([]string{"--headless"}, args...)...)
	cmd.Dir = inst.HomeDir
	cmd.Env = append(cmd.Environ(),
		"HOME="+inst.HomeDir,
		"NVIM_APPNAME="+nvimApp,
		"XDG_CONFIG_HOME="+filepath.Join(inst.HomeDir, ".config"),
	)
	var out bytes.Buffer
	cmd.Stdout, cmd.Stderr = &out, &out
	err := cmd.Run()
	if ctx.Err() != nil {
		err = fmt.Errorf("tiempo agotado (%s)", timeout)
	}
	return out.String(), err
}

// missingPlugins checks lazy-lock.json against the disk: Neovim exits with 0
// even when a clone fails.
func (inst *Installer) missingPlugins() []string {
	data, err := os.ReadFile(filepath.Join(inst.DotfilesDir, nvimSrc, "lazy-lock.json"))
	if err != nil {
		return []string{"lazy-lock.json"}
	}
	var lock map[string]json.RawMessage
	if err := json.Unmarshal(data, &lock); err != nil {
		return []string{"lazy-lock.json"}
	}
	var missing []string
	for name := range lock {
		if _, err := os.Stat(filepath.Join(inst.dataDir(), nvimApp, "lazy", name)); err != nil {
			missing = append(missing, name)
		}
	}
	return missing
}

// retireLegacyNvim removes the link older versions left at ~/.config/nvim.
// Any other config found there (Omarchy, LazyVim, your own) is kept.
func (inst *Installer) retireLegacyNvim(res *Result) {
	sm := inst.links(resultWriter{res})
	legacy := symlink.Link{Src: nvimSrc, Dest: legacyNvimDest}
	switch sm.Check(legacy) {
	case symlink.Linked:
		if inst.DryRun {
			res.logf("  ~ retiraría el enlace antiguo ~/%s", legacyNvimDest)
			return
		}
		if err := sm.Retire(filepath.Join(inst.HomeDir, legacyNvimDest)); err != nil {
			res.warnf("%v", err)
		}
	case symlink.Conflict:
		res.logf("  = ~/%s se conserva: ábrelo con `nvim`", legacyNvimDest)
	}
}

// ---------------------------------------------------------------- shell

const (
	shellBegin = "# >>> pacman nvim >>>"
	shellEnd   = "# <<< pacman nvim <<<"
	shellLine  = `[ -r "$HOME/.config/nvim-pacman/shell/n.sh" ] && . "$HOME/.config/nvim-pacman/shell/n.sh"`
)

// addShellFunction makes `n` available in Bash. Zsh gets it from the zsh
// module. Omarchy defines its own `n` as a Bash function, so a script on PATH
// would not be enough.
func (inst *Installer) addShellFunction(res *Result) {
	rc := filepath.Join(inst.HomeDir, ".bashrc")
	if data, err := os.ReadFile(rc); err == nil {
		switch {
		case bytes.Contains(data, []byte(shellBegin)):
			res.logf("  = función n ya configurada en ~/.bashrc")
		case inst.DryRun:
			res.logf("  ~ añadiría la función n a ~/.bashrc")
		default:
			if err := inst.appendShellBlock(rc, data, res); err != nil {
				res.warnf("~/.bashrc: %v", err)
			}
		}
	}

	zshrc := filepath.Join(inst.HomeDir, ".zshrc")
	if data, err := os.ReadFile(zshrc); err == nil {
		_, module := os.Lstat(filepath.Join(inst.HomeDir, ".dotfiles/zsh/aliases.zsh"))
		if module != nil && !bytes.Contains(data, []byte("nvim-pacman/shell/n.sh")) {
			res.logf("  - para usar n en tu ~/.zshrc añade: %s", shellLine)
		}
	}
}

func (inst *Installer) appendShellBlock(rc string, data []byte, res *Result) error {
	info, err := os.Stat(rc)
	if err != nil {
		return err
	}
	backup := filepath.Join(inst.HomeDir, ".dotfiles-backup", "bashrc-"+time.Now().Format("20060102-150405"))
	if err := os.MkdirAll(filepath.Dir(backup), 0o755); err != nil {
		return err
	}
	if err := os.WriteFile(backup, data, info.Mode().Perm()); err != nil {
		return err
	}
	block := "\n" + shellBegin + "\n" + shellLine + "\n" + shellEnd + "\n"
	if len(data) > 0 && data[len(data)-1] != '\n' {
		block = "\n" + block
	}
	f, err := os.OpenFile(rc, os.O_APPEND|os.O_WRONLY, 0)
	if err != nil {
		return err
	}
	if _, err := f.WriteString(block); err != nil {
		f.Close()
		return err
	}
	if err := f.Close(); err != nil {
		return err
	}
	res.logf("  ~ respaldo: %s", backup)
	res.logf("  ✓ función n en ~/.bashrc")
	res.logf("    las terminales ya abiertas siguen con la n anterior: ejecuta en ellas `source ~/.bashrc`")
	return nil
}

// removeShellFunction deletes exactly the block added by addShellFunction.
func (inst *Installer) removeShellFunction(res *Result) {
	rc := filepath.Join(inst.HomeDir, ".bashrc")
	data, err := os.ReadFile(rc)
	if err != nil {
		return
	}
	text := string(data)
	begin := strings.Index(text, shellBegin)
	end := strings.Index(text, shellEnd)
	if begin < 0 || end < begin {
		return
	}
	if inst.DryRun {
		res.logf("  ~ quitaría la función n de ~/.bashrc")
		return
	}
	before := strings.TrimSuffix(text[:begin], "\n")
	after := strings.TrimPrefix(text[end+len(shellEnd):], "\n")
	if err := os.WriteFile(rc, []byte(before+after), 0o644); err != nil {
		res.warnf("~/.bashrc: %v", err)
		return
	}
	res.logf("  ✓ función n quitada de ~/.bashrc")
}

// ---------------------------------------------------------------- helpers

func lastLine(s string) string {
	lines := splitLines(strings.TrimSpace(s))
	if len(lines) == 0 {
		return ""
	}
	return strings.TrimSpace(lines[len(lines)-1])
}

func failureLine(out string) string {
	for _, line := range splitLines(out) {
		if strings.HasPrefix(line, "Fallaron: ") {
			return line
		}
	}
	return lastLine(out)
}
