# Project-Outrun

## Meridian · Godot 4.5.1

[Play on Windows](https://github.com/Daronely/Project-Outrun/releases/tag/v2.0.0) · [راهنمای فارسی](Godot/PLAY-FA.txt) · [Godot source and test instructions](Godot/README.md)

Open `Godot/project.godot` to edit the 17-gate driving prototype. The Windows build runs without an editor.

## Unity 6 prototype · v0.1.0

[راهنمای فارسی ساخت و انتشار](README.fa.md) · [Original brief](agent.md)

A Unity 6 greybox driving prototype for Windows x64. The Kestrel R6 is a rear-drive coupe with independent wheel suspension. The city spans a 4.1 km square. Drive freely, run the 15-gate circuit or select a test lane.

## Build and run

1. Install Unity Hub and activate a license. Install **6000.0.62f1** from the [Unity archive](https://unity.com/releases/editor/archive), including Windows standalone support. The project pins URP 17.0.4, Input System 1.11.2 and Test Framework 1.4.5. Allow network access for first import.
2. On Windows close the editor and run `Build-Windows.cmd`. Set the environment variable `UNITY_EDITOR` to the full Unity.exe path for non-default installs. The script runs Outrun.Prototype.Windows and archives the build. Inspect `Build/Windows.log` if it stops.
3. Launch `Build/Windows/Outrun.exe`. Distribute the entire `Build/Outrun-Windows-x64.zip`.
4. For interactive work add the root directory in Hub, then select **Tools → Project Outrun → Generate Playable Prototype**. Press Play in Drive. Use **Build Windows x64** from the same menu to build directly. This menu leaves the player folder uncompressed.

The editor generator creates Scenes/Drive.unity, Generated/Kestrel.prefab, a configuration asset, shared materials, renderer and pipeline under Assets/_Project. Scene and prefab files are generated on first use. Existing scene, prefab and tuning assets are reused on subsequent runs. Back up these files before regenerating from scratch. City meshes and input actions are built at runtime. Unity generates missing metadata during initial import.

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Throttle / brake, then automatic reverse | W / S | RT / LT |
| Steering | A / D | Left stick |
| Handbrake | Space | South |
| Manual / automatic | M | D-pad up |
| Shift up / down | Left Shift / Ctrl | RB / LB |
| Clutch | Left Alt | West |
| View / look / rear | C / mouse / B | North / right stick / R3 |
| Recover / traction | R / T | East / D-pad down |
| Telemetry / physics | F1 / F2 | Select / D-pad left |
| Travel / pause | F3 / Esc | D-pad right / Start |
| Start or restart circuit | Enter | L3 |

In manual, shift down through N to R at rest, then press throttle. The green gate is the next target. Cross the first to start the clock. Escape opens assist settings, sound level, cockpit FOV and rebinding. Use a mouse for menus. Bindings and best time persist. Changing location ends an active run.

## Engineering notes

- **Vehicles** uses a 100 Hz interpolated rigidbody, four PhysX WheelColliders, wheel load and slip feedback, anti-roll forces, combined grip approximation, limited-slip torque transfer, rear lock, resistance and aerodynamic forces. Transmission integrates crank speed with a torque curve, clutch and shift interruption. DriverInput builds dual profiles with stable per-action override keys.
- **Tuning** starts at Generated/Kestrel.asset. Change mass and centre before spring, rebound response via damper, then roll bar. Tune friction on the skidpad with assists disabled. Compare brake bias on the straight. Keep ratios ordered R, N, 1–6. Tune final drive against measured wheel speed. Peak torque is 420 Nm. Steering keys use km/h. Altering wheelbase, track or radius also requires adjusting the generated body arches and visual wheels.
- **Cameras** blends heading with velocity, spring follow, sphere casts and cockpit head response. Layer 8 is reserved for the car and excluded from camera probes. Layer 9 is the slippery test surface.
- **World** keeps permanent asphalt collision under streamed block meshes. Set City.seed for building variation and City.range for activation distance. X and Z in RoadGraph set the irregular city grid. Adjust route and spawn coordinates when changing it. The graph validates reachability at startup. The ridge uses a continuous indexed deck. Distant trim is culled using LOD groups. Cached blocks remain in memory once visited.
- **Gameplay** composes session state, timed gates, record storage, map and diagnostics. EngineSound synthesizes engine harmonics and slip noise. Extensions contains interfaces for future pursuit, objectives and garages.

## Verification and targets

Run `dotnet run --project Checks` using .NET 8 to repeat 16 graph and transmission checks. The fixture supplies a constant torque curve and imposed wheel speeds. It cannot measure vehicle performance. See [check output](Checks/results.txt).

C# compilation was checked externally with .NET SDK 8.0.404 against official 6000.0.62f1 managed editor and Linux player assemblies. The external check compiled Input System 1.11.2 separately without its internal InputForUI adapter. Unity imports the unmodified package. The editor generator and URP initialization require a real editor run. No Unity import, Play Mode, Windows build or hardware performance test has been executed here.

Run `Build\Windows\Outrun.exe -outrunTest` on Windows for a scripted drive with physical inputs. Results go to `%USERPROFILE%\AppData\LocalLow\Daronely\Project Outrun\TrackRun.csv`. Exit 2 means at least one threshold needs inspection. Record GPU, CPU, display resolution and quality settings with each run. Target 60 FPS at 1080p, 5.5–6.5 s to 100 km/h and roughly 250 km/h top speed. All remain unmeasured.

Manually verify full-lock circles, slalom, drift recovery, curb strikes, speed over the ridge, manual clutch, collision camera against a wall, cockpit visibility, recovery after rollover and a full checkpoint lap. Inspect F1/F2 for slip, contact, camera clipping and streaming hitches. Treat the physics arrows as load and slip diagnostics.

## Scope and next milestones

The flat network uses shared asphalt and paint with open intersections. Road banking, dedicated grade-separated expressway ramps, detailed junction meshes and continuous terrain around the viaduct remain open. The registry tracks main roads and selected test routes. Alley navigation, adaptive streaming budgets and collision-free route sweeps need further work. The sample time trial uses geometric gate tests. Police, traffic, damage, upgrades and progression are future systems. Prioritize a Windows playtest, measured suspension and gearing passes, then route and performance profiling before adding AI.

## First publication

From a clean source archive on Windows with Git and GitHub CLI installed, run `Publish-GitHub.cmd` to sign in as Daronely and create the public Project-Outrun repository. A local Windows ZIP, if present, is attached to a v0.1.0 prerelease. This is a one-time publisher. It stops on an existing repository. Keep credentials outside the project.
