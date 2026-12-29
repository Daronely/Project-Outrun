# Outrun 2 • Meridian

A standalone, single-player greybox driving prototype built from scratch in Godot 4.5.1. This branch is independent of the Unity release. The original design reference lives in agent.md. The Godot implementation supersedes engine-specific instructions there.

[راهنمای اجرای بازی به فارسی](PLAY-FA.txt)

## Play

On Windows x64, extract the package and double-click Meridian.exe, then select Play. Keep the payload directory beside the launcher. No engine install or network connection is required. Use an up-to-date OpenGL 3.3 graphics driver. This independent build is unsigned.

Press I to start or stop the engine. Drive with WASD, hold S for automatic reverse, tap Space to break rear traction and steer into the slide. V switches cameras, C looks behind, mouse or right stick orbits. M or Esc opens the pause menu. G switches transmission. L toggles the two headlights. In manual, start in neutral or hold the clutch. At rest, select first with Alt + Shift and apply throttle before releasing Alt. Use the clutch at stops to avoid stalling. Shift and Ctrl shift up and down. Alt is the clutch. T toggles traction control. R recovers. F1 shows live telemetry and F2 draws contact forces, the road graph and collision hull. F3 offers 14 destinations. Esc opens settings and keyboard bindings. Enter starts or restarts the 17-gate run. The first gate starts the clock. Best time and preferences live in user://meridian.cfg.

Gamepad View starts the engine. Gamepad uses triggers, left stick for steering, south for handbrake, east for recovery, north for camera, west for clutch, shoulders for shifts and left stick press to race.

## City and driving options

Settings offers Simulation and Arcade. Arcade adds lateral and yaw damping while cornering on the ground. Hold either steering direction when overturned below 18 km/h to apply a recovery impulse and torque. R restores a safe pose. The pause menu can enable automatic clutch assistance independently of manual gear choice.

The 20 models in src/models.gd use independently specified sections, trim and running gear. src/traffic.gd reuses meshes across 20, 40 or 60 collidable cars. It staggers 10 Hz speed decisions over the 100 Hz physics loop. Signals alternate every 13 seconds. Traffic follows straight streets in the city grid and recycles outside the local area. There is no turning, overtaking or traffic simulation on the outer loop. Patrol lights react above 105 km/h inside 100 metres. Patrols can accelerate in the same corridor. The circuit and proving lanes stay clear.

## Technical layout

- src/car.gd and transmission.gd run a 100 Hz four-ray suspension model with independent contact velocities, load transfer, anti-roll forces, wheel inertia, friction limits, limited-slip torque transfer, six forward ratios and clutch dynamics. Tune spring, tyre, inertia and differential constants in these scripts. The slip diagnostics use radians and wheel surface speed relative to ground speed.
- src/city.gd creates seeded geometry on a 4.2 km square, an irregular street network, a raised ridge, industrial tunnel, beltway, northern rotary, hairpins and proving lanes. Persistent static collision is decoupled from 220 m MultiMesh render batches. The ground is shared asphalt. The road graph covers the main routes. Some alleys and training lanes are unmarked on the map.
- src/coupe.gd builds the body and cockpit at runtime. camera.gd tracks an interpolated chassis. hud.gd draws a rotating local map, race cues and menus. trails.gd recycles 768 skid segments. sound.gd synthesizes ignition-dependent motor audio, wind and slip-dependent tyre noise. menu.ogg is an original 40-second instrumental generated with Sound for the pause menus. It loops and fades out on resume.
- The quality switch changes draw range, shadows and MSAA. The 60 FPS target at 1080p on a mid-range PC remains unverified. This build focuses on free driving and time trials. Full pursuit AI and progression remain outside this prototype. The physics model is an approximation and the visuals are intentionally geometric.

Chase yaw uses interpolated chassis heading and limited velocity slip. Smooth, Balanced and Sport use rates of 4.5, 6 and 8.5 per second with a shared turn-rate limit. The cabin hides the glass shell using shadows-only rendering. High quality blends four directional cascades. Low disables directional shadows and MSAA. The rear brake locks both wheels and lateral grip returns over 0.2 s.

## Build and verification

Import project.godot in Godot 4.5.1 Standard. Run Drive.tscn with F5. For export install matching official export templates. Replace the output path below with a writable absolute path.

```sh
godot --headless --import
godot --headless --export-pack "Windows Desktop" /path/to/Meridian.pck
godot --headless --fixed-fps 100 -- test
godot --headless --fixed-fps 100 -- lap
godot --headless --fixed-fps 100 Bench.tscn -- brake
```

For the launcher, pair the pack with the unmodified Godot 4.5.1 Windows x64 release template. Run `runtime.exe --main-pack Meridian.pck --headless --fixed-fps 100 -- test`. Wine 10 passed all 49 checks. The Linux simulation completed the 17-gate run in 219.08 s. See verification/ for logs. Headless checks use defaults and leave personal key bindings and records untouched. No native Windows benchmark or speaker listening test was available.

Godot and third-party notices are included in GODOT-LICENSE.txt and GODOT-COPYRIGHT.txt. Barlow Condensed is included under the SIL Open Font License in fonts/OFL.txt.
