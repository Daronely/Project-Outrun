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

func (settings preferences) runGame(exe, pck string) error {
	dev, e := os.OpenFile(os.DevNull, os.O_RDWR, 0)
	if e != nil {
		return e
	}
	defer dev.Close()
	p, e := os.StartProcess(exe, settings.args(exe, pck), &os.ProcAttr{Dir: filepath.Dir(exe), Files: []*os.File{dev, dev, dev}})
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
	version string
}

func userMutex() (uintptr, uintptr, error) {
	return addMutex.Call(0, 0, uintptr(unsafe.Pointer(str("Local\\Daronely.Meridian.Update.v1"))))
}

func main() {
	runtime.LockOSThread()
	self, err := os.Executable()
	if err != nil {
		notice(err.Error())
		return
	}
	if updateMode(self) {
		return
	}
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
	user.NewProc("SetProcessDPIAware").Call()
	settingsPath = filepath.Join(dir, "Daronely", "Meridian", "launcher.json")
	prefs = loadPreferences(settingsPath)
	hwnd := openWindow()
	if hwnd == 0 {
		notice("Could not open Meridian Launcher.")
		return
	}
	changes := make(chan state, 128)
	finished := make(chan error, 1)
	last := state{}
	l := launcher{filepath.Join(dir, "Daronely", "Meridian"), filepath.Dir(self), fetch, func(s string, n int) {
		update := state{title: s, percent: n}
		if update != last {
			changes <- update
			last = update
		}
	}, func(exe, pack, v string) error {
		changes <- state{"Ready   /   " + v, 100, v}
		opts := <-play
		return opts.runGame(exe, pack)
	}}
	go func() {
		if offerUpgrade(hwnd, self, changes) {
			finished <- nil
			return
		}
		finished <- l.start()
	}()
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
				message := "Meridian could not start. Check your connection and disk space or extract the full offline ZIP. Choose Retry to check the files again.\n\n" + e.Error()
				answer, _, _ := box.Call(hwnd, uintptr(unsafe.Pointer(str(message))), uintptr(unsafe.Pointer(str("Meridian  /  Startup"))), 0x15)
				if answer == 4 {
					last = state{}
					ready = false
					current = state{title: "Checking files again", percent: -1}
					invalidate.Call(hwnd, 0, 0)
					go func() { finished <- l.start() }()
					continue
				}
			}
			return
		case s := <-changes:
			current = s
			version = s.version
			ready = version != ""
			invalidate.Call(hwnd, 0, 0)
		case <-time.After(25 * time.Millisecond):
		}
	}
}
