package main

import (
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
var current = state{"Checking GitHub for updates", -1}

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

func windowProc(hwnd, msg, w, l uintptr) uintptr {
	if msg != 15 {
		ret, _, _ := defWindow.Call(hwnd, msg, w, l)
		return ret
	}
	var paint [12]uintptr
	dc, _, _ := begin.Call(hwnd, uintptr(unsafe.Pointer(&paint[0])))
	defer finish.Call(hwnd, uintptr(unsafe.Pointer(&paint[0])))
	gdi.NewProc("SetBkMode").Call(dc, 1)
	const orange = 0x3569ff
	const white = 0xfaffff
	const muted = 0xc4b5a6
	paintRect(dc, 0, 0, 500, 240, 0x201811)
	paintRect(dc, 0, 0, 6, 240, orange)
	paintText(dc, 27, 17, 31, 800, orange, "02")
	paintText(dc, 79, 20, 25, 700, white, "M E R I D I A N")
	paintText(dc, 353, 24, 16, 600, muted, "WINDOWS 64")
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
	paintText(dc, 29, 132, 15, 400, muted, "Updates are automatic. Your settings stay on this PC.")
	return 0
}

func openWindow() uintptr {
	width, _, _ := metrics.Call(0)
	height, _, _ := metrics.Call(1)
	mod, _, _ := kernel.NewProc("GetModuleHandleW").Call(0)
	cursor, _, _ := user.NewProc("LoadCursorW").Call(0, 32512)
	cls := windowClass{proc: syscall.NewCallback(windowProc), instance: mod, cursor: cursor, name: str("MeridianDownloadWindow")}
	class, _, _ := user.NewProc("RegisterClassW").Call(uintptr(unsafe.Pointer(&cls)))
	if class == 0 {
		return 0
	}
	h, _, _ := create.Call(0, class, uintptr(unsafe.Pointer(str("Outrun 2   /   Windows x64"))), 0x10ca0000, (width-478)/2, (height-218)/2, 478, 218, 0, 0, mod, 0)
	return h
}
