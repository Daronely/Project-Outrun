package main

import (
	"bytes"
	_ "embed"
	"image/png"
	"unsafe"
)

//go:embed studio.png
var preview []byte
var pixels []byte
var scale = 100

const heroWidth = 1152
const heroHeight = 756

func prepareHero() {
	picture, err := png.Decode(bytes.NewReader(preview))
	if err != nil {
		return
	}
	pixels = make([]byte, heroWidth*heroHeight*4)
	for y := 0; y < heroHeight; y++ {
		for x := 0; x < heroWidth; x++ {
			r, g, b, _ := picture.At(x, y).RGBA()
			j := (y*heroWidth + x) * 4
			// Fade the studio into the controls, keeping the vehicle in full colour.
			opacity := min(255, x*255/251) * min(255, (heroHeight-y)*255/145) / 255
			for k, ch := range [3]uint32{b, g, r} {
				pixels[j+k] = byte((int(ch>>8)*opacity + []int{29, 20, 13}[k]*(255-opacity)) / 255)
			}
		}
	}
}
func hero(dc uintptr) {
	if len(pixels) == 0 {
		return
	}
	info := [10]int32{40, heroWidth, -heroHeight, 32<<16 | 1}
	gdi.NewProc("SetStretchBltMode").Call(dc, 4)
	gdi.NewProc("StretchDIBits").Call(dc, 212, 0, 732, 480, 0, 0, heroWidth, heroHeight, uintptr(unsafe.Pointer(&pixels[0])), uintptr(unsafe.Pointer(&info)), 0, 0xCC0020)
}
