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
		} else if y >= 394 && y < 454 {
			if x >= 526 && x < 716 {
				focus = 0
				action(hwnd, 0, 1)
			}
			if x >= 736 && x < 908 {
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
	const mint = 0xc3eb62
	const white = 0xfaffff
	const muted = 0xb9ab9d
	const night = 0x17100b
	paintRect(dc, 0, 0, 944, 480, night)
	hero(dc)
	for i := 0; i < 3; i++ {
		for j := 0; j < 20; j++ {
			paintRect(dc, int32(36+12*i+(20-j)/2), int32(29+j), 8, 1, mint)
		}
	}
	paintText(dc, 91, 29, 17, 700, white, "M E R I D I A N")
	paintText(dc, 794, 32, 14, 600, white, "BUILD    "+launcherVersion)
	if editing {
		paintRect(dc, 0, 66, 409, 414, night)
		paintText(dc, 38, 69, 26, 700, white, "Driving setup")
		labels := []string{"Display", "Resolution", "Start view", "Camera", "Save and return"}
		values := []string{modes[prefs.Mode], sizes[prefs.Size], views[prefs.View], responses[prefs.Follow], ""}
		for i, label := range labels {
			bg, fg, value := uintptr(0x2a2119), uintptr(white), uintptr(mint)
			if focus == i {
				bg, fg, value = mint, night, night
			}
			y := 108 + 58*i
			roundPanel(dc, 38, int32(y), 344, 48, 10, bg)
			paintText(dc, 56, uintptr(y+13), 19, 600, fg, label)
			paintText(dc, 248, uintptr(y+13), 17, 600, value, values[i])
		}
		paintText(dc, 38, 424, 15, 400, muted, "Click to change     /     Esc to save")
		return 0
	}
	paintText(dc, 38, 104, 16, 700, mint, "O U T R U N    /    0 2")
	paintText(dc, 32, 127, 72, 900, white, "City")
	paintText(dc, 32, 188, 72, 900, white, "Pursuit")
	mode := modes[prefs.Mode]
	if prefs.Mode == 0 {
		mode = sizes[prefs.Size]
	}
	paintText(dc, 39, 285, 18, 500, white, mode+"    /    "+views[prefs.View]+"    /    "+responses[prefs.Follow])
	paintRect(dc, 0, 366, 944, 114, night)
	paintRect(dc, 36, 366, 872, 1, 0x382f25)
	title := current.title
	if ready {
		title = "Ready to drive    /    " + version
	}
	paintText(dc, 37, 396, 20, 600, white, title)
	pct := min(100, max(0, current.percent))
	if current.percent >= 0 {
		paintText(dc, 437, 399, 16, 600, mint, strconv.Itoa(pct)+"%")
	}
	roundPanel(dc, 38, 435, 435, 6, 6, 0x3c3228)
	if pct > 0 {
		roundPanel(dc, 38, 435, int32(pct*435/100), 6, 6, mint)
	}
	bg, fg, label := uintptr(0x362b20), uintptr(muted), "Updating"
	if ready {
		bg, fg, label = mint, night, "Play"
	}
	roundPanel(dc, 526, 394, 190, 60, 14, bg)
	roundPanel(dc, 736, 394, 172, 60, 14, 0x32281e)
	if ready {
		paintText(dc, 596, 407, 27, 800, fg, label)
	} else {
		paintText(dc, 578, 412, 20, 600, fg, label)
	}
	paintText(dc, 783, 411, 21, 600, white, "Settings")
	if focus == 1 {
		paintRect(dc, 768, 459, 108, 2, mint)
	}
	return 0
}

func roundPanel(dc uintptr, x, y, w, h, r int32, color uintptr) {
	brush, _, _ := makeBrush.Call(color)
	old, _, _ := selectObject.Call(dc, brush)
	nullPen, _, _ := gdi.NewProc("GetStockObject").Call(8)
	prev, _, _ := selectObject.Call(dc, nullPen)
	gdi.NewProc("RoundRect").Call(dc, uintptr(x), uintptr(y), uintptr(x+w), uintptr(y+h), uintptr(r), uintptr(r))
	selectObject.Call(dc, prev)
	selectObject.Call(dc, old)
	removeObject.Call(brush)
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
