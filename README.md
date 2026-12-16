# Extra City — original open-world mobile driving/walking prototype

A small, original GTA-style open-world prototype for Android, built with
**Godot 4.3** (GL Compatibility renderer). Everything in the game — city,
buildings, vehicles, characters, HUD and minimap — is generated from Godot
primitives at runtime, so there are **no third-party art assets**.

Built for Taskmarket bounty **`TSK-NJ41W3NB`** ("Build a Mobile Open-World Game
Prototype (GTA-Style, Original City)", 10 USDC on Base).

## Deliverables

| Deliverable | Path |
|---|---|
| Android APK (signed debug build, arm64-v8a) | `build/city-game.apk` (24 MB) |
| Gameplay video (1 min 11 s, on foot + driving + mission) | `build/gameplay.mp4` (20 MB) |
| Screenshot | `build/screenshot.png` |
| Full Godot project source | this folder |
| Asset provenance | `ASSETS.md` |

## What is in the prototype

- **Original city block** — 3×3 grid of blocks around a ring road with
  sidewalks, lane markings, 22 buildings of varied height/colour, trees and
  street lamps. Built procedurally in `scripts/world.gd`.
- **Third-person on-foot character** — walk/run, camera-relative movement,
  procedural humanoid model with a walk cycle (`scripts/player.gd`).
- **Drivable car** — arcade handling (accelerate, brake/reverse, steering,
  body roll, spinning wheels), enter/exit with the **USE** button or `E`
  (`scripts/vehicle.gd`).
- **Delivery mission** — pick up the package at the cyan **PICKUP** marker,
  then deliver it to the yellow **DROP** marker on foot or by car before the
  120-second timer expires. Success and fail overlays with a restart button
  (`scripts/mission.gd`).
- **Ambient life** — 5 pedestrians walking the sidewalk loop and 4 traffic
  cars looping the ring road; both pause for obstacles ahead
  (`scripts/pedestrian.gd`, `scripts/traffic_car.gd`).
- **HUD** — mission text, countdown timer, on-foot/driving status with speed,
  north-up minimap showing roads, buildings, markers, player and car
  (`scripts/ui.gd`, `scripts/minimap.gd`).
- **Touch controls** — multi-touch virtual joystick, GAS, BRAKE/REVERSE, RUN,
  USE/EXIT and pause button. Keyboard also works for desktop testing
  (`WASD`/arrows, `Shift`, `E`, `Esc`).
- **Pause menu** — Resume / Restart (`II` button or `Esc`).
- **Offline** — no internet permission, no network calls, no ads, no IAP.

## Controls

| Action | Touch | Keyboard |
|---|---|---|
| Move / steer | left joystick | `WASD` / arrows |
| Run (on foot) | `RUN` | `Shift` |
| Gas | `GAS` (or joystick up) | `W` / `Up` |
| Brake / reverse | `BRAKE` (or joystick down) | `S` / `Down` / `Space` |
| Enter / exit car | `USE` / `EXIT` | `E` |
| Rotate camera (on foot) | drag right side of screen | drag mouse |
| Pause | `II` | `Esc` |

## How to run / build

Requirements: Godot 4.3 stable, Android SDK (platform 34, build-tools 34.0.0),
JDK 17. In this workspace they live under `.tools/`.

```bash
# Desktop run (Linux, OpenGL)
godot --path bounties/city-game

# Headless logic tests
godot --headless --path bounties/city-game --script res://tests/test_logic.gd

# Demo autopilot (walks to pickup, drives 4 laps, parks, walks to drop-off)
godot --path bounties/city-game -- --demo

# Benchmark (prints FPS / draw calls after 10 s)
godot --path bounties/city-game -- --bench

# Rebuild the Android APK
godot --headless --path bounties/city-game --export-debug "Android" build/city-game.apk

# Re-record the gameplay video (Godot Movie Maker, fixed 30 FPS)
godot --path bounties/city-game -- --demo --write-movie build/demo.avi --fixed-fps 30
ffmpeg -y -i build/demo.avi -c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p -movflags +faststart build/gameplay.mp4
```

The Android export preset is in `export_presets.cfg` (package
`com.extracity.game`, label "Extra City", landscape, arm64-v8a, min SDK 21,
target SDK 34, signed with the local debug keystore). The APK was verified with
`apksigner verify` and `aapt2 dump badging`.

## Target device, performance and optimisations

- **Target device class:** mid-range Android phones (arm64-v8a, Android 5.0+ /
  API 21+, OpenGL ES 3.0 compatible GPU, 2 GB+ RAM). Landscape 1280×720
  viewport with `canvas_items` stretch so the HUD scales to other resolutions.
- **APK size:** 24 MB (debug export, includes the Godot arm64 runtime).
- **Measured performance:** `--bench` on this server's **software OpenGL
  renderer** (Mesa llvmpipe, Xvfb, 1280×720) gives **12.6 FPS**, **445 draw
  calls**, **232,685 primitives** per frame. This is a CPU rasteriser, not a
  phone GPU, so it is a lower bound rather than a phone FPS claim.
- **Optimisations used:** GL Compatibility renderer; no textures (shared
  `StandardMaterial3D` materials); low-poly primitive meshes; static city built
  once at startup; flat road/sidewalk/window decals do not cast shadows;
  directional light uses 2 shadow splits with a 55 m shadow distance; simple
  distance/dot-product checks for pedestrian and traffic avoidance instead of
  physics raycasts; no audio or particle systems.

## Honest limitations

- **Not tested on a physical Android device or emulator.** The APK builds,
  signs and verifies, and the game runs and records correctly on desktop
  OpenGL, but real-device touch feel and GPU FPS were not measured here.
- Debug-signed APK (fine for sideloading; not a Play Store release build).
- One mission type (pickup → deliver), one city block layout, no save/progress
  persistence, no audio, no gamepad support.
- Car handling is arcade-style (kinematic `CharacterBody3D`), not a full wheel
  simulation; ambient traffic and pedestrians follow fixed loops and stop for
  obstacles rather than pathfinding around them.
- The gameplay video was recorded with the Godot Movie Maker autopilot; the
  on-screen controls are visible, but the recording itself is driven by the
  built-in demo script rather than live touch input.

## Extending the prototype (for a beginner team)

- **Second mission:** copy `scripts/mission.gd`, change `marker_a_pos`,
  `marker_b_pos`, `TIME_LIMIT` and the marker labels/colours, then swap or
  chain the mission instance in `main.gd` (see the header comment in
  `scripts/mission.gd`). `state_changed` and `status_text()` are the only
  hooks the HUD needs.
- **Second car:** copy `scripts/vehicle.gd`, tweak `MAX_SPEED`, `ACCEL`,
  `STEER_RATE` and the paint colour, spawn it in `main.gd`, and extend
  `_try_toggle_car()` to pick the nearest car from an array (see the header
  comment in `scripts/vehicle.gd`).
- **New city layout:** `scripts/world.gd` builds everything from the
  `ROAD_XS`, `EXTENT`, `ROAD_WIDTH` and `SIDEWALK_WIDTH` constants plus the
  `cell_centres`/`cell_half` arrays; edit those to reshape the blocks.

## License

MIT — see `LICENSE`. All code and procedural art are original work created for
this prototype.

## Project structure

```
bounties/city-game/
├── project.godot          # Godot 4.3 project, GL Compatibility, landscape
├── main.tscn              # single scene, root script main.gd
├── main.gd                # game bootstrap, input, car enter/exit, demo autopilot
├── export_presets.cfg     # Android preset (arm64-v8a, signed)
├── scripts/
│   ├── world.gd           # procedural city, roads, buildings, props, loops
│   ├── player.gd          # on-foot CharacterBody3D + humanoid model
│   ├── vehicle.gd         # arcade drivable car
│   ├── camera_rig.gd      # third-person / chase camera
│   ├── mission.gd         # pickup → deliver state machine + markers
│   ├── pedestrian.gd      # sidewalk pedestrians
│   ├── traffic_car.gd     # ambient ring-road traffic
│   ├── ui.gd              # HUD, pause/end overlays, touch layout
│   ├── touch_button.gd    # multi-touch button
│   ├── virtual_joystick.gd# multi-touch joystick
│   └── minimap.gd         # canvas-drawn minimap
├── tests/test_logic.gd    # headless logic smoke tests (17 checks)
├── ASSETS.md              # asset provenance (all original, no third-party art)
└── build/                 # APK, gameplay video, screenshot
```
