package main

import (
	"errors"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestLauncherUpgrade(t *testing.T) {
	previousVersion := launcherVersion
	launcherVersion = "2.4.0"
	t.Cleanup(func() { launcherVersion = previousVersion })
	dir := t.TempDir()
	self := filepath.Join(dir, "Meridian.exe")
	old := []byte("MZold")
	next := []byte("MZnew")
	if e := os.WriteFile(self, old, 0600); e != nil {
		t.Fatal(e)
	}
	commit := strings.Repeat("b", 40)
	feed := "launcher-1 2.5.0 " + commit + " " + digest(next) + " 5"
	payload := next
	get := func(path string, w io.Writer, n int64) error {
		switch path {
		case launcherFeed:
			_, _ = io.WriteString(w, feed)
		case commit + "/Meridian.exe":
			_, _ = w.Write(payload)
		default:
			t.Fatal(path)
		}
		return nil
	}
	u, ok := newerLauncher(get)
	if !ok {
		t.Fatal("missing update")
	}
	feed = strings.Replace(feed, "2.5.0", "2.2.0", 1)
	if _, ok = newerLauncher(get); ok {
		t.Fatal("downgrade")
	}
	payload = old
	if _, e := u.stage(self, get); e == nil {
		t.Fatal("bad digest")
	}
	payload = next
	file, e := u.stage(self, get)
	if e != nil {
		t.Fatal(e)
	}
	run := func(string) error { return errors.New("startup") }
	if replaceLauncher(file, "../bad.exe", digest(old), u.hash, run) != corrupt {
		t.Fatal("invalid destination")
	}
	if replaceLauncher(file, "Meridian.exe", digest(old), u.hash, run) == nil || !verified(self, digest(old), 5) {
		t.Fatal("rollback")
	}
	if replaceLauncher(file, "Meridian.exe", digest(old), u.hash, func(string) error { return nil }) != nil || !verified(self, u.hash, 5) {
		t.Fatal("install")
	}
}
