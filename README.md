# World Vehicles 3D — Phase 1

A modular Godot 4.3 project foundation for an Android-first 3D vehicle sandbox.

## Phase 1 scope

- Godot 4.3+ project using the GL Compatibility renderer.
- Android landscape project settings and touch-friendly camera gestures.
- A lightweight 3D test area with flat terrain, an asphalt road, a runway, sky, and directional lighting.
- Starter JSON vehicle specifications and a small JSON catalog loader.
- An Android debug APK export preset and a GitHub Actions build workflow.

This phase intentionally contains no drivable vehicle physics, combat mechanics, or production art assets.

## Controls

- Touch and drag: orbit the camera.
- Two-finger pinch: zoom.
- Desktop: hold the left mouse button and drag to orbit; use the mouse wheel to zoom.

## Open in Godot

1. Install Godot 4.3 or newer.
2. Import this repository by selecting `project.godot`.
3. Run the project (F6/F5 or the Play button).

## Android build

The `Android` preset is configured for a debug APK. The GitHub Actions workflow builds it on every push to `main` and uploads `WorldVehicles-Phase1.apk` as an artifact.

The CI workflow uses the `barichello/godot-ci:4.3` image, which supplies the Godot 4.3 editor, export templates, and Android build tooling. A successful workflow run exposes the APK under **Actions → workflow run → Artifacts**.

## Vehicle data

JSON starter files live in `data/vehicles/`. Use `VehicleCatalog.load_vehicle_data("sports_car")` from GDScript to load a starter definition.

## Project layout

```
scenes/
scripts/core/
scripts/vehicles/
data/vehicles/
ui/
assets/models/
assets/audio/
.github/workflows/
```
