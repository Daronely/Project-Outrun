package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

// Independent from the content pack. GitHub publishers control both channels.
var launcherVersion = "2.9.0"

const launcherFeed = "meridian-data/launcher.txt"
const maxLauncher = 16 << 20

type upgrade struct {
	version, commit, hash string
	size                  int64
}

func versionCode(s string) int64 {
	parts := strings.Split(s, ".")
	if len(parts) != 3 {
		return -1
	}
	var total int64
	for _, p := range parts {
		n, err := strconv.ParseUint(p, 10, 16)
		if err != nil || strconv.FormatUint(n, 10) != p {
			return -1
		}
		total = total*65536 + int64(n)
	}
	return total
}
func newerLauncher(get transfer) (upgrade, bool) {
	var b bytes.Buffer
	if get(launcherFeed, &b, maxManifest) != nil {
		return upgrade{}, false
	}
	f := strings.Fields(b.String())
	if len(f) != 5 || f[0] != "launcher-1" || versionCode(f[1]) <= versionCode(launcherVersion) || !validHash(f[2], 40) || !validHash(f[3], 64) {
		return upgrade{}, false
	}
	n, err := strconv.ParseInt(f[4], 10, 64)
	if err != nil || n < 2 || n > maxLauncher {
		return upgrade{}, false
	}
	return upgrade{f[1], f[2], f[3], n}, true
}
func digest(b []byte) string {
	sum := sha256.Sum256(b)
	return hex.EncodeToString(sum[:])
}
func (u upgrade) stage(self string, get transfer) (string, error) {
	var buf bytes.Buffer
	if err := get(u.commit+"/Meridian.exe", &buf, u.size); err != nil {
		return "", err
	}
	data := buf.Bytes()
	if int64(len(data)) != u.size || !bytes.HasPrefix(data, []byte("MZ")) || digest(data) != u.hash {
		return "", corrupt
	}
	dir, err := os.MkdirTemp(filepath.Dir(self), ".meridian-update-")
	if err != nil {
		return "", err
	}
	file := filepath.Join(dir, "Meridian.exe")
	if err = save(file, data); err != nil || !verified(file, u.hash, u.size) {
		os.Remove(file)
		os.Remove(dir)
		return "", corrupt
	}
	return file, nil
}

// The downloaded build runs from its sibling staging directory. Never accept a path
// from the network. Only replace the same launcher that approved this handoff.
func replaceLauncher(self, name, oldHash, newHash string, restart func(string) error) error {
	dir := filepath.Dir(self)
	if !strings.HasPrefix(filepath.Base(dir), ".meridian-update-") || !filepath.IsLocal(name) || filepath.Base(name) != name || !strings.EqualFold(filepath.Ext(name), ".exe") || !validHash(oldHash, 64) || !validHash(newHash, 64) {
		return corrupt
	}
	target := filepath.Join(filepath.Dir(dir), name)
	old, err := os.ReadFile(target)
	if err != nil || digest(old) != oldHash {
		return corrupt
	}
	data, err := os.ReadFile(self)
	if err != nil || digest(data) != newHash {
		return corrupt
	}
	// Wait for the original process to drop its Windows image lock.
	for i := 0; i < 80; i++ {
		if !verified(target, oldHash, int64(len(old))) {
			return corrupt
		}
		if err = save(target, data); err == nil {
			break
		}
		time.Sleep(125 * time.Millisecond)
	}
	if err != nil {
		return err
	}
	if verified(target, newHash, int64(len(data))) {
		if err = restart(target); err == nil {
			return nil
		}
	}
	if e := save(target, old); e != nil {
		return fmt.Errorf("restore failed: %w", e)
	}
	return fmt.Errorf("could not start new launcher, previous version restored")
}
