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
			if x >= 38 && x < 382 && y >= 108 && y < 398 && (y-108)%58 < 48 {
				focus = (y - 108) / 58
				action(hwnd, focus, 1)
			}
		} else if y >= 321 && y < 382 {
			if x >= 38 && x < 215 {
				focus = 0
				action(hwnd, 0, 1)
			}
			if x >= 229 && x < 385 {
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
	if msg == 20 {
		return 1
	} // WM_ERASEBKGND: WM_PAINT supplies a complete frame.
	if msg != 15 {
		ret, _, _ := defWindow.Call(hwnd, msg, w, l)
		return ret
	}
	var paint [12]uintptr
	screen, _, _ := begin.Call(hwnd, uintptr(unsafe.Pointer(&paint[0])))
	defer finish.Call(hwnd, uintptr(unsafe.Pointer(&paint[0])))
	var bounds rect
	user.NewProc("GetClientRect").Call(hwnd, uintptr(unsafe.Pointer(&bounds)))
	if bounds.right <= 0 || bounds.bottom <= 0 {
		return 0
	}
	dc, _, _ := gdi.NewProc("CreateCompatibleDC").Call(screen)
	bmp, _, _ := gdi.NewProc("CreateCompatibleBitmap").Call(screen, uintptr(bounds.right), uintptr(bounds.bottom))
	if dc != 0 && bmp != 0 {
		prev, _, _ := selectObject.Call(dc, bmp)
		defer func() {
			gdi.NewProc("SetMapMode").Call(dc, 1)
			gdi.NewProc("BitBlt").Call(screen, 0, 0, uintptr(bounds.right), uintptr(bounds.bottom), dc, 0, 0, 0xCC0020)
			selectObject.Call(dc, prev)
			removeObject.Call(bmp)
			gdi.NewProc("DeleteDC").Call(dc)
		}()
	} else {
		if dc != 0 {
			gdi.NewProc("DeleteDC").Call(dc)
		}
		if bmp != 0 {
			removeObject.Call(bmp)
		}
		dc = screen
	}
	gdi.NewProc("SetMapMode").Call(dc, 8)
	gdi.NewProc("SetWindowExtEx").Call(dc, 100, 100, 0)
	gdi.NewProc("SetViewportExtEx").Call(dc, uintptr(scale), uintptr(scale), 0)
	gdi.NewProc("SetBkMode").Call(dc, 1)
	const orange = 0x3569ff
	const white = 0xfaffff
	const muted = 0xc4b5a6
	paintRect(dc, 0, 0, 960, 495, 0x1d140d)
	hero(dc)
	for i := 0; i < 3; i++ {
		for j := 0; j < 14; j++ {
			paintRect(dc, int32(39+10*i+(13-j)/2), int32(36+j), 6, 1, orange)
		}
	}
	paintText(dc, 86, 33, 16, 700, white, "O U T R U N    /    0 2")
	paintText(dc, 826, 33, 16, 600, white, "V "+launcherVersion)
	if editing {
		paintRect(dc, 0, 68, 401, 344, 0x1d140d)
		paintText(dc, 39, 68, 25, 800, white, "DRIVING SETUP")
		labels := []string{"Display", "Window size", "Start view", "Camera follow", "SAVE  &  BACK"}
		values := []string{modes[prefs.Mode], sizes[prefs.Size], views[prefs.View], responses[prefs.Follow], ""}
		for i, t := range labels {
			y := 108 + i*58
			bg := uintptr(0x30251b)
			if focus == i {
				bg = 0x49382a
			}
			paintRect(dc, 38, int32(y), 344, 48, bg)
			if focus == i {
				paintRect(dc, 38, int32(y), 4, 48, orange)
			}
			paintText(dc, 56, uintptr(y+13), 18, 600, white, t)
			paintText(dc, 249, uintptr(y+13), 18, 600, orange, values[i])
		}
		paintText(dc, 38, 434, 15, 400, muted, "Click to cycle     /     Arrow keys to adjust     /     Esc to save")
		return 0
	}
	paintText(dc, 34, 93, 66, 900, white, "MERIDIAN")
	paintText(dc, 39, 163, 17, 700, orange, "C I T Y    P U R S U I T")
	paintText(dc, 39, 223, 19, 600, white, current.title)
	pct := current.percent
	if pct >= 0 {
		paintText(dc, 296, 224, 16, 600, muted, strconv.Itoa(pct)+"%")
	}
	paintRect(dc, 39, 254, 300, 3, 0x403629)
	if pct > 0 {
		paintRect(dc, 39, 254, int32(pct*3), 3, orange)
	}
	mode := modes[prefs.Mode]
	if prefs.Mode == 0 {
		mode = sizes[prefs.Size]
	}
	paintText(dc, 39, 273, 16, 400, muted, mode+"   /   "+views[prefs.View]+"   /   "+responses[prefs.Follow])
	bg := uintptr(0x403629)
	label := "WAIT"
	if ready {
		bg = orange
		label = "PLAY"
	}
	paintRect(dc, 38, 321, 177, 61, bg)
	paintRect(dc, 229, 321, 156, 61, 0x382c22)
	if focus == 0 {
		paintRect(dc, 38, 388, 177, 2, white)
	} else {
		paintRect(dc, 229, 388, 156, 2, white)
	}
	paintText(dc, 92, 336, 26, 800, white, label)
	paintText(dc, 261, 340, 19, 700, white, "SETTINGS")
	paintText(dc, 38, 434, 16, 500, muted, "I  Ignition    F  Walk    V  View    M  Map    R  Radio    Esc  Menu")
	paintText(dc, 712, 434, 15, 600, muted, "01    /    MERIDIAN    GT")
	return 0
}

func openWindow() uintptr {
	width, _, _ := metrics.Call(0)
	height, _, _ := metrics.Call(1)
	prepareHero()
	scale = min(int(width)*79/944, int(height)*76/480, 270)
	scale = max(60, scale)
	style := uintptr(0x10ca0000)
	frame := rect{0, 0, int32(944 * scale / 100), int32(480 * scale / 100)}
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
