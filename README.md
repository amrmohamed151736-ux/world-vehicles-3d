# World Vehicles 3D

A Godot 4 3D vehicle sandbox for Android, built on the real open-source vehicle game [32kda/vehicle_sample](https://github.com/32kda/vehicle_sample).

The project uses the upstream game's actual 3D world and track, terrain, vehicle models and VehicleBody3D physics, chase camera, menu, HUD, and effects. It is not the former primitive-box prototype.

## Upstream base and license

- Upstream: https://github.com/32kda/vehicle_sample
- Pinned upstream commit: 7ce6dcb953bb006dd94fa98723398d94745779bb
- License: MIT
- Copyright: (c) 2023 Edward Beeching
- Full upstream MIT notice: licenses/vehicle_sample-MIT.txt

The Android workflow fetches this exact upstream commit when building, then applies the mobile configuration and touch HUD from this repository. This keeps the upstream project's large art and terrain assets out of this repository while making builds reproducible. The former prototype is preserved on the old-prototype branch.

The upstream project's README notes that some art assets were sourced from third-party free-asset sites; those assets may be subject to their respective authors' terms in addition to the project's MIT code license.

## Android controls

The build configures landscape orientation and Godot's GL Compatibility renderer.

- **LEFT / RIGHT** — steer.
- **GAS** — accelerate.
- **BRAKE / REV** — brake while moving; reverse when nearly stationary.
- **TURBO / HANDBRAKE** — tap for turbo; hold to engage the handbrake.
- **RESET** — restart the level.
- **MENU** — pause or resume.
- **CAM** — cycle the chase-camera distance.

The HUD is a scene-instanced CanvasLayer. Each InputEventScreenTouch index is tracked independently so steering, throttle, and turbo can be held at the same time. It does not add nodes to SceneTree.root during _ready().

The original keyboard controls remain: W/S/A/D, SPACE, and ESC. R resets, C changes the camera distance, Shift activates turbo, and Ctrl engages the handbrake.

## Android CI

Every push to main runs the Godot 4.3 import/validation step, a headless main-scene boot test, a mobile HUD and three-finger input self-test, and an Android Debug APK export. A successful run uploads the world-vehicles-3d-android-debug artifact.

The APK uses the Android Debug export preset and supports ARMv7 and ARM64.
