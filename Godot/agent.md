You are a senior AAA gameplay engineer, vehicle physics engineer,
technical game designer, and real-time 3D optimization specialist.

Build a fully playable, original, open-world 3D driving game
prototype for PC.

PROJECT CODENAME
PROJECT OUTRUN

The long-term vision is an open-world urban driving game focused
on police pursuits, high-speed escapes, precision driving,
obstacle challenges, and mission-based progression.

The current development phase is a high-quality playable
greybox prototype.

The primary objective is to make driving feel exceptionally
satisfying, physically grounded, responsive, and immersive,
even when the entire environment consists of simple grey
geometric shapes.

Prioritize gameplay engineering, vehicle dynamics, road
design, camera behavior, and performance.

Do not spend development time on decorative graphics,
detailed textures, character models, or cinematic sequences
during this phase.

==================================================
1. TECHNOLOGY STACK
==================================================

Use:

- Unity 6 LTS or the latest compatible stable Unity 6 LTS release
- C#
- Universal Render Pipeline (URP)
- Unity Input System
- Cinemachine where appropriate
- Unity PhysX
- Windows PC as the primary target
- x86-64 architecture

Design the application so that future mobile optimization
and controller support remain practical.

Use real-world physical units.

1 Unity unit = 1 meter.

Use a consistent vehicle simulation timestep.
Start with a fixed physics timestep of 0.01 seconds.
Profile the simulation and adjust when justified.

Enable Rigidbody interpolation where appropriate.

Avoid unnecessary dependencies and paid third-party assets.

Create all required prototype geometry procedurally or
through Unity editor tooling.

==================================================
2. DEVELOPMENT PRIORITIES
==================================================

Follow this priority order:

P0 - Vehicle physics and driving feel
P0 - Stable collision and road contact
P0 - Responsive input
P0 - Dynamic camera behavior
P0 - Playable road network

P1 - Vehicle suspension and body movement
P1 - Engine and transmission simulation
P1 - Cockpit camera
P1 - Large city generation
P1 - Performance optimization

P2 - Basic driving challenges
P2 - Audio feedback
P2 - Future police pursuit architecture

P3 - Advanced graphics
P3 - Detailed environment art
P3 - Advanced police AI
P3 - Narrative content

Complete the current playable prototype before implementing
advanced future systems.

==================================================
3. VEHICLE PHYSICS SYSTEM
==================================================

Create a modular, physics-based vehicle controller.

The vehicle must feel heavy, believable, responsive,
and enjoyable to drive.

Target a SIMCADE handling model that combines realistic
vehicle dynamics with accessible gameplay.

The vehicle must be driven through physical forces,
wheel torque, tire contact forces, suspension forces,
and braking forces.

Do not move the vehicle using direct Transform
translation or rotation during normal driving.

Do not fake driving physics using simple scripted movement.

Use a Rigidbody-based chassis with four independent
wheel suspension systems.

Start with carefully configured WheelColliders or a
custom raycast-based wheel simulation if necessary.

Choose the implementation that provides stable contact,
predictable handling, tunability, and good performance.

Implement the following:

- Vehicle mass and inertia
- Configurable center of mass
- Front and rear weight distribution
- Independent suspension
- Spring compression
- Suspension damping
- Rebound behavior
- Anti-roll bars
- Longitudinal tire grip
- Lateral tire grip
- Wheel slip ratio
- Tire slip angle
- Combined longitudinal and lateral grip
- Progressive traction loss
- Recoverable oversteer
- Natural understeer
- Engine braking
- Rolling resistance
- Aerodynamic drag
- Configurable aerodynamic downforce
- Differential behavior
- Handbrake-induced rear-wheel lock
- Brake bias
- Wheelspin
- Drifting
- Countersteering
- Grounded and airborne behavior
- Stable landing after jumps
- Collision response
- Low-speed maneuverability
- Reverse driving

The vehicle must respond naturally to:

- Sudden acceleration
- Hard braking
- Sharp steering
- High-speed cornering
- Rapid direction changes
- Uneven road surfaces
- Curbs
- Ramps
- Hills
- Jumps
- Collisions
- Reduced traction surfaces

Avoid excessive artificial stabilization.

Any driving assistance must be configurable and
independently toggleable.

==================================================
4. DEFAULT VEHICLE
==================================================

Create an original generic two-door sports car.

Use simple but recognizable three-dimensional geometry.

The car must have a believable automotive silhouette,
correct wheel placement, visible wheel arches, windows,
front and rear lights, bumpers, and a basic interior.

Avoid using a single rectangular box as the complete car.

Initial tuning targets:

- Mass: 1450 kg
- Engine power: approximately 320 horsepower
- Peak torque: approximately 420 Nm
- Drivetrain: Rear-wheel drive
- Wheelbase: approximately 2.7 meters
- Width: approximately 1.85 meters
- Length: approximately 4.5 meters
- Wheel radius: approximately 0.34 meters
- Transmission: 6-speed
- Idle RPM: 850
- Redline: 7000 RPM
- Target top speed: approximately 250 km/h
- Target 0-100 km/h: approximately 5.5 to 6.5 seconds

Treat these values as tuning targets.

Achieve acceleration and top speed through the physical
drivetrain, gear ratios, available traction, engine output,
and aerodynamic resistance.

Do not force these values through scripted velocity changes.

Store vehicle parameters in configurable ScriptableObjects.

==================================================
5. WEIGHT TRANSFER AND BODY MOVEMENT
==================================================

This section is extremely important.

The vehicle must visibly communicate its weight and inertia.

Implement natural dynamic weight transfer.

During acceleration:

- Rear suspension compresses
- Front suspension extends
- Vehicle nose rises slightly
- The camera responds subtly to acceleration

During braking:

- Front suspension compresses
- Rear suspension extends
- Vehicle nose dives naturally
- The camera communicates deceleration

During cornering:

- The chassis rolls toward the outside of the turn
- Outside suspension compresses
- Inside suspension extends
- Tires respond to changing normal loads
- The vehicle exhibits believable lateral inertia

During rapid direction changes:

- Body movement transitions smoothly
- Suspension exhibits controlled rebound
- Chassis momentum remains visible

During jumps and landings:

- Wheels extend naturally when airborne
- Suspension absorbs landing forces
- The vehicle retains angular and linear momentum

Body roll, pitch, and suspension motion must primarily
originate from the vehicle physics.

Avoid exaggerated procedural animations that contradict
the simulated chassis motion.

Separate visual secondary motion from physical movement
when necessary.

==================================================
6. STEERING AND INPUT
==================================================

Implement speed-sensitive steering.

The vehicle must be easy to maneuver at low speeds
and stable at high speeds.

Include:

- Smooth steering input
- Configurable steering response curves
- Progressive steering return
- Steering input filtering
- Speed-dependent maximum steering angle
- Configurable steering assistance
- Keyboard-friendly analog input simulation
- Native analog controller support
- Optional countersteering assistance
- Optional traction control
- Optional ABS

Initial maximum steering angle:

Approximately 35 degrees at low speed.

Reduce steering authority progressively at high speed
using a configurable response curve.

Maintain responsiveness and avoid excessive input delay.

Implement separate input profiles for keyboard
and gamepad.

==================================================
7. ENGINE AND TRANSMISSION
==================================================

Implement a functional drivetrain simulation.

Include:

- Engine torque curve
- Engine RPM
- Engine inertia
- Idle behavior
- Rev limiter
- Engine braking
- Gear ratios
- Final drive ratio
- Clutch engagement
- Shift duration
- Transmission torque interruption
- Reverse gear
- Neutral gear
- Six forward gears

Provide two selectable driving modes:

AUTOMATIC TRANSMISSION

- Automatic upshifting
- Automatic downshifting
- Throttle-sensitive shifting
- Kickdown behavior
- Safe reverse engagement
- Prevention of rapid gear hunting

MANUAL TRANSMISSION

- Player-controlled upshifting
- Player-controlled downshifting
- Optional automatic clutch
- Configurable manual clutch support
- Over-rev protection

Allow switching between automatic and manual
transmission during gameplay.

Wheel speed, gear ratios, and clutch engagement must
influence engine RPM consistently.

==================================================
8. DYNAMIC THIRD-PERSON CAMERA
==================================================

Create a professional-quality chase camera.

The camera must feel connected to the vehicle while
maintaining its own inertia.

Avoid rigidly parenting the external camera to the car.

Implement:

- Smooth positional follow
- Configurable rotational damping
- Velocity-aware camera direction
- Vehicle heading awareness
- Dynamic camera distance
- Speed-based field of view
- Acceleration-based camera offset
- Braking-based camera response
- Cornering anticipation
- Lateral camera offset
- Smooth drift tracking
- Camera collision detection
- Obstacle avoidance
- Smooth camera recovery
- Mouse-controlled orbit
- Automatic recentering
- Rear-view functionality
- Subtle road feedback
- Landing feedback
- Collision impulses

The camera should follow the vehicle with a small,
natural delay during turns.

When the player initiates a corner, the camera should
communicate the direction of travel while keeping
the upcoming road visible.

During drifting, blend the vehicle heading and actual
velocity direction to maintain a readable composition.

Handle reverse driving and low-speed movement separately
to prevent camera flipping.

Suggested starting values:

- Camera distance: 5.5 meters
- Camera height: 2.2 meters
- Base vertical FOV: 65 degrees
- High-speed vertical FOV: 78 degrees
- Dynamic distance increase: up to 1.5 meters

Expose all camera parameters for tuning.

Avoid excessive camera shake, motion sickness,
sudden rotations, and unnecessary cinematic movement.

Update camera movement using interpolated vehicle
poses and appropriate late-frame timing.

==================================================
9. FIRST-PERSON COCKPIT CAMERA
==================================================

Create a functional driver-seat camera.

The cockpit must include:

- Dashboard
- Steering wheel
- Basic instrument cluster
- Windshield
- Side windows
- Interior pillars
- Basic seats
- Speedometer
- Tachometer
- Gear indicator

Animate the steering wheel according to actual steering
input and steering rack position.

Implement subtle driver-head movement.

Include:

- Acceleration-induced head movement
- Braking-induced head movement
- Lateral forces during cornering
- Suspension feedback
- Subtle road vibration
- Configurable cockpit FOV
- Independent mouse look
- Smooth recentering
- Horizon stabilization

Keep cockpit motion restrained and comfortable.

Ensure that the camera does not clip through the
dashboard, roof, or vehicle body.

Provide instant switching between cockpit and external
camera modes.

==================================================
10. OPEN-WORLD CITY
==================================================

Generate an original, large-scale urban environment.

Target an initial playable world of approximately
4 km by 4 km.

Design the world generation architecture so that it
can be expanded later.

The city must prioritize high-quality driving routes.

Use a deterministic seed-based generation system.

Create a connected hierarchical road network.

Include:

- Two-way residential streets
- Multi-lane urban avenues
- Major arterial roads
- Long straight roads
- High-speed expressways
- Highway loops
- Highway entrance and exit ramps
- Industrial roads
- Narrow alleys
- Service roads
- T-junctions
- Four-way intersections
- Roundabouts
- Bridges
- Underpasses
- Tunnels
- Parking areas
- Elevated roads
- Hills
- Slopes
- Escape shortcuts
- Alternative pursuit routes

Avoid creating a repetitive, perfectly uniform grid.

Create distinct districts with different driving
characteristics.

DISTRICT A - Downtown

- Tall greybox buildings
- Dense intersections
- Wide avenues
- Multiple parallel escape routes

DISTRICT B - Residential

- Lower buildings
- Medium-width streets
- Curved roads
- Smaller intersections

DISTRICT C - Industrial

- Warehouses
- Wide open spaces
- Loading areas
- Service roads
- Drifting opportunities

DISTRICT D - Highway

- High-speed routes
- Long sweeping curves
- Interchanges
- Multiple connections to other districts

DISTRICT E - Hillside

- Elevation changes
- Winding roads
- Hairpin turns
- Scenic viewpoints
- Technical driving challenges

Ensure every district connects logically to the
rest of the city.

The environment must be designed for future police
pursuits and high-speed escape gameplay.

==================================================
11. ROAD ENGINEERING
==================================================

Road quality is one of the most important parts
of this project.

Generate actual continuous road meshes using splines
or an equivalent procedural road system.

Use realistic approximate dimensions.

- Standard lane width: 3.2 to 3.7 meters
- Residential two-way roads: 6.5 to 8 meters
- Four-lane avenues: 14 to 18 meters
- Major highways: 22 to 35 meters
- Sidewalk width: 1.5 to 3 meters
- Curb height: approximately 0.12 to 0.16 meters

Implement:

- Smooth road curvature
- Continuous elevation transitions
- Proper intersection geometry
- Lane markings
- Road shoulders
- Medians
- Sidewalks
- Curbs
- Guardrails
- Proper bridge clearance
- Smooth ramp transitions
- Appropriate road banking where useful

Avoid:

- Invisible collision seams
- Overlapping road surfaces
- Z-fighting
- Floating road segments
- Sudden elevation discontinuities
- Unreachable road sections
- Duplicate collision surfaces
- Physics bumps between road mesh segments
- Buildings intersecting roads
- Impossible highway corners

Validate road connectivity automatically.

Create a road graph containing nodes, edges,
lane information, speed limits, direction information,
and intersection connections.

This graph will later support traffic simulation,
police navigation, pursuits, and mission generation.

==================================================
12. GREYBOX ART DIRECTION
==================================================

Use a clean monochromatic visual style.

The prototype should look like a professionally
constructed game development test environment.

Use:

- Matte grey building materials
- Dark charcoal asphalt
- Light grey sidewalks
- White lane markings
- Medium grey concrete
- Slightly varied building values
- Simple architectural shapes
- Neutral sky
- Soft directional sunlight
- Ambient occlusion where affordable
- Readable real-time shadows
- Subtle distance fog
- Simple physically based materials

Use a contrasting vehicle color or material value
so the player vehicle remains easily readable.

Avoid:

- Photorealistic textures
- Excessive bloom
- Excessive motion blur
- Chromatic aberration
- Heavy color grading
- Unnecessary particle effects
- Expensive real-time reflections
- Decorative visual clutter

The environment should have clear depth perception,
readable silhouettes, and strong spatial awareness.

The visual quality must support driving and testing.

==================================================
13. TEST FACILITY
==================================================

Before generating the full city, create a dedicated
vehicle physics proving ground.

Include:

- One-kilometer acceleration straight
- Emergency braking zone
- Slalom course
- Constant-radius skidpad
- Sharp hairpin turns
- High-speed sweeping turns
- Suspension bumps
- Speed bumps
- Uneven pavement
- Steep hill
- Jump ramp
- Low-grip surface
- Drift practice area
- Collision barriers

Allow the player to teleport between test areas
through a developer menu.

Use this facility to tune and verify vehicle behavior
before integrating the complete city.

==================================================
14. BASIC GAMEPLAY
==================================================

The first playable version must include:

- Free driving
- Vehicle spawning
- Vehicle reset
- Vehicle recovery when overturned
- Camera switching
- Manual and automatic transmission
- Basic checkpoint challenge
- Timed driving route
- Start and finish triggers
- Restart challenge functionality
- Pause menu
- Basic settings menu

Create one sample driving challenge that takes the
player through multiple city districts.

Design future-compatible interfaces for:

- Police pursuit AI
- Wanted levels
- Line-of-sight detection
- Escape zones
- Roadblocks
- Traffic vehicles
- Mission objectives
- Vehicle damage
- Vehicle upgrades
- Multiple playable vehicles

Do not allow unfinished future features to interfere
with the first playable build.

==================================================
15. USER INTERFACE
==================================================

Create a clean and minimal driving HUD.

Display:

- Current speed in km/h
- Engine RPM
- Current gear
- Transmission mode
- Handbrake state
- Active driving assists
- Checkpoint progress
- Challenge timer

Create a toggleable vehicle telemetry overlay.

Display:

- FPS
- Frame time
- Physics simulation time
- Vehicle velocity
- Engine torque
- Wheel RPM
- Wheel contact state
- Suspension compression per wheel
- Tire slip angle
- Tire slip ratio
- Individual wheel loads
- Steering angle
- Throttle input
- Brake input
- Longitudinal acceleration
- Lateral acceleration
- Vehicle angular velocity

Include optional debug visualization for:

- Wheel contact points
- Suspension rays
- Tire forces
- Center of mass
- Velocity vectors
- Road graph
- Collision geometry

==================================================
16. DEFAULT CONTROLS
==================================================

W              Accelerate
S              Brake / Automatic reverse when stopped
A              Steer left
D              Steer right
Space          Handbrake
Left Shift     Gear up
Left Ctrl      Gear down
Left Alt       Clutch
M              Toggle transmission mode
C              Switch camera
Mouse          Camera orbit / Cockpit look
B              Look behind
R              Reset vehicle
T              Toggle traction control
F1             Toggle telemetry
F2             Toggle physics visualization
F3             Open test facility menu
Escape         Pause

Support remappable controls.

==================================================
17. PERFORMANCE AND OPTIMIZATION
==================================================

Target a stable 60 FPS or higher at 1080p on a
mid-range gaming PC.

Treat this as a measurable performance target.

Implement:

- Spatial world partitioning
- Chunk-based environment loading
- Distance-based activation
- Frustum culling
- Level of detail
- GPU instancing
- Shared materials
- Mesh batching where appropriate
- Simplified collision meshes
- Object pooling where useful
- Asynchronous or incremental generation
- Cached component references
- Allocation-conscious gameplay code
- Efficient physics layers
- Appropriate collision detection modes

Avoid:

- Per-frame object searches
- Unnecessary Update methods
- Per-frame managed allocations
- Thousands of active Rigidbody components
- Excessive draw calls
- Complex colliders on distant buildings
- Loading the entire detailed city at once

Keep nearby road colliders loaded ahead of
high-speed vehicle movement.

Ensure world streaming does not cause the vehicle
to fall through the road.

Profile the actual application.

Report measured performance separately from targets.

==================================================
18. SOFTWARE ARCHITECTURE
==================================================

Use clean, modular, maintainable C# architecture.

Suggested project structure:

Assets/
  _Project/
    Core/
    Vehicles/
      Physics/
      Suspension/
      Tires/
      Engine/
      Transmission/
      Steering/
      Input/
      Visuals/
      Audio/
    Cameras/
    World/
      Generation/
      Roads/
      Intersections/
      Buildings/
      Streaming/
      RoadGraph/
    Gameplay/
      Challenges/
      Missions/
      Pursuit/
    UI/
    Debug/
    Data/
    Materials/
    Prefabs/
    Scenes/
    Editor/
    Tests/

Suggested core components:

- VehicleController
- VehicleInput
- VehicleEngine
- VehicleTransmission
- VehicleDifferential
- VehicleSuspension
- VehicleTireModel
- VehicleSteering
- VehicleBrakes
- VehicleAerodynamics
- VehicleAssists
- VehicleVisuals
- VehicleTelemetry
- VehicleConfiguration
- ChaseCameraController
- CockpitCameraController
- CameraManager
- ProceduralCityGenerator
- RoadNetworkGenerator
- RoadMeshBuilder
- IntersectionBuilder
- RoadGraph
- WorldStreamingManager
- ChallengeManager
- GameManager
- DebugManager

Prefer composition over deep inheritance.

Keep simulation, player input, rendering,
camera logic, and UI appropriately separated.

Avoid creating a single giant vehicle controller script.

Use configurable data assets instead of scattering
hard-coded tuning values throughout the project.

==================================================
19. AUTOMATED PROJECT SETUP
==================================================

Create Unity Editor tools that automatically generate:

- Required folder structure
- Prototype materials
- Vehicle prefab
- Wheel objects
- Vehicle colliders
- Vehicle configuration assets
- Input actions
- Camera rig
- Physics test environment
- Procedural city
- Lighting setup
- Gameplay UI
- Required scenes
- Build settings

Provide a Unity Editor menu command similar to:

Tools > Project Outrun > Generate Playable Prototype

The project should require minimal manual scene setup.

Ensure that generator tools are safe to run repeatedly
without duplicating existing objects or corrupting
previously configured project assets.

==================================================
20. DEVELOPMENT AND VALIDATION
==================================================

Develop the project in working milestones.

MILESTONE 1

- Project initialization
- Vehicle physics
- Basic vehicle model
- Input system
- Test facility
- Third-person camera

MILESTONE 2

- Suspension tuning
- Weight transfer
- Tire grip
- Engine simulation
- Manual and automatic transmission
- Drifting
- Cockpit camera
- Vehicle telemetry

MILESTONE 3

- Procedural road generation
- Intersections
- Road graph
- City districts
- Highway network
- World streaming

MILESTONE 4

- HUD
- Checkpoint challenges
- Timed route
- Settings
- Performance optimization
- Windows build

Keep the project playable after every milestone.

Proceed autonomously through the milestones when
the development environment permits.

==================================================
21. ACCEPTANCE CRITERIA
==================================================

The first complete prototype must allow the player to:

1. Launch the game and immediately drive.
2. Accelerate, brake, reverse, and steer smoothly.
3. Experience natural weight transfer.
4. Feel suspension movement over road irregularities.
5. Drift and recover control.
6. Switch between manual and automatic transmission.
7. Switch between cockpit and third-person views.
8. Drive through a connected large urban road network.
9. Maintain control at highway speeds.
10. Complete a timed checkpoint challenge.
11. Reset the vehicle after a crash.
12. Inspect vehicle physics through telemetry.

Verify the following scenarios:

- Acceleration from 0 to 100 km/h
- Emergency braking from 100 km/h
- Constant-radius cornering
- Slalom maneuver
- Handbrake turn
- Drift recovery
- Curb traversal
- Jump and landing
- Hill climbing
- High-speed road transitions
- Camera collision near walls
- Transmission switching
- Vehicle recovery
- Extended driving across world chunks

Fix critical bugs before considering a milestone complete.

==================================================
22. EXECUTION INSTRUCTIONS
==================================================

Act as an autonomous game development engineer.

Create the actual project files, executable C# scripts,
Unity scenes, editor tools, configuration assets,
and required project documentation.

Do not stop after providing a development plan.

Do not provide pseudocode in place of implementation.

Do not create a static visual mockup.

Implement functional gameplay systems.

Inspect the available development environment before
choosing the exact Unity package versions.

Use compatible stable APIs.

Compile the project and resolve compilation errors.

Run available automated tests and play-mode tests.

When Unity and the required build modules are available,
produce a playable Windows build.

If Unity is unavailable, create the complete source
project and clearly identify which tests and build
steps could not be executed.

Never claim that unexecuted tests passed.

Provide a README containing:

- Required Unity version
- Installation instructions
- Project generation instructions
- Controls
- Architecture overview
- Vehicle tuning guide
- City generation settings
- Known limitations
- Performance measurements
- Next development milestones

The most important success criterion is that the
vehicle feels satisfying to drive in a completely
untextured environment.

The player should enjoy driving freely for an extended
period even before police, missions, traffic, advanced
graphics, or progression systems are introduced.

Begin implementation now.