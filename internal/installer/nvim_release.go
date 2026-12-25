package installer

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"time"
)

// Official Neovim build for distros that ship an older one. To update it,
// change the version and copy both checksums from the release page.
const managedNvimVersion = "0.12.7"

var managedNvimBuilds = map[string]struct{ file, sha256 string }{
	"amd64": {"nvim-linux-x86_64.tar.gz", "bb488a65a18b75c4bf35f128ac91b962eab845ba0e89685f33609b70f6090a12"},
	"arm64": {"nvim-linux-arm64.tar.gz", "30a7b798b35426f6d3197c6b780f6f3860125c14f8cc12d10df1d43e60aee4eb"},
}

func (inst *Installer) installManagedNvim() error {
	build, ok := managedNvimBuilds[runtime.GOARCH]
	if !ok {
		return fmt.Errorf("no hay binario oficial para %s: instala Neovim a mano", runtime.GOARCH)
	}
	url := "https://github.com/neovim/neovim/releases/download/v" + managedNvimVersion + "/" + build.file

	base := filepath.Join(inst.dataDir(), "pacman-nvim")
	if err := os.MkdirAll(base, 0o755); err != nil {
		return err
	}
	tmp, err := os.MkdirTemp(base, ".tmp-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(tmp)

	archive := filepath.Join(tmp, build.file)
	if err := download(url, archive, build.sha256); err != nil {
		return err
	}
	tree := filepath.Join(tmp, "nvim")
	if err := os.Mkdir(tree, 0o755); err != nil {
		return err
	}
	if out, err := exec.Command("tar", "-xzf", archive, "-C", tree, "--strip-components=1").CombinedOutput(); err != nil {
		return fmt.Errorf("tar: %w: %s", err, lastLine(string(out)))
	}

	final := filepath.Join(base, managedNvimVersion)
	if _, err := os.Stat(final); os.IsNotExist(err) {
		if err := os.Rename(tree, final); err != nil {
			return err
		}
	}
	// Replace the link atomically: an open Neovim keeps working.
	link := filepath.Join(tmp, "current")
	if err := os.Symlink(managedNvimVersion, link); err != nil {
		return err
	}
	return os.Rename(link, filepath.Join(base, "current"))
}

func download(url, dest, want string) error {
	client := &http.Client{Timeout: 10 * time.Minute}
	resp, err := client.Get(url)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("%s: %s", url, resp.Status)
	}
	f, err := os.Create(dest)
	if err != nil {
		return err
	}
	defer f.Close()
	hash := sha256.New()
	if _, err := io.Copy(io.MultiWriter(f, hash), resp.Body); err != nil {
		return err
	}
	if got := hex.EncodeToString(hash.Sum(nil)); got != want {
		return fmt.Errorf("%s: suma SHA-256 incorrecta", filepath.Base(dest))
	}
	return f.Close()
}
