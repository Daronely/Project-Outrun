package main

import (
	"path/filepath"
	"strings"
	"testing"
)

func TestDisplayOptions(t *testing.T) {
	path := filepath.Join(t.TempDir(), "settings.json")
	for _, s := range []string{"{}", `{"Mode":0,"Size":3,"View":1,"Follow":2}`, `{"Mode":-1,"Size":8}`, "broken"} {
		if err := save(path, []byte(s)); err != nil {
			t.Fatal(err)
		}
		p := loadPreferences(path)
		a := strings.Join(p.args("game", "data"), " ")
		if p.View == 1 && a != "game --main-pack data --windowed --resolution 1920x1080 -- self-update follow=2 view=cabin" {
			t.Fatal(a)
		}
		if (s == "broken" || strings.Contains(s, "-1")) && p.Mode != 2 {
			t.Fatal(p)
		}
	}
}
