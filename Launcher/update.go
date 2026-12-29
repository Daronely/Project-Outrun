package main

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	_ "embed"
	"encoding/hex"
	"errors"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

//go:embed baseline.txt
var baseline []byte

const feed = "meridian-data/stable.txt"
const maxManifest = 1024
const maxFile = 512 << 20

type object struct {
	hash            string
	size, zipped    int64
	zipHash, suffix string
}
type release struct {
	version string
	number  int64
	commit  string
	parts   [2]object
	raw     []byte
}
type transfer func(path string, out io.Writer, limit int64) error
type launcher struct {
	root, bundle string
	get          transfer
	status       func(string, int)
	run          func(string, string) error
}

func validHash(s string, n int) bool {
	if len(s) != n || strings.ToLower(s) != s {
		return false
	}
	_, err := hex.DecodeString(s)
	return err == nil
}

func parse(b []byte) (r release, ok bool) {
	f := strings.Fields(string(b))
	if len(b) > maxManifest || len(f) != 11 || f[0] != "meridian-1" || !validHash(f[10], 40) {
		return
	}
	nums := strings.Split(f[1], ".")
	if len(nums) != 3 {
		return
	}
	for _, n := range nums {
		v, err := strconv.ParseUint(n, 10, 16)
		if err != nil || strconv.FormatUint(v, 10) != n {
			return
		}
		r.number = r.number*65536 + int64(v)
	}
	for i, suffix := range []string{".exe", ".pck"} {
		j := 2 + i*4
		length, e := strconv.ParseInt(f[j+1], 10, 64)
		z, e2 := strconv.ParseInt(f[j+2], 10, 64)
		if e != nil || e2 != nil || length <= 0 || length > maxFile || z <= 0 || z > maxFile || !validHash(f[j], 64) || !validHash(f[j+3], 64) {
			return
		}
		r.parts[i] = object{f[j], length, z, f[j+3], suffix}
	}
	r.raw = b
	r.version = f[1]
	r.commit = f[10]
	return r, true
}

func readRelease(path string) (release, bool) {
	file, e := os.Open(path)
	if e != nil {
		return release{}, false
	}
	defer file.Close()
	raw, e := io.ReadAll(io.LimitReader(file, maxManifest+1))
	if e != nil {
		return release{}, false
	}
	return parse(raw)
}

func verified(path, hash string, n int64) bool {
	f, e := os.Open(path)
	if e != nil {
		return false
	}
	defer f.Close()
	h := sha256.New()
	size, e := io.Copy(h, io.LimitReader(f, n+1))
	return e == nil && size == n && hex.EncodeToString(h.Sum(nil)) == hash
}

// Stage on the destination volume. An interrupted write cannot replace the last usable file.
func atomicWrite(path string, fill func(*os.File) error) error {
	f, err := os.CreateTemp(filepath.Dir(path), ".stage-*")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	err = fill(f)
	if err == nil {
		err = f.Sync()
	}
	if e := f.Close(); err == nil {
		err = e
	}
	if err != nil {
		return err
	}
	return os.Rename(f.Name(), path)
}

var corrupt = errors.New("package integrity check failed")

func unpack(path, dest string, p object) error {
	if !verified(path, p.zipHash, p.zipped) {
		return corrupt
	}
	f, err := os.Open(path)
	if err != nil {
		return err
	}
	defer f.Close()
	z, err := gzip.NewReader(f)
	if err != nil {
		return err
	}
	defer z.Close()
	return atomicWrite(dest, func(out *os.File) error {
		h := sha256.New()
		n, e := io.Copy(io.MultiWriter(out, h), io.LimitReader(z, p.size+1))
		if e != nil {
			return e
		}
		if n != p.size || hex.EncodeToString(h.Sum(nil)) != p.hash {
			return corrupt
		}
		return nil
	})
}

type progress struct {
	l           *launcher
	desc        string
	done, total int64
	out         io.Writer
}

func (p *progress) Write(data []byte) (int, error) {
	if int64(len(data)) > p.total-p.done {
		return 0, corrupt
	}
	n, e := p.out.Write(data)
	p.done += int64(n)
	p.l.status(p.desc, int(p.done*100/p.total))
	return n, e
}

func (l *launcher) prepare(r release, allowNet bool) ([2]string, error) {
	var files [2]string
	for i, p := range r.parts {
		name := p.hash + ".gz"
		dst := filepath.Join(l.root, p.hash+p.suffix)
		files[i] = dst
		if verified(dst, p.hash, p.size) {
			continue
		}
		desc := []string{"engine", "game data"}[i]
		local := filepath.Join(l.bundle, "payload", name)
		if verified(local, p.zipHash, p.zipped) {
			l.status("Installing "+desc, -1)
			if e := unpack(local, dst, p); e != nil {
				return files, e
			}
			continue
		}
		if !allowNet {
			return files, errors.New("missing offline package")
		}
		download := filepath.Join(l.root, name)
		if !verified(download, p.zipHash, p.zipped) {
			label := "Downloading " + desc + "   /   " + r.version
			l.status(label, 0)
			e := atomicWrite(download, func(f *os.File) error {
				w := &progress{l, label, 0, p.zipped, f}
				if err := l.get(r.commit+"/"+name, w, p.zipped); err != nil {
					return err
				}
				if w.done != p.zipped {
					return corrupt
				}
				return nil
			})
			if e != nil {
				return files, e
			}
		}
		l.status("Verifying "+desc, -1)
		e := unpack(download, dst, p)
		os.Remove(download)
		if e != nil {
			return files, e
		}
	}
	return files, nil
}

func (l *launcher) start() error {
	if err := os.MkdirAll(l.root, 0700); err != nil {
		return err
	}
	// This directory is private to the launcher. The Windows mutex serializes updates.
	items, _ := os.ReadDir(l.root)
	for _, item := range items {
		if !item.IsDir() && strings.HasPrefix(item.Name(), ".stage-") {
			os.Remove(filepath.Join(l.root, item.Name()))
		}
	}
	path := filepath.Join(l.root, "active.txt")
	active, have := readRelease(path)
	base, ok := parse(baseline)
	if !ok {
		return corrupt
	}
	floor := base.number
	if have && active.number > floor {
		floor = active.number
	}
	l.status("Checking GitHub for updates", -1)
	var feedData bytes.Buffer
	err := l.get(feed, &feedData, maxManifest)
	online, available := parse(feedData.Bytes())
	candidates := []release{}
	if err == nil && available && online.number >= floor && (!have || online.number != active.number || bytes.Equal(online.raw, active.raw)) {
		candidates = append(candidates, online)
	}
	if have && active.number >= base.number {
		candidates = append(candidates, active)
	}
	previous, exists := readRelease(filepath.Join(l.root, "previous.txt"))
	if exists && have && previous.number < active.number && previous.number >= base.number {
		candidates = append(candidates, previous)
	}
	candidates = append(candidates, base)
	attempted := map[int64]bool{}
	for _, r := range candidates {
		if attempted[r.number] {
			continue
		}
		attempted[r.number] = true
		l.status("Checking local files   /   "+r.version, -1)
		files, e := l.prepare(r, !have || r.number >= floor && err == nil)
		if e != nil {
			err = e
			continue
		}
		l.status("Starting Meridian   /   "+r.version, 100)
		if e = l.run(files[0], files[1]); e != nil {
			err = e
			continue
		}
		if !have || r.number > active.number {
			if have {
				if e = save(filepath.Join(l.root, "previous.txt"), active.raw); e != nil {
					return nil
				}
			}
			if save(path, r.raw) == nil {
				l.prune(r, active)
			}
		}
		return nil
	}
	if err == nil {
		return corrupt
	}
	return err
}
func save(path string, b []byte) error {
	return atomicWrite(path, func(f *os.File) error { _, e := f.Write(b); return e })
}

func (l *launcher) prune(current, previous release) {
	keep := map[string]bool{}
	for _, r := range []release{current, previous} {
		for _, p := range r.parts {
			keep[p.hash+p.suffix] = true
		}
	}
	items, _ := os.ReadDir(l.root)
	for _, entry := range items {
		name := entry.Name()
		ext := filepath.Ext(name)
		if !entry.IsDir() && !keep[name] && (ext == ".exe" || ext == ".pck") && validHash(strings.TrimSuffix(name, ext), 64) {
			os.Remove(filepath.Join(l.root, name))
		}
	}
}
