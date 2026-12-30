# World Vehicles 3D — Phase 3

A modular Godot 4.3+ vehicle sandbox for Android using the GL Compatibility renderer, with a 60 FPS target.

## Phase 3 features

- Expanded world zones: connected asphalt highway loop, feeder roads, guardrails and speed signs; extended airfield with hangars and aerial rings; desert/off-road terrain with gentle dunes, ramps and low-poly mountains; and a downtown block with batched low-poly buildings.
- Distance-based zone visibility updated at a low frequency to reduce mid-range mobile rendering load.
- Universal Garage overlay for all vehicles. Engine, turbo/afterburner and grip/agility upgrades apply live, paint swatches update vehicle materials, and tuning is saved to `user://garage_save.json`.
- Reset-to-stock control and live Speed / Acceleration / Turbo / Handling previews.
- Optional procedural engine tone generated at runtime with a boost cue. The audio component disables itself on headless/dedicated-server runs and the HUD provides a mute toggle.
- Optional `model_path` in any vehicle JSON. A valid `.glb` PackedScene is attached automatically; missing or empty paths use the procedural placeholder model.

## Controls

- Use the existing driving and flight touch controls.
- Tap **GARAGE** to pause the current vehicle and tune it; **CLOSE** resumes it.
- Tap **SOUND ON / MUTED** to toggle procedural audio.
- **SWITCH** cycles the active vehicle.
- Desktop controls from Phase 2 remain: WASD / arrows, Space, Shift, F and E for the training controls.

## Android HUD and visual hotfix

- The touch HUD is embedded in the main scene on `HUDLayer` (CanvasLayer 10); the Garage overlay uses `GarageLayer` (CanvasLayer 20).
- Driving and flight controls process each `InputEventScreenTouch` index independently, allowing simultaneous steering, throttle and boost input.
- The chase camera snaps behind the selected vehicle and then follows smoothly; ground steering has a stronger low-speed response, and jet afterburner flames respond immediately to boost input.
- Procedural vehicle meshes, bright boost exhaust, runtime grass/sand textures, asphalt lane markings, warm sunset lighting, fog and mobile-safe anti-aliasing improve the Android presentation.
- CI runs a headless startup self-test for visible HUD buttons, simultaneous three-finger GAS/STEER/TURBO input with independent releases, the loaded Garage HUD script, named interface controls, all three vehicles, and scene-tree/script errors before exporting the APK.

## Drop-in GLB models

Place imported GLB files under `res://assets/models/`, then set a vehicle definition's `model_path`, for example:

```json
"model_path": "res://assets/models/sports_car.glb"
```

Leave `model_path` empty to keep the built-in low-poly placeholder. No model files are required for the project to run.

## Android CI

Every push to `main` imports and validates the project, launches a short headless main-scene smoke test, exports an Android Debug APK with `barichello/godot-ci:4.3`, and uploads the APK as the `world-vehicles-3d-android-debug` artifact.

The Android export preset, ETC2/ASTC texture import and GL Compatibility renderer are retained.
