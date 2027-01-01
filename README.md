# World Vehicles 3D

Android-first Godot 4.3 arcade driving sandbox using GDScript and the GL Compatibility renderer.

## Implementation

- Standalone project using only built-in Godot nodes and GDScript.
- Four-wheel RayCast3D suspension, anti-roll stabilizer, speed-sensitive steering and grip, individual wheel spin, turbo particles, and a procedural RPM-scaled engine tone.
- Scene-owned CanvasLayer touch HUD; finger indices are tracked separately so steering and pedals can be held at the same time.
- Chase / Close / Hood camera modes; Turbo smoothly widens camera FOV.
- Procedural city textures and MultiMesh instances for streetlights, barriers, trees, and buildings.
- Optional GLTF/GLB assets are loaded from res://assets/models/.
- Glow and distance fog are optional Settings toggles and default OFF. SSAO, SSR, and color adjustment remain OFF.
- 1K asphalt and sports-car albedo, normal, roughness, and metallic ImageTexture maps are generated in GDScript.

## Controls

Touch: LEFT / RIGHT, GAS, BRAKE / REV, TURBO. Top controls: CAM, RESET, MUTE, SETTINGS.

Keyboard: WASD or arrow keys; E for Turbo.

## Android build

The Android export preset includes ARMv7 and ARM64 debug APK targets. GitHub Actions uses the pinned Godot 4.3 export container and runs a direct headless debug export, without cloning other game projects or running a separate editor import step. The APK is uploaded as the WorldVehicles3D-Android-debug artifact.

## Optional assets

Place .glb or .gltf files in assets/models/. The engine synthesizer runs by default and is pitch-modulated by vehicle speed; no external audio file is required.

## Physics attribution

The RayCast3D four-wheel suspension and anti-roll approach is adapted from HaileNegash/godot4-vehicle-framework under the MIT License. The full notice is in LICENSES/HaileNegash-godot4-vehicle-framework-MIT.txt.
