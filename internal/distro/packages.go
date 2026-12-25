package distro

import (
	"context"
	"os"
	"os/exec"
	"strings"
	"time"
)

// packageNames translates the generic names used by modules when a distro
// calls the package something else.
var packageNames = map[string]map[string]string{
	"apt": {"fd": "fd-find"},
	"dnf": {"fd": "fd-find", "npm": "nodejs-npm"},
}

// PackageName returns the name of pkg for a package manager.
func PackageName(manager, pkg string) string {
	if name, ok := packageNames[manager][pkg]; ok {
		return name
	}
	return pkg
}

// CandidateVersion returns the version the package manager would install, or
// "" when unknown. It never needs root.
func CandidateVersion(manager, pkg string) string {
	switch manager {
	case "pacman":
		return field(output("pacman", "-Si", pkg), "Version")
	case "apt":
		return field(output("apt-cache", "policy", pkg), "Candidate")
	case "dnf":
		lines := strings.Fields(output("dnf", "-q", "repoquery", "--latest-limit=1", "--qf", "%{version}\n", pkg))
		if len(lines) > 0 {
			return lines[len(lines)-1]
		}
	}
	return ""
}

// field reads "Key : value" from the output of a package manager.
func field(out, key string) string {
	for _, line := range strings.Split(out, "\n") {
		k, v, ok := strings.Cut(line, ":")
		if ok && strings.TrimSpace(k) == key {
			return strings.TrimSpace(v)
		}
	}
	return ""
}

func output(name string, args ...string) string {
	ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
	defer cancel()
	cmd := exec.CommandContext(ctx, name, args...)
	// dnf logs to the state dir even for queries: keep it out of $HOME.
	cmd.Env = append(cmd.Environ(), "LC_ALL=C", "XDG_STATE_HOME="+os.TempDir())
	out, _ := cmd.Output()
	return string(out)
}
