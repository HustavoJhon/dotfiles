package symlink

import (
	"os"
	"path/filepath"
	"testing"
)

// Links made before a repo directory moved keep working through a symlink at
// the old path, still count as ours, and are updated on the next install.
func TestLinkThroughOldPath(t *testing.T) {
	repo, home := t.TempDir(), t.TempDir()
	src := filepath.Join(repo, "config/shell/.zshrc")
	write(t, src, "zsh")
	if err := os.Symlink("config/shell", filepath.Join(repo, "shell")); err != nil {
		t.Fatal(err)
	}
	old, dest := filepath.Join(repo, "shell/.zshrc"), filepath.Join(home, ".zshrc")
	if err := os.Symlink(old, dest); err != nil {
		t.Fatal(err)
	}

	m := NewManager(repo, home)
	links := []Link{{Src: "config/shell/.zshrc", Dest: ".zshrc"}}
	if got := m.Check(links[0]); got != Linked {
		t.Fatalf("status %v, want Linked", got)
	}

	m.DryRun = true
	if _, err := m.CreateLinks(links); err != nil {
		t.Fatal(err)
	}
	if target, _ := os.Readlink(dest); target != old {
		t.Fatalf("dry-run changed the link: %s", target)
	}

	m.DryRun = false
	if n, err := m.CreateLinks(links); n != 1 || err != nil {
		t.Fatal(n, err)
	}
	if target, _ := os.Readlink(dest); target != src {
		t.Errorf("link not updated: %s", target)
	}
	if len(m.Backups()) != 0 {
		t.Error("updating our own link must not create a backup")
	}

	// Uninstall also removes links that still use the old path.
	os.Remove(dest)
	if err := os.Symlink(old, dest); err != nil {
		t.Fatal(err)
	}
	if err := m.Unlink(links); err != nil {
		t.Fatal(err)
	}
	if _, err := os.Lstat(dest); !os.IsNotExist(err) {
		t.Error("old link not removed")
	}
}

// A link outside the repo is never ours, even if it reaches the same file.
func TestForeignLinkIsConflict(t *testing.T) {
	repo, home, other := t.TempDir(), t.TempDir(), t.TempDir()
	write(t, filepath.Join(repo, "a"), "x")
	os.Symlink(filepath.Join(repo, "a"), filepath.Join(other, "a"))
	os.Symlink(filepath.Join(other, "a"), filepath.Join(home, "a"))
	if got := NewManager(repo, home).Check(Link{Src: "a", Dest: "a"}); got != Conflict {
		t.Errorf("status %v, want Conflict", got)
	}
}
