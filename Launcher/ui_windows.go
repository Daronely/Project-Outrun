package main

import (
	"encoding/json"
	"strconv"
	"syscall"
	"unsafe"
)

var defWindow = user.NewProc("DefWindowProcW")
var invalidate = user.NewProc("InvalidateRect")
var begin = user.NewProc("BeginPaint")
var finish = user.NewProc("EndPaint")
var fill = user.NewProc("FillRect")
var makeBrush = gdi.NewProc("CreateSolidBrush")
var selectObject = gdi.NewProc("SelectObject")
var removeObject = gdi.NewProc("DeleteObject")
var textColor = gdi.NewProc("SetTextColor")
var textOut = gdi.NewProc("TextOutW")
var current = state{title: "Checking GitHub for updates", percent: -1}

type rect struct{ x, y, right, bottom int32 }
type windowClass struct {
	style                              uint32
	proc                               uintptr
	clsExtra, winExtra                 int32
	instance, icon, cursor, background uintptr
	menu, name                         *uint16
}

func paintRect(dc uintptr, x, y, w, h int32, color uintptr) {
	r := rect{x, y, x + w, y + h}
	brush, _, _ := makeBrush.Call(color)
	fill.Call(dc, uintptr(unsafe.Pointer(&r)), brush)
	removeObject.Call(brush)
}
func paintText(dc, x, y, px, weight, color uintptr, t string) {
	font, _, _ := newFont.Call(px, 0, 0, 0, weight, 0, 0, 0, 1, 0, 0, 5, 0, uintptr(unsafe.Pointer(str("Segoe UI"))))
	old, _, _ := selectObject.Call(dc, font)
	textColor.Call(dc, color)
	data, _ := syscall.UTF16FromString(t)
	textOut.Call(dc, x, y, uintptr(unsafe.Pointer(&data[0])), uintptr(len(data)-1))
	selectObject.Call(dc, old)
	removeObject.Call(font)
}

var prefs preferences
var settingsPath, version string
var ready, editing bool
var play = make(chan preferences, 1)
var focus int

func action(hwnd uintptr, i, delta int) {
	if editing {
		switch i {
		case 0:
			prefs.Mode = (prefs.Mode + delta + len(modes)) % len(modes)
		case 1:
			prefs.Size = (prefs.Size + delta + len(sizes)) % len(sizes)
			prefs.Mode = 0
		case 2:
			prefs.View = 1 - prefs.View
		case 3:
			prefs.Follow = (prefs.Follow + delta + len(responses)) % len(responses)
		case 4:
			data, _ := json.Marshal(prefs)
			if save(settingsPath, data) != nil {
				notice("Could not save your settings. They will apply for this launch only.")
			}
			editing = false
			focus = 0
		}
	} else if i == 1 {
		editing = true
		focus = 0
	} else if i == 0 && ready {
		ready = false
		current.title = "Starting Meridian   /   " + version
		play <- prefs
	}
	invalidate.Call(hwnd, 0, 0)
}

func windowProc(hwnd, msg, w, l uintptr) uintptr {
	if msg == 0x201 {
		x, y := int(l&65535)*100/scale, int(l>>16&65535)*100/scale
		if editing {
			if x >= 30 && x < 430 && y >= 70 && y < 320 && (y-70)%50 < 42 {
				focus = (y - 70) / 50
				action(hwnd, focus, 1)
			}
		} else if y >= 206 && y < 262 {
			if x >= 30 && x < 218 {
				focus = 0
				action(hwnd, 0, 1)
			}
			if x >= 240 && x < 430 {
				focus = 1
				action(hwnd, 1, 1)
			}
		}
		return 0
	}
	if msg == 256 {
		count := 2
		if editing {
			count = 5
		}
		switch w {
		case 9, 40:
			focus = (focus + 1) % count
		case 38:
			focus = (focus + count - 1) % count
		case 37, 39:
			if editing {
				action(hwnd, focus, int(w)-38)
			} else {
				focus = 1 - focus
			}
		case 13, 32:
			if l&(1<<30) == 0 {
				action(hwnd, focus, 1)
			}
		case 27:
			if editing {
				action(hwnd, 4, 1)
			}
		}
		invalidate.Call(hwnd, 0, 0)
		return 0
	}
	if msg != 15 {
		ret, _, _ := defWindow.Call(hwnd, msg, w, l)
		return ret
	}
	var paint [12]uintptr
	dc, _, _ := begin.Call(hwnd, uintptr(unsafe.Pointer(&paint[0])))
	defer finish.Call(hwnd, uintptr(unsafe.Pointer(&paint[0])))
	gdi.NewProc("SetMapMode").Call(dc, 8)
	gdi.NewProc("SetWindowExtEx").Call(dc, 100, 100, 0)
	gdi.NewProc("SetViewportExtEx").Call(dc, uintptr(scale), uintptr(scale), 0)
	gdi.NewProc("SetBkMode").Call(dc, 1)
	const orange = 0x3569ff
	const white = 0xfaffff
	const muted = 0xc4b5a6
	paintRect(dc, 0, 0, 810, 410, 0x201811)
	hero(dc)
	paintRect(dc, 468, 0, 3, 400, orange)
	paintRect(dc, 0, 0, 6, 400, orange)
	paintText(dc, 27, 17, 31, 800, orange, "02")
	paintText(dc, 79, 20, 25, 700, white, "M E R I D I A N")
	paintText(dc, 353, 24, 16, 600, muted, "v"+launcherVersion)
	if editing {
		labels := []string{"Display", "Window size", "Start view", "Camera follow", "Save & back"}
		values := []string{modes[prefs.Mode], sizes[prefs.Size], views[prefs.View], responses[prefs.Follow], ""}
		for i, t := range labels {
			y := 70 + i*50
			paintRect(dc, 30, int32(y), 400, 42, 0x382c22)
			if focus == i {
				paintRect(dc, 30, int32(y), 5, 42, orange)
			}
			paintText(dc, 46, uintptr(y+10), 18, 600, white, t)
			paintText(dc, 280, uintptr(y+10), 18, 600, orange, values[i])
		}
		paintText(dc, 29, 326, 15, 400, muted, "Click to cycle   /   Arrow keys to adjust   /   Esc to save")
		return 0
	}
	paintText(dc, 29, 69, 20, 500, white, current.title)
	pct := current.percent
	if pct >= 0 {
		paintText(dc, 380, 68, 21, 700, orange, strconv.Itoa(pct)+"%")
	}
	for i := 0; i < 40; i++ {
		col := uintptr(0x50463a)
		if i*100 < pct*40 {
			col = orange
		}
		paintRect(dc, int32(30+i*10), 103, 8, 7, col)
	}
	mode := modes[prefs.Mode]
	if prefs.Mode == 0 {
		mode += " " + sizes[prefs.Size]
	}
	paintText(dc, 29, 126, 14, 700, orange, "DRIVER PROFILE")
	paintText(dc, 29, 152, 18, 500, muted, mode+"    /    "+views[prefs.View]+"    /    "+responses[prefs.Follow])
	bg := uintptr(0x382c22)
	label := "PLEASE WAIT"
	if ready {
		bg = orange
		label = "PLAY"
	}
	paintRect(dc, 30, 206, 188, 56, bg)
	paintRect(dc, 240, 206, 190, 56, 0x382c22)
	paintRect(dc, int32(30+210*focus), 267, 188, 3, white)
	paintText(dc, 68, 222, 21, 700, white, label)
	paintText(dc, 280, 222, 21, 700, white, "SETTINGS")
	paintText(dc, 29, 316, 16, 400, muted, "I   Ignition      V   View      C   Rear      M   Menu")
	return 0
}

func openWindow() uintptr {
	width, _, _ := metrics.Call(0)
	height, _, _ := metrics.Call(1)
	prepareHero()
	scale = min(int(width)*76/788, int(height)*73/364, 270)
	scale = max(60, scale)
	style := uintptr(0x10ca0000)
	frame := rect{0, 0, int32(788 * scale / 100), int32(364 * scale / 100)}
	user.NewProc("AdjustWindowRect").Call(uintptr(unsafe.Pointer(&frame)), style, 0)
	w, hgt := uintptr(frame.right-frame.x), uintptr(frame.bottom-frame.y)
	mod, _, _ := kernel.NewProc("GetModuleHandleW").Call(0)
	cursor, _, _ := user.NewProc("LoadCursorW").Call(0, 32512)
	icon, _, _ := user.NewProc("LoadIconW").Call(mod, 1)
	cls := windowClass{icon: icon, proc: syscall.NewCallback(windowProc), instance: mod, cursor: cursor, name: str("MeridianDownloadWindow")}
	class, _, _ := user.NewProc("RegisterClassW").Call(uintptr(unsafe.Pointer(&cls)))
	if class == 0 {
		return 0
	}
	h, _, _ := create.Call(0, class, uintptr(unsafe.Pointer(str("Meridian   /   Windows x64"))), style, (width-w)/2, (height-hgt)/2, w, hgt, 0, 0, mod, 0)
	return h
}
