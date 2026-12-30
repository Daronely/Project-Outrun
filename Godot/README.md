# Outrun 2 • Meridian

A standalone, single-player greybox driving prototype built from scratch in Godot 4.5.1. This branch is independent of the Unity release. The original design reference lives in agent.md. The Godot implementation supersedes engine-specific instructions there.

[راهنمای اجرای بازی به فارسی](PLAY-FA.txt)

## City simulation in 2.9

Road links are indexed in 96 m cells. Routes use actual A* edges. A bounded local grid search steers an officer around obstacles. The traffic pool uses 64 m cells for lookups and slower planning beyond 120 m. Distant pedestrian poses and wheel updates run less often. Building cells anticipate travel by up to 102 m, with box occluders inside large buildings. Simulation stays active behind the camera so collisions and pursuits continue. Dense junctions can still block when there is no space behind a vehicle.

## Cockpit and vehicles

At rest in free drive, cycle vehicles with F4. The ten profiles in src/car.gd share the wheelbase and collision envelope. Profiles select different body meshes, mass, engine torque, front/rear split and cabin finishes. The dashboard uses two instrument viewports and three staggered rear camera feeds. Press F to leave or re-enter, Shift to run, C or Ctrl to crouch and Space to jump. High-speed exits use ten linked rigid bodies before capsule recovery. The mouse wheel toggles fists and pistol. Left click attacks. Press R to cycle Night Express, Sunlit Boulevard and silence. The two 60-second instrumentals were generated with Sound for this game. The two Ogg files are included in the exported pack. Traffic pedestrians use jointed physics.

## Play

On Windows x64, extract the package and double-click Meridian.exe, then select Play. Keep the payload directory beside the launcher. No engine install or network connection is required. Use an up-to-date OpenGL 3.3 graphics driver. This independent build is unsigned.

Press I to start or stop the engine. Drive with WASD, hold S for automatic reverse, tap Space to break rear traction and steer into the slide. V switches cameras, C looks behind, mouse or right stick orbits. Esc opens the pause menu. G switches transmission. L toggles the two headlights. In manual, start in neutral or hold the clutch. At rest, select first with Alt + E and apply throttle before releasing Alt. Use the clutch at stops to avoid stalling. E and Q shift up and down. Alt is the clutch. T toggles traction control. B recovers. F1 shows live telemetry and F2 draws contact forces, the road graph and collision hull. F3 offers 16 destinations. Esc opens settings and keyboard bindings. Enter starts or restarts the 17-gate run. The first gate starts the clock. Best time and preferences live in user://meridian.cfg.

Gamepad View starts the engine. Gamepad uses triggers, left stick for steering, south for handbrake, east for recovery, north for camera, west for clutch, shoulders for shifts and left stick press to race.

## City and driving options

Settings offers Simulation, Drift and Arcade. Arcade adds lateral and yaw damping while cornering on the ground. Hold either steering direction when overturned below 18 km/h to apply a recovery impulse and torque. B restores a safe pose. The pause menu can enable automatic clutch assistance independently of manual gear choice.

The traffic pool supports 30 car profiles and 10 ridden motorcycles with animated wheels. Density ranges from zero to 144 vehicles and 88 sidewalk pedestrians. Drivers look ahead, adjust speed, choose curved turns, check lane gaps and respond to emergency vehicles. Nearby impacts release vehicles into rigid body simulation. F walks to a nearby stopped vehicle. The player can take over 30 traffic cars and 10 motorbikes. src/motorcycle.gd models front and rear suspension with separate ray contacts, speed-dependent steering and a roll controller. Each bike has its own tuning row. One active player vehicle is retained. The circuit stays clear.

Use M to place a waypoint with the mouse. src/navigation.gd searches the road network with AStar3D. src/pursuit.gd coordinates pursuit routes, per-car spatial audio, escalation, escape and fines. src/pedestrians.gd animates walkers. Traffic decisions are local and congestion can occur. The game has no persistent economy.

## Street systems

The first-run character editor uses a separate viewport and the same part poses as the walker. Character settings persist in meridian.cfg. The radio reads up to ten personal tracks from user://Radio at startup. The short gasp effect was generated with Sound. No third-party tracks are bundled.

Traffic lighting and contact patches use two instanced batches. Reflections, rain streaks and wipers are approximations. The police use the current driver or pedestrian as their target, with an on-foot unit and a timed roadblock maneuver. Avoidance, ambulance routing and sidewalk flight are local heuristics. The vehicle cabin template and core motorcycle mesh generator are shared.

## Technical layout

- src/car.gd and transmission.gd run a 100 Hz four-ray suspension model with independent contact velocities, load transfer, anti-roll forces, wheel inertia, friction limits, limited-slip torque transfer, six forward ratios and clutch dynamics. Tune spring, tyre, inertia and differential constants in these scripts. The slip diagnostics use radians and wheel surface speed relative to ground speed.
- src/city.gd creates seeded geometry on a 3.86 km square, an irregular street network, a raised ridge, industrial tunnel, beltway, northern rotary, hairpins and proving lanes. Persistent static collision is decoupled from 220 m MultiMesh render batches. The ground is shared asphalt. The road graph covers the main routes. Some alleys and training lanes are unmarked on the map.
- src/coupe.gd builds the body and cockpit at runtime. camera.gd tracks an interpolated chassis. hud.gd draws a rotating local map, race cues and menus. trails.gd recycles 768 skid segments. sound.gd synthesizes ignition-dependent motor audio, wind and slip-dependent tyre noise. menu.ogg is an original 40-second instrumental generated with Sound for the pause menus. It loops and fades out on resume.
- The quality switch changes draw range, shadows and MSAA. The 60 FPS target at 1080p on a mid-range PC remains unverified. This build focuses on free driving and time trials. Career progression remains outside this prototype. The physics model is an approximation and the visuals are intentionally geometric.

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

For the launcher, pair the pack with the unmodified Godot 4.5.1 Windows x64 release template. Run `runtime.exe --main-pack Meridian.pck --headless --fixed-fps 100 -- test`. Wine 10 passed all 168 checks. The Linux simulation completed the 17-gate run in 219.28 s. See verification/ for logs. Headless checks use defaults and leave personal key bindings and records untouched. No native Windows benchmark or speaker listening test was available.

Godot and third-party notices are included in GODOT-LICENSE.txt and GODOT-COPYRIGHT.txt. Barlow Condensed is included under the SIL Open Font License in fonts/OFL.txt.
