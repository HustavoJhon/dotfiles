package symlink

import (
	"os"
	"path/filepath"
	"testing"
)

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

func TestRestoreRoundTrip(t *testing.T) {
	repo, home := t.TempDir(), t.TempDir()
	write(t, filepath.Join(repo, "editor/nvim/init.lua"), "new")
	write(t, filepath.Join(repo, "shell/.zshrc"), "new")
	write(t, filepath.Join(home, ".config/app/init.lua"), "old")
	write(t, filepath.Join(home, ".config/other/keep"), "untouched")
	write(t, filepath.Join(home, ".zshrc"), "old")

	links := []Link{{Src: "editor/nvim", Dest: ".config/app"}, {Src: "shell/.zshrc", Dest: ".zshrc"}}
	m := NewManager(repo, home)
	if n, err := m.CreateLinks(links); n != 2 || err != nil {
		t.Fatal(n, err)
	}

	// The user replaced one of the links after installing: it must survive.
	os.Remove(filepath.Join(home, ".zshrc"))
	write(t, filepath.Join(home, ".zshrc"), "edited")

	m.DryRun = true
	if err := m.Restore("latest"); err != nil {
		t.Fatal(err)
	}
	if got := read(t, filepath.Join(home, ".config/app/init.lua")); got != "new" {
		t.Fatalf("dry-run changed files: %q", got)
	}

	m.DryRun = false
	if err := m.Restore("latest"); err != nil {
		t.Fatal(err)
	}
	for path, want := range map[string]string{
		".config/app/init.lua": "old",
		".config/other/keep":   "untouched",
		".zshrc":               "edited",
	} {
		if got := read(t, filepath.Join(home, path)); got != want {
			t.Errorf("%s: got %q want %q", path, got, want)
		}
	}
	if got := read(t, filepath.Join(repo, "editor/nvim/init.lua")); got != "new" {
		t.Errorf("repo modified: %q", got)
	}
	if len(m.Backups()) != 1 {
		t.Errorf("backup must be kept: %v", m.Backups())
	}
	if err := m.Restore("nope"); err == nil {
		t.Error("unknown backup must fail")
	}
}

func TestUnlinkOnlyRemovesOwnLinks(t *testing.T) {
	repo, home := t.TempDir(), t.TempDir()
	write(t, filepath.Join(repo, "a"), "repo")
	write(t, filepath.Join(repo, "b"), "repo")
	write(t, filepath.Join(home, "b"), "mine")
	m := NewManager(repo, home)
	if _, err := m.CreateLinks([]Link{{Src: "a", Dest: "a"}}); err != nil {
		t.Fatal(err)
	}
	if err := m.Unlink([]Link{{Src: "a", Dest: "a"}, {Src: "b", Dest: "b"}}); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Lstat(filepath.Join(home, "a")); !os.IsNotExist(err) {
		t.Error("own link must be removed")
	}
	if got := read(t, filepath.Join(home, "b")); got != "mine" {
		t.Errorf("foreign file changed: %q", got)
	}
}
