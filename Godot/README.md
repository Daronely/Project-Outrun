# Outrun 2 • Meridian

A standalone, single-player greybox driving prototype built from scratch in Godot 4.5.1. This branch is independent of the Unity release. The original design reference lives in agent.md. The Godot implementation supersedes engine-specific instructions there.

[راهنمای اجرای بازی به فارسی](PLAY-FA.txt)

## Play

On Windows x64, extract the package and double-click Outrun-Meridian.exe. The data pack is embedded. No engine install or network connection is required. Use an up-to-date OpenGL 3.3 graphics driver. This independent build is unsigned.

Drive with WASD, hold S for automatic reverse, tap Space to break rear traction and steer into the slide. C switches cameras, B looks behind, mouse or right stick orbits. M switches transmission. Shift and Ctrl shift up and down. Alt is the clutch. T toggles traction control. R recovers. F1 shows live telemetry and F2 draws contact forces, the road graph and collision hull. F3 offers 14 destinations. Esc opens settings and keyboard bindings. Enter starts or restarts the 17-gate run. The first gate starts the clock. Best time and preferences live in user://meridian.cfg.

Gamepad uses triggers, left stick for steering, south for handbrake, east for recovery, north for camera, west for clutch, shoulders for shifts and left stick press to race.

## Technical layout

- src/car.gd and transmission.gd run a 100 Hz four-ray suspension model with independent contact velocities, load transfer, anti-roll forces, wheel inertia, friction limits, limited-slip torque transfer, six forward ratios and clutch dynamics. Tune spring, tyre, inertia and differential constants in these scripts. The slip diagnostics use radians and wheel surface speed relative to ground speed.
- src/city.gd creates seeded geometry on a 4.2 km square, an irregular street network, a raised ridge, industrial tunnel, beltway, northern rotary, hairpins and proving lanes. Persistent static collision is decoupled from 220 m MultiMesh render batches. The ground is shared asphalt. The road graph covers the main routes. Some alleys and training lanes are unmarked on the map.
- src/coupe.gd builds the body and cockpit at runtime. camera.gd tracks an interpolated chassis. hud.gd draws a rotating local map, race cues and menus. trails.gd recycles 768 skid segments. sound.gd synthesizes the engine, wind and tyre sounds.
- The quality switch changes draw range, shadows and MSAA. The 60 FPS target at 1080p on a mid-range PC remains unverified. This build focuses on free driving and time trials. Traffic, pursuit AI and progression are outside this prototype. The physics model is an approximation and the visuals are intentionally geometric.

## Build and verification

Import project.godot in Godot 4.5.1 Standard. Run Drive.tscn with F5. For export install matching official export templates. Replace the output path below with a writable absolute path.

```sh
godot --headless --import
godot --headless --export-release "Windows Desktop" /path/to/Outrun-Meridian.exe
godot --headless --fixed-fps 100 -- test
godot --headless --fixed-fps 100 -- lap
godot --headless --fixed-fps 100 Bench.tscn -- brake
```

The Windows executable was launched through Wine 10 with OpenGL software rendering. A separate headless run of the EXE passed 19 integration checks. A Linux Godot run drove the complete course using automated pedal and steering inputs. See verification/ for logs. This is not a native Windows hardware benchmark. The Windows test can be repeated with `Outrun-Meridian.exe --headless --fixed-fps 100 -- test` and writes user://test.txt. Godot may report pending audio playback resources on abrupt headless shutdown.

Godot and third-party notices are included in GODOT-LICENSE.txt and GODOT-COPYRIGHT.txt. Barlow Condensed is included under the SIL Open Font License in fonts/OFL.txt.
