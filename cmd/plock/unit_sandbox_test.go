package main

import (
	"path/filepath"
	"sort"
	"strings"
	"testing"
)

// The unit's sandbox is a claim about which paths the daemon may write, and the claim broke
// once already (#577): ProtectSystem=strict mounted the whole tree read-only inside the
// unit's namespace, the unit declared the certificate and audit directories but not the
// policy directory, and every web write died on EROFS in config.Save's temporary file --
// while the host-side doctor, which cannot see inside a mount namespace, kept reporting the
// config writable and enforcement kept looking healthy. Nothing in the tree checked the
// unit against what the daemon actually writes, so nothing caught it.
//
// This test is that check. It reads deploy/plock.service as data and pins the invariant:
// under ProtectSystem=strict or full, the directory of the --config document in ExecStart
// must be among the paths the unit declares writable -- a ReadWritePaths entry, or a
// State/Logs/Cache/Runtime directory, each of which systemd creates and makes writable
// under /var/lib, /var/log, /var/cache and /run. The day a write path outgrows the
// declarations, the test fails here instead of on a parent's Save button.

// unitServiceDirectives parses the [Service] section of a unit file into its directives.
// Comments and blank lines are skipped; anything else in the section must be a Key=Value
// line, because a directive shape this parser does not know is exactly the drift the test
// above exists to catch. Repeated keys accumulate (systemd appends list values the same
// way); values keep their raw text and the caller splits on whitespace.
func unitServiceDirectives(t *testing.T, unit string) map[string][]string {
	t.Helper()
	directives := map[string][]string{}
	inService := false
	for i, line := range strings.Split(unit, "\n") {
		trimmed := strings.TrimSpace(line)
		if strings.HasPrefix(trimmed, "[") {
			inService = trimmed == "[Service]"
			continue
		}
		if !inService || trimmed == "" || strings.HasPrefix(trimmed, "#") {
			continue
		}
		key, value, ok := strings.Cut(trimmed, "=")
		if !ok {
			t.Fatalf("deploy/plock.service line %d: %q is neither a comment nor a Key=Value directive", i+1, trimmed)
		}
		directives[key] = append(directives[key], value)
	}
	return directives
}

// configPathFromExecStart pulls the --config argument out of an ExecStart value, in both
// the `--config PATH` and `--config=PATH` spellings.
func configPathFromExecStart(t *testing.T, execStart string) string {
	t.Helper()
	fields := strings.Fields(execStart)
	for i, f := range fields {
		switch {
		case f == "--config":
			if i+1 >= len(fields) {
				t.Fatalf("ExecStart ends on --config with no path: %q", execStart)
			}
			return fields[i+1]
		case strings.HasPrefix(f, "--config="):
			return strings.TrimPrefix(f, "--config=")
		}
	}
	t.Fatalf("ExecStart names no --config path: %q", execStart)
	return ""
}

// TestUnitSandboxDeclaresThePolicyDirectoryWritable is the #577 guard: the config
// directory the unit's own ExecStart names must be declared writable whenever the unit
// sandboxes the filesystem, or the daemon's web write paths fail with EROFS inside the
// unit's namespace while every host-side probe reports health.
func TestUnitSandboxDeclaresThePolicyDirectoryWritable(t *testing.T) {
	unit := readRepoFile(t, "deploy/plock.service")
	directives := unitServiceDirectives(t, unit)

	protect := strings.Join(directives["ProtectSystem"], " ")
	if protect != "strict" && protect != "full" {
		// Both sandboxed values leave /etc read-only (full: /usr, /boot and /etc;
		// strict: everything but /dev, /proc, /sys and the declared directories), so
		// the invariant binds for either. Anything else -- no, or a value systemd
		// would refuse -- leaves the tree writable and the question moot; say so
		// rather than pass silently, so a removed line is visible in the output.
		t.Skipf("ProtectSystem is %q, not a sandboxed value: the write-path invariant is moot", protect)
	}

	exec := strings.Join(directives["ExecStart"], " ")
	cfgPath := configPathFromExecStart(t, exec)
	if !filepath.IsAbs(cfgPath) {
		t.Fatalf("the --config path in ExecStart is not absolute: %q", cfgPath)
	}
	configDir := filepath.Dir(cfgPath)

	// The writable set: the explicit carve-outs plus the directories systemd itself
	// creates and mounts writable. StateDirectory and friends are relative names
	// resolved under their /var/lib, /var/log, /var/cache and /run roots; the raw
	// name is not a path and does not go in the set.
	writable := map[string]bool{}
	for _, p := range directives["ReadWritePaths"] {
		for _, f := range strings.Fields(p) {
			writable[f] = true
		}
	}
	addRooted := func(paths []string, root string) {
		for _, p := range paths {
			for _, f := range strings.Fields(p) {
				writable[filepath.Join(root, f)] = true
			}
		}
	}
	addRooted(directives["StateDirectory"], "/var/lib")
	addRooted(directives["LogsDirectory"], "/var/log")
	addRooted(directives["CacheDirectory"], "/var/cache")
	addRooted(directives["RuntimeDirectory"], "/run")
	if len(writable) == 0 {
		t.Fatal("the unit declares no writable path at all under a sandboxed ProtectSystem: every write in the daemon would fail")
	}

	// Covered means the directory itself or one of its parents is declared: systemd
	// makes a declared path and everything under it writable, and Save's temporary file
	// lands in the config directory itself. A declared path UNDER the config directory
	// does not cover it -- a read-only parent still refuses the rename.
	for w := range writable {
		if configDir == w || strings.HasPrefix(configDir, w+"/") {
			return
		}
	}
	t.Errorf("ProtectSystem=%s but the config directory %s is not declared writable: the daemon's web write paths "+
		"(config.Save's temporary file and rename) would fail with EROFS inside the unit's namespace (#577). "+
		"Declared writable: %v. Fix: add ReadWritePaths=%s to [Service], or move the document under a declared directory.",
		protect, configDir, sortedKeys(writable), configDir)
}

// sortedKeys keeps the failure message's list stable: a map range order would make the
// same defect print a different set of paths on every run.
func sortedKeys(m map[string]bool) []string {
	keys := make([]string, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	return keys
}
