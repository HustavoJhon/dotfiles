package symlink

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strings"
)

func (m *Manager) linksRoot() string {
	return filepath.Join(m.HomeDir, ".dotfiles-backup", "links")
}

// Backups lists the available backups, oldest first.
func (m *Manager) Backups() []string {
	entries, _ := os.ReadDir(m.linksRoot())
	var out []string
	for _, e := range entries {
		if e.IsDir() {
			out = append(out, e.Name())
		}
	}
	sort.Strings(out)
	return out
}

// Unlink removes the links that point to this repo and nothing else.
func (m *Manager) Unlink(links []Link) error {
	for _, l := range links {
		_, dest := m.paths(l)
		if m.Check(l) != Linked {
			fmt.Fprintf(m.Out, "  - %s: ~/%s no es un enlace de PACMAN, no se toca\n", l.Desc, l.Dest)
			continue
		}
		if m.DryRun {
			fmt.Fprintf(m.Out, "  ~ quitaría %s\n", dest)
			continue
		}
		if err := os.Remove(dest); err != nil {
			return err
		}
		fmt.Fprintf(m.Out, "  ✓ enlace quitado: %s\n", dest)
	}
	return nil
}

// Restore copies a backup ("latest" or a name from Backups) back to $HOME.
// It only replaces links that point to this repo or missing files; anything
// else is left alone. The backup itself is kept.
func (m *Manager) Restore(name string) error {
	all := m.Backups()
	if len(all) == 0 {
		return fmt.Errorf("no hay respaldos en %s", m.linksRoot())
	}
	if name == "latest" {
		name = all[len(all)-1]
	}
	found := false
	for _, b := range all {
		found = found || b == name
	}
	if !found {
		return fmt.Errorf("respaldo desconocido: %q (disponibles: %s)", name, strings.Join(all, " "))
	}
	fmt.Fprintf(m.Out, "Respaldo %s\n", name)
	return m.restoreDir(filepath.Join(m.linksRoot(), name), "")
}

func (m *Manager) restoreDir(root, rel string) error {
	entries, err := os.ReadDir(filepath.Join(root, rel))
	if err != nil {
		return err
	}
	for _, e := range entries {
		child := filepath.Join(rel, e.Name())
		src, dest := filepath.Join(root, child), filepath.Join(m.HomeDir, child)
		info, err := os.Lstat(dest)
		switch {
		case os.IsNotExist(err):
		case err != nil:
			return err
		case m.ownLink(dest):
			if !m.DryRun {
				if err := os.Remove(dest); err != nil {
					return err
				}
			}
		case info.IsDir() && e.IsDir():
			if err := m.restoreDir(root, child); err != nil {
				return err
			}
			continue
		default:
			fmt.Fprintf(m.Out, "  - ~/%s ya existe y no es de PACMAN, no se toca\n", child)
			continue
		}
		if m.DryRun {
			fmt.Fprintf(m.Out, "  ~ restauraría ~/%s\n", child)
			continue
		}
		if out, err := exec.Command("cp", "-a", "-T", "--", src, dest).CombinedOutput(); err != nil {
			return fmt.Errorf("no se pudo restaurar ~/%s: %w: %s", child, err, strings.TrimSpace(string(out)))
		}
		fmt.Fprintf(m.Out, "  ✓ ~/%s\n", child)
	}
	return nil
}

// ownLink reports whether path is a symlink into the dotfiles repo.
func (m *Manager) ownLink(path string) bool {
	target, err := os.Readlink(path)
	if err != nil {
		return false
	}
	if !filepath.IsAbs(target) {
		target = filepath.Join(filepath.Dir(path), target)
	}
	rel, err := filepath.Rel(m.DotfilesDir, target)
	return err == nil && rel != ".." && !strings.HasPrefix(rel, "../")
}
