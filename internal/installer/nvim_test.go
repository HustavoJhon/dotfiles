package installer

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

type fakeDistro struct{ pm string }

func (f fakeDistro) Name() string                { return "fake" }
func (f fakeDistro) PackageManager() string      { return f.pm }
func (f fakeDistro) IsInstalled(string) bool     { return false }
func (f fakeDistro) InstallPackage(string) error { return nil }

// newInst uses the real repo, an empty $HOME and never touches the network.
func newInst(t *testing.T) *Installer {
	t.Helper()
	repo, _ := filepath.Abs("../..")
	t.Setenv("XDG_DATA_HOME", "")
	return &Installer{
		HomeDir: t.TempDir(), DotfilesDir: repo, Distro: fakeDistro{"apt"},
		SkipPackages: true, LinksOnly: true,
	}
}

func component(t *testing.T, inst *Installer, id string) Component {
	t.Helper()
	comps, err := inst.FindComponents([]string{id})
	if err != nil {
		t.Fatal(err)
	}
	return comps[0]
}

func write(t *testing.T, path, content string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(content), 0o644); err != nil {
		t.Fatal(err)
	}
}

func read(t *testing.T, path string) string {
	t.Helper()
	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	return string(data)
}

func fakeNvim(t *testing.T, path, version string) {
	t.Helper()
	write(t, path, "#!/bin/sh\necho 'NVIM v"+version+"'\n")
	if err := os.Chmod(path, 0o755); err != nil {
		t.Fatal(err)
	}
}

func TestAtLeast(t *testing.T) {
	cases := []struct {
		version, minimum string
		want             bool
	}{
		{"NVIM v0.12.6", "0.12.0", true},
		{"0.12.0", "0.12.0", true},
		{"0.9.5-6ubuntu2", "0.12.0", false},
		{"0.13.0-dev", "0.12.0", true},
		{"1.0", "0.12.0", true},
		{"(none)", "0.12.0", false},
		{"", "0.12.0", false},
	}
	for _, c := range cases {
		if got := atLeast(c.version, c.minimum); got != c.want {
			t.Errorf("atLeast(%q, %q) = %v", c.version, c.minimum, got)
		}
	}
}

func TestSelectNvimLanguages(t *testing.T) {
	inst := newInst(t)
	for list, want := range map[string]int{"": 0, "none": 0, "php, rust": 2} {
		if err := inst.SelectNvimLanguages(list); err != nil || len(inst.NvimLangs) != want {
			t.Errorf("%q: %v %v", list, inst.NvimLangs, err)
		}
	}
	if err := inst.SelectNvimLanguages("all"); err != nil || len(inst.NvimLangs) < 5 {
		t.Errorf("all: %v %v", inst.NvimLangs, err)
	}
	if err := inst.SelectNvimLanguages("php,cobol"); err == nil {
		t.Error("unknown language must fail")
	}
}

func TestNodeOnlyWhenNeeded(t *testing.T) {
	t.Setenv("PATH", t.TempDir())
	inst := newInst(t)
	inst.NvimLangs = []string{"rust"}
	if contains(nvimPackages(inst), "nodejs") {
		t.Error("rust does not need Node")
	}
	inst.NvimLangs = []string{"rust", "php"}
	if !contains(nvimPackages(inst), "nodejs") {
		t.Error("php needs Node")
	}
}

func TestFindNvim(t *testing.T) {
	inst := newInst(t)
	bin := t.TempDir()
	t.Setenv("PATH", bin+":/usr/bin:/bin")
	fakeNvim(t, filepath.Join(bin, "nvim"), "0.9.5")
	if got, found := inst.findNvim("0.12.0"); got != "" || found != "0.9.5" {
		t.Fatalf("old Neovim accepted: %q %q", got, found)
	}
	if inst.nvimFromDistro("0.12.0") {
		t.Error("an installed old Neovim must not be upgraded through the distro")
	}
	fakeNvim(t, inst.managedNvim(), "0.12.7")
	if got, _ := inst.findNvim("0.12.0"); got != inst.managedNvim() {
		t.Fatalf("managed Neovim not used: %q", got)
	}
}

func TestNvimKeepsExistingConfigs(t *testing.T) {
	inst := newInst(t)
	home := inst.HomeDir
	write(t, filepath.Join(home, ".config/nvim/init.lua"), "omarchy")
	write(t, filepath.Join(home, ".config/nvim-pacman/init.lua"), "previous")
	write(t, filepath.Join(home, ".local/share/nvim-pacman/keep"), "data")
	write(t, filepath.Join(home, ".local/state/nvim/keep"), "state")
	const bashrc = "export A=1"
	write(t, filepath.Join(home, ".bashrc"), bashrc)
	nvim := component(t, inst, "nvim")

	inst.DryRun = true
	if r := inst.InstallComponent(nvim); r.Err != nil {
		t.Fatal(r.Err)
	}
	if read(t, filepath.Join(home, ".config/nvim-pacman/init.lua")) != "previous" ||
		read(t, filepath.Join(home, ".bashrc")) != bashrc {
		t.Fatal("dry-run changed files")
	}
	if _, err := os.Stat(filepath.Join(home, ".dotfiles-backup")); !os.IsNotExist(err) {
		t.Fatal("dry-run created backups")
	}

	inst.DryRun = false
	for range 2 { // the second run must change nothing
		if r := inst.InstallComponent(nvim); r.Err != nil || len(r.Warnings) > 0 {
			t.Fatal(r.Err, r.Warnings)
		}
	}
	if read(t, filepath.Join(home, ".config/nvim/init.lua")) != "omarchy" {
		t.Error("~/.config/nvim changed")
	}
	if read(t, filepath.Join(home, ".local/share/nvim-pacman/keep")) != "data" ||
		read(t, filepath.Join(home, ".local/state/nvim/keep")) != "state" {
		t.Error("data or state changed")
	}
	if target, _ := os.Readlink(filepath.Join(home, nvimDest)); target != filepath.Join(inst.DotfilesDir, nvimSrc) {
		t.Errorf("bad link: %q", target)
	}
	if n := strings.Count(read(t, filepath.Join(home, ".bashrc")), shellBegin); n != 1 {
		t.Errorf("shell block added %d times", n)
	}
	if got := len(inst.Backups()); got != 1 {
		t.Errorf("%d backups, want 1", got)
	}

	if r := inst.UninstallComponent(nvim); r.Err != nil {
		t.Fatal(r.Err)
	}
	if got := read(t, filepath.Join(home, ".bashrc")); got != bashrc+"\n" {
		t.Errorf(".bashrc after uninstall: %q", got)
	}
	if err := inst.Restore("latest", &strings.Builder{}); err != nil {
		t.Fatal(err)
	}
	if read(t, filepath.Join(home, ".config/nvim-pacman/init.lua")) != "previous" {
		t.Error("previous config not restored")
	}
}

func TestLegacyLinkIsRetired(t *testing.T) {
	inst := newInst(t)
	legacy := filepath.Join(inst.HomeDir, legacyNvimDest)
	if err := os.MkdirAll(filepath.Dir(legacy), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.Symlink(filepath.Join(inst.DotfilesDir, nvimSrc), legacy); err != nil {
		t.Fatal(err)
	}
	if r := inst.InstallComponent(component(t, inst, "nvim")); r.Err != nil {
		t.Fatal(r.Err)
	}
	if _, err := os.Lstat(legacy); !os.IsNotExist(err) {
		t.Error("legacy link still in place")
	}
}

func TestNoAlias(t *testing.T) {
	inst := newInst(t)
	inst.NoAlias = true
	write(t, filepath.Join(inst.HomeDir, ".bashrc"), "x\n")
	inst.InstallComponent(component(t, inst, "nvim"))
	if got := read(t, filepath.Join(inst.HomeDir, ".bashrc")); got != "x\n" {
		t.Errorf(".bashrc changed: %q", got)
	}
}
