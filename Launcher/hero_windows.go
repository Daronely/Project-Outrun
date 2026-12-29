package main

import (
	"bytes"
	_ "embed"
	"image/png"
	"unsafe"
)

//go:embed preview.png
var preview []byte
var pixels []byte
var scale = 100

func prepareHero() {
	picture, err := png.Decode(bytes.NewReader(preview))
	if err != nil {
		return
	}
	// Crop the HUD and keep the player's car centred in the portrait strip.
	pixels = make([]byte, 424*480*4)
	for y := 0; y < 480; y++ {
		for x := 0; x < 424; x++ {
			r, g, b, _ := picture.At(x+428, y+158).RGBA()
			j := (y*424 + x) * 4
			pixels[j], pixels[j+1], pixels[j+2] = byte(b>>8), byte(g>>8), byte(r>>8)
		}
	}
}
func hero(dc uintptr) {
	if len(pixels) == 0 {
		return
	}
	info := [10]int32{40, 424, -480, 32<<16 | 1}
	gdi.NewProc("SetStretchBltMode").Call(dc, 4)
	gdi.NewProc("StretchDIBits").Call(dc, 468, 0, 320, 364, 0, 0, 424, 480, uintptr(unsafe.Pointer(&pixels[0])), uintptr(unsafe.Pointer(&info)), 0, 0xCC0020)
}
