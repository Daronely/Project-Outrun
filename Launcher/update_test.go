package main

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestStrictFeed(t *testing.T) {
	if _, ok := parse(baseline); !ok {
		t.Fatal("baseline")
	}
	fields := strings.Fields(string(baseline))
	for i, value := range map[int]string{0: "other", 1: "1.2.x", 2: "../engine", 3: "0", 4: "-1", 5: "invalid", 6: "../file", 7: "999999999", 8: "", 9: "-", 10: "https://another.invalid"} {
		parts := append([]string{}, fields...)
		parts[i] = value
		if _, ok := parse([]byte(strings.Join(parts, " "))); ok {
			t.Fatal(i)
		}
	}
}

type fixture struct {
	launcher
	payload          map[string][]byte
	latest           []byte
	online           bool
	checks, requests int
	started          []string
	reject           string
}

func (f *fixture) publish(version, engine, data string) {
	var b strings.Builder
	fmt.Fprintf(&b, "meridian-1 %s", version)
	for _, raw := range []string{engine, data} {
		var buf bytes.Buffer
		z := gzip.NewWriter(&buf)
		z.Write([]byte(raw))
		z.Close()
		sum := fmt.Sprintf("%x", sha256.Sum256([]byte(raw)))
		fmt.Fprintf(&b, " %s %d %d %x", sum, len(raw), buf.Len(), sha256.Sum256(buf.Bytes()))
		f.payload[sum+".gz"] = buf.Bytes()
	}
	f.latest = []byte(b.String() + " " + strings.Repeat("a", 40))
}
func setup(t *testing.T) *fixture {
	t.Helper()
	f := &fixture{online: true, payload: map[string][]byte{}}
	f.root = t.TempDir()
	f.bundle = t.TempDir()
	f.status = func(string, int) {}
	f.get = func(path string, w io.Writer, limit int64) error {
		body := f.latest
		if path == feed {
			f.checks++
		} else {
			f.requests++
			body = f.payload[filepath.Base(path)]
		}
		if !f.online {
			return errors.New("offline")
		}
		_, err := w.Write(body)
		return err
	}
	f.run = func(exe, pck, version string) error {
		a, _ := os.ReadFile(exe)
		b, _ := os.ReadFile(pck)
		f.started = append(f.started, string(a)+"/"+string(b))
		if string(b) == f.reject {
			return errors.New("startup error")
		}
		return nil
	}
	f.publish("2.1.0", "engine", "original")
	old := baseline
	baseline = f.latest
	t.Cleanup(func() { baseline = old })
	return f
}
func (f *fixture) launch(t *testing.T, expected string, requests int) {
	t.Helper()
	before := f.checks
	f.requests = 0
	if err := f.start(); err != nil {
		t.Fatal(err)
	}
	if f.checks != before+1 || f.requests != requests || f.started[len(f.started)-1] != expected {
		t.Fatalf("checks=%d transfers=%d starts=%v", f.checks, f.requests, f.started)
	}
}
func TestInstallAndUpdates(t *testing.T) {
	f := setup(t)
	f.launch(t, "engine/original", 2)
	f.launch(t, "engine/original", 0)
	f.publish("2.2.0", "engine", "new")
	f.launch(t, "engine/new", 1)
	f.publish("2.10.0", "engine2", "new")
	f.launch(t, "engine2/new", 1)
	f.publish("2.3.0", "old", "stale")
	f.launch(t, "engine2/new", 0)
	f.online = false
	f.launch(t, "engine2/new", 0)
}
func TestOfflineBundle(t *testing.T) {
	f := setup(t)
	f.online = false
	d := filepath.Join(f.bundle, "payload")
	os.Mkdir(d, 0700)
	for n, p := range f.payload {
		os.WriteFile(filepath.Join(d, n), p, 0600)
	}
	f.launch(t, "engine/original", 0)
}
func TestBadUpdates(t *testing.T) {
	for _, kind := range []string{"truncated", "corrupt", "invalid", "launch failure"} {
		t.Run(kind, func(t *testing.T) {
			f := setup(t)
			f.launch(t, "engine/original", 2)
			f.publish("2.1.1", "engine", "bad")
			r, _ := parse(f.latest)
			key := r.parts[1].hash + ".gz"
			count := 1
			switch kind {
			case "truncated":
				f.payload[key] = f.payload[key][:4]
			case "corrupt":
				f.payload[key][3] ^= 1
			case "invalid":
				f.latest = []byte("<html>")
				count = 0
			case "launch failure":
				f.reject = "bad"
			}
			f.launch(t, "engine/original", count)
			active, _ := readRelease(filepath.Join(f.root, "active.txt"))
			if active.version != "2.1.0" {
				t.Fatal("lost working version")
			}
		})
	}
}
func TestRepair(t *testing.T) {
	f := setup(t)
	f.launch(t, "engine/original", 2)
	r, _ := parse(baseline)
	os.WriteFile(filepath.Join(f.root, r.parts[1].hash+".pck"), []byte("broken"), 0600)
	f.launch(t, "engine/original", 1)
}
func TestAtomicFailure(t *testing.T) {
	path := filepath.Join(t.TempDir(), "state")
	save(path, []byte("old"))
	atomicWrite(path, func(w *os.File) error { w.WriteString("partial"); return io.ErrUnexpectedEOF })
	data, _ := os.ReadFile(path)
	if string(data) != "old" {
		t.Fatal("lost old data")
	}
}
