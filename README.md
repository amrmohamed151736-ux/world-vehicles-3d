# World Vehicles 3D — Phase 2

A modular Godot 4.3+ 3D vehicle sandbox targeting Android and the GL Compatibility renderer.

## Phase 2

- Data-driven spawning from JSON definitions in `res://data/vehicles/`.
- Sports car arcade-sim handling, configurable turbo, and exhaust flame particles.
- Superbike high-speed handling with dynamic lean and acceleration wheelie.
- Fighter jet take-off, flight steering, throttle, and afterburner.
- A pooled fictional training-pulse system with guided energy orbs and simple training targets. These are abstract arcade effects, not realistic weapons.
- Adaptive touch HUD, vehicle switching, speedometer, altitude, and boost meter.
- Keyboard controls for desktop testing.

## Controls

### Car and superbike

- WASD / Arrow keys: steer and accelerate / brake.
- Touch: Steer Left, Steer Right, Gas, Brake / Reverse, Turbo.
- Shift: Turbo.
- Space: Brake.

### Fighter jet

- W / S: Pitch.
- A / D: Roll.
- Space: Throttle.
- Shift: Afterburner.
- F: Hold for repeated training pulses.
- E: Launch one guided training orb.
- Touch: Pitch, Roll, Throttle, Afterburner, Pulse, Guided Orb.

### Camera and switching

- Drag: orbit the follow camera.
- Pinch / mouse wheel: zoom.
- Switch Vehicle: cycle between all three spawned vehicles.

## Open in Godot

Import `project.godot` with Godot 4.3 or newer and run the main scene.

## Android build

Every push to `main` runs the Android debug export workflow using `barichello/godot-ci:4.3`. The debug APK is uploaded as the `world-vehicles-3d-android-debug` workflow artifact.

The Android export preset and ETC2/ASTC texture import setting are retained.
