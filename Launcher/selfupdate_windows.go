package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
	"unsafe"
)

func updateMode(self string) bool {
	if len(os.Args) == 5 && os.Args[1] == "--apply-launcher" {
		// Wait for the old UI thread before starting another instance.
		handle, _, _ := userMutex()
		if handle == 0 {
			notice("Could not check the launcher lock.")
			return true
		}
		status, _, _ := kernel.NewProc("WaitForSingleObject").Call(handle, 12000)
		if status != 0 && status != 128 {
			notice("Close Meridian and retry the launcher update.")
			return true
		}
		kernel.NewProc("ReleaseMutex").Call(handle)
		kernel.NewProc("CloseHandle").Call(handle)
		err := replaceLauncher(self, os.Args[2], os.Args[3], os.Args[4], func(path string) error {
			return exec.Command(path, "--updated", filepath.Base(filepath.Dir(self))).Start()
		})
		if err != nil {
			notice("Update failed. Open the original launcher again.\n" + err.Error())
		}
		return true
	}
	if len(os.Args) == 3 && os.Args[1] == "--updated" {
		dir := os.Args[2]
		if strings.HasPrefix(dir, ".meridian-update-") && filepath.Base(dir) == dir && filepath.IsLocal(dir) {
			path := filepath.Join(filepath.Dir(self), dir)
			file := filepath.Join(path, "Meridian.exe")
			b, err := os.ReadFile(self)
			if err == nil && verified(file, digest(b), int64(len(b))) {
				for i := 0; i < 20; i++ {
					if os.Remove(file) == nil {
						os.Remove(path)
						break
					}
					time.Sleep(100 * time.Millisecond)
				}
			}
		}
	}
	return false
}

func offerUpgrade(hwnd uintptr, self string, changes chan state) bool {
	u, ok := newerLauncher(fetch)
	if !ok {
		return false
	}
	msg := "Meridian Launcher " + u.version + " is available.\n\nDownload, close this launcher and reopen the new version? Your game files and settings will stay in place.\n\nChoose No to continue with " + launcherVersion + "."
	yes, _, _ := box.Call(hwnd, uintptr(unsafe.Pointer(str(msg))), uintptr(unsafe.Pointer(str("Meridian Launcher update"))), 0x124)
	if yes != 6 {
		return false
	}
	changes <- state{title: "Updating launcher   /   " + u.version, percent: -1}
	old, err := os.ReadFile(self)
	if err == nil {
		var staged string
		staged, err = u.stage(self, fetch)
		if err == nil {
			err = exec.Command(staged, "--apply-launcher", filepath.Base(self), digest(old), u.hash).Start()
		}
	}
	if err != nil {
		notice("Could not update the launcher. Check the connection and move Meridian.exe to a writable folder. You can still play.")
		return false
	}
	return true
}
