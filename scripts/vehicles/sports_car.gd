extends "res://scripts/core/vehicle_base.gd"

var exhaust_particles: Array[CPUParticles3D] = []
var _wheel_meshes: Array[MeshInstance3D] = []

func _ready() -> void:
    super._ready()
    if not _attach_optional_model():
        _build_placeholder_model()
    for side in [-1.0, 1.0]:
        exhaust_particles.append(_add_safe_flame_particles(visual_root, Vector3(side * 0.39, 0.43, 2.15), 24))

func _physics_process(delta: float) -> void:
    var boost_on: bool = _update_boost(delta)
    var turbo: Dictionary = vehicle_data.get("turbo_boost", {})
    var boost_multiplier: float = float(turbo.get("power_multiplier", 1.32)) if boost_on else 1.0
    _drive_ground(delta, float(controls.get("steer", 0.0)), float(controls.get("throttle", 0.0)), float(controls.get("brake", 0.0)), float(vehicle_data.get("engine_power", 16.0)) * boost_multiplier, float(vehicle_data.get("max_speed_kmh", 320.0)) * boost_multiplier, float(vehicle_data.get("grip", 1.15)))
    for flame in exhaust_particles:
        flame.emitting = boost_on
    for wheel in _wheel_meshes:
        wheel.rotate_object_local(Vector3.UP, _signed_speed_mps * delta / 0.46)

func get_camera_distance() -> float:
    return 11.5

func get_camera_height() -> float:
    return 4.0

func get_camera_focus_height() -> float:
    return 0.82

func _build_placeholder_model() -> void:
    var body_color := Color(0.82, 0.12, 0.065, 1.0)
    var glass_color := Color(0.025, 0.12, 0.18, 1.0)
    var tire_color := Color(0.018, 0.021, 0.026, 1.0)
    var trim_color := Color(0.07, 0.085, 0.1, 1.0)
    var metal_color := Color(0.58, 0.65, 0.7, 1.0)
    _add_sphere(visual_root, 1.0, Vector3(1.12, 0.43, 2.12), body_color, Vector3(0.0, 0.68, 0.02), "CarBody", 0.3, 0.22)
    _add_sphere(visual_root, 1.0, Vector3(0.96, 0.22, 0.82), body_color.lightened(0.08), Vector3(0.0, 0.78, -1.34), "SculptedHood", 0.3, 0.2)
    _add_sphere(visual_root, 1.0, Vector3(0.75, 0.42, 0.92), glass_color, Vector3(0.0, 1.12, -0.27), "PanoramicWindshield", 0.16, 0.42)
    _add_sphere(visual_root, 1.0, Vector3(0.78, 0.2, 0.72), body_color.darkened(0.12), Vector3(0.0, 0.91, 0.72), "RearDeck", 0.34, 0.18)
    _add_box(visual_root, Vector3(1.78, 0.1, 0.38), trim_color, Vector3(0.0, 0.48, -1.92), "FrontSplitter")
    _add_box(visual_root, Vector3(1.86, 0.12, 0.36), trim_color, Vector3(0.0, 0.52, 1.9), "RearDiffuser")
    _add_box(visual_root, Vector3(1.55, 0.1, 0.32), body_color.darkened(0.05), Vector3(0.0, 1.32, 1.48), "RearSpoiler")
    for side in [-1.0, 1.0]:
        _add_box(visual_root, Vector3(0.11, 0.48, 0.1), trim_color, Vector3(side * 0.56, 1.08, 1.48), "SpoilerSupport")
        var front_wheel := _add_cylinder(visual_root, 0.46, 0.34, tire_color, Vector3(side * 1.02, 0.46, -1.34), "FrontWheel")
        var rear_wheel := _add_cylinder(visual_root, 0.46, 0.34, tire_color, Vector3(side * 1.02, 0.46, 1.32), "RearWheel")
        _wheel_meshes.append(front_wheel)
        _wheel_meshes.append(rear_wheel)
        _add_cylinder(visual_root, 0.22, 0.355, metal_color, Vector3(side * 1.02, 0.46, -1.34), "FrontWheelHub")
        _add_cylinder(visual_root, 0.22, 0.355, metal_color, Vector3(side * 1.02, 0.46, 1.32), "RearWheelHub")
        _add_emissive_box(visual_root, Vector3(0.42, 0.11, 0.08), Color(1.0, 0.88, 0.58, 1.0), Vector3(side * 0.67, 0.83, -2.04), "LEDHeadlight", 3.8)
        _add_emissive_box(visual_root, Vector3(0.36, 0.13, 0.08), Color(1.0, 0.025, 0.018, 1.0), Vector3(side * 0.62, 0.78, 2.04), "LEDTaillight", 3.2)
        _add_sphere(visual_root, 0.16, Vector3(1.0, 0.7, 0.8), Color(0.16, 0.18, 0.2, 1.0), Vector3(side * 0.4, 0.43, 2.17), "TwinExhaustTip", 0.22, 0.75)
