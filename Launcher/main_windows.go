package main

import (
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"syscall"
	"time"
	"unsafe"
)

var user = syscall.NewLazyDLL("user32.dll")
var kernel = syscall.NewLazyDLL("kernel32.dll")
var gdi = syscall.NewLazyDLL("gdi32.dll")
var create = user.NewProc("CreateWindowExW")
var box = user.NewProc("MessageBoxW")
var peek = user.NewProc("PeekMessageW")
var translate = user.NewProc("TranslateMessage")
var dispatch = user.NewProc("DispatchMessageW")
var valid = user.NewProc("IsWindow")
var metrics = user.NewProc("GetSystemMetrics")
var newFont = gdi.NewProc("CreateFontW")
var addMutex = kernel.NewProc("CreateMutexW")

func notice(msg string) {
	box.Call(0, uintptr(unsafe.Pointer(str(msg))), uintptr(unsafe.Pointer(str("Meridian  /  Outrun 2"))), 0x10)
}

func runGame(exe, pck string) error {
	dev, e := os.OpenFile(os.DevNull, os.O_RDWR, 0)
	if e != nil {
		return e
	}
	defer dev.Close()
	p, e := os.StartProcess(exe, []string{exe, "--main-pack", pck}, &os.ProcAttr{Dir: filepath.Dir(exe), Files: []*os.File{dev, dev, dev}})
	if e != nil {
		return e
	}
	done := make(chan bool, 1)
	go func() { s, e := p.Wait(); done <- e == nil && s.Success() }()
	select {
	case ok := <-done:
		if !ok {
			return errors.New("game stopped during startup")
		}
	case <-time.After(3 * time.Second):
	}
	return nil
}

type state struct {
	title   string
	percent int
}

func main() {
	runtime.LockOSThread()
	mutex, _, err := addMutex.Call(0, 1, uintptr(unsafe.Pointer(str("Local\\Daronely.Meridian.Update.v1"))))
	if err == syscall.ERROR_ALREADY_EXISTS {
		return
	}
	if mutex == 0 {
		notice(err.Error())
		return
	}
	dir, err := os.UserCacheDir()
	if err != nil {
		notice(err.Error())
		return
	}
	self, err := os.Executable()
	if err != nil {
		notice(err.Error())
		return
	}
	user.NewProc("SetProcessDPIAware").Call()
	hwnd := openWindow()
	if hwnd == 0 {
		notice("Could not open Meridian Launcher.")
		return
	}
	changes := make(chan state, 128)
	finished := make(chan error, 1)
	last := state{}
	l := launcher{filepath.Join(dir, "Daronely", "Meridian"), filepath.Dir(self), fetch, func(s string, n int) {
		update := state{s, n}
		if update != last {
			changes <- update
			last = update
		}
	}, runGame}
	go func() { finished <- l.start() }()
	for {
		var msg [8]uintptr
		ptr := unsafe.Pointer(&msg[0])
		for {
			more, _, _ := peek.Call(uintptr(ptr), 0, 0, 0, 1)
			if more == 0 {
				break
			}
			translate.Call(uintptr(ptr))
			dispatch.Call(uintptr(ptr))
		}
		if ok, _, _ := valid.Call(hwnd); ok == 0 {
			return
		}
		select {
		case e := <-finished:
			if e != nil {
				notice("Meridian could not start. Check your connection and free space, or extract the full offline ZIP and open Meridian.exe.\n\n" + e.Error())
			}
			return
		case s := <-changes:
			current = s
			invalidate.Call(hwnd, 0, 0)
		case <-time.After(25 * time.Millisecond):
		}
	}
}
