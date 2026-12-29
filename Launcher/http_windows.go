package main

import (
	"errors"
	"io"
	"os"
	"strings"
	"syscall"
	"unsafe"
)

func systemHTTP() *syscall.LazyDLL {
	var buf [32768]uint16
	n, _, _ := kernel.NewProc("GetSystemDirectoryW").Call(uintptr(unsafe.Pointer(&buf[0])), uintptr(len(buf)))
	if n == 0 || n >= uintptr(len(buf)) {
		panic("Missing Windows system directory")
	}
	return syscall.NewLazyDLL(syscall.UTF16ToString(buf[:]) + `\winhttp.dll`)
}

var winhttp = systemHTTP()
var openSession = winhttp.NewProc("WinHttpOpen")
var connect = winhttp.NewProc("WinHttpConnect")
var openRequest = winhttp.NewProc("WinHttpOpenRequest")
var setTimeouts = winhttp.NewProc("WinHttpSetTimeouts")
var option = winhttp.NewProc("WinHttpSetOption")
var send = winhttp.NewProc("WinHttpSendRequest")
var receive = winhttp.NewProc("WinHttpReceiveResponse")
var query = winhttp.NewProc("WinHttpQueryHeaders")
var read = winhttp.NewProc("WinHttpReadData")
var closeHandle = winhttp.NewProc("WinHttpCloseHandle")

const repo = "/Daronely/Project-Outrun/"

func str(s string) *uint16 { p, _ := syscall.UTF16PtrFromString(s); return p }

// WinHTTP uses the system trust store. No credentials, cross-host redirects or arbitrary URLs.
func fetch(path string, out io.Writer, limit int64) error {
	var proxy *uint16
	mode := uintptr(4)
	if v, ok := strings.CutPrefix(os.Getenv("HTTPS_PROXY"), "http://"); ok {
		v = strings.TrimSuffix(v, "/")
		if v != "" && !strings.ContainsAny(v, "@/?#;= \t\r\n") {
			mode = 3
			proxy = str(v)
		}
	}
	s, _, e := openSession.Call(uintptr(unsafe.Pointer(str("MeridianLauncher/1"))), mode, uintptr(unsafe.Pointer(proxy)), 0, 0)
	if s == 0 {
		return e
	}
	defer closeHandle.Call(s)
	timeout := uintptr(30000)
	if path == feed {
		timeout = 4500
	}
	if ok, _, e := setTimeouts.Call(s, 3000, 3500, timeout, timeout); ok == 0 {
		return e
	}
	c, _, e := connect.Call(s, uintptr(unsafe.Pointer(str("raw.githubusercontent.com"))), 443, 0)
	if c == 0 {
		return e
	}
	defer closeHandle.Call(c)
	r, _, e := openRequest.Call(c, uintptr(unsafe.Pointer(str("GET"))), uintptr(unsafe.Pointer(str(repo+path))), 0, 0, 0, 0x00800100)
	if r == 0 {
		return e
	}
	defer closeHandle.Call(r)
	disable := uint32(2 | 1)
	if ok, _, e := option.Call(r, 63, uintptr(unsafe.Pointer(&disable)), 4); ok == 0 {
		return e
	}
	if ok, _, e := send.Call(r, 0, 0, 0, 0, 0, 0); ok == 0 {
		return e
	}
	if ok, _, e := receive.Call(r, 0); ok == 0 {
		return e
	}
	var code uint32
	size := uint32(4)
	if ok, _, e := query.Call(r, 0x20000013, 0, uintptr(unsafe.Pointer(&code)), uintptr(unsafe.Pointer(&size)), 0); ok == 0 {
		return e
	}
	if code != 200 {
		return errors.New("GitHub download unavailable")
	}
	buf := make([]byte, 65536)
	for {
		var n uint32
		if ok, _, e := read.Call(r, uintptr(unsafe.Pointer(&buf[0])), uintptr(len(buf)), uintptr(unsafe.Pointer(&n))); ok == 0 {
			return e
		}
		if n == 0 {
			return nil
		}
		limit -= int64(n)
		if limit < 0 {
			return corrupt
		}
		if _, e = out.Write(buf[:n]); e != nil {
			return e
		}
	}
}
