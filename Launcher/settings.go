package main

import (
	"encoding/json"
	"os"
	"strconv"
)

type preferences struct {
	Mode, Size, View, Follow int
}

var modes = []string{"Windowed", "Fullscreen", "Maximized"}
var sizes = []string{"1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"}
var views = []string{"Chase", "Cockpit"}
var responses = []string{"Smooth", "Balanced", "Sport"}

func loadPreferences(path string) preferences {
	var p preferences
	b, err := os.ReadFile(path)
	if err != nil || json.Unmarshal(b, &p) != nil || p.Mode < 0 || p.Mode >= len(modes) || p.Size < 0 || p.Size >= len(sizes) || p.View < 0 || p.View >= len(views) || p.Follow < 0 || p.Follow >= len(responses) {
		return preferences{2, 0, 0, 1}
	}
	return p
}
func (p preferences) args(exe, pack string) []string {
	a := []string{exe, "--main-pack", pack}
	switch p.Mode {
	case 0:
		a = append(a, "--windowed", "--resolution", sizes[p.Size])
	case 1:
		a = append(a, "--fullscreen")
	case 2:
		a = append(a, "--maximized")
	}
	a = append(a, "--", "self-update", "follow="+strconv.Itoa(p.Follow))
	if p.View == 1 {
		a = append(a, "view=cabin")
	}
	return a
}
