extends "res://scripts/core/vehicle_base.gd"

var exhaust_particles: CPUParticles3D


func _ready() -> void:
    super._ready()
    if not _attach_optional_model():
        _build_placeholder_model()

    var exhaust_data: Dictionary = vehicle_data.get("exhaust_offset", {})
    var exhaust_position := Vector3(
        float(exhaust_data.get("x", -0.72)),
        float(exhaust_data.get("y", 0.38)),
        float(exhaust_data.get("z", 2.1))
    )
    exhaust_particles = _add_safe_flame_particles(visual_root, exhaust_position, 22)


func _physics_process(delta: float) -> void:
    var boost_on: bool = _update_boost(delta)
    var turbo: Dictionary = vehicle_data.get("turbo_boost", {})
    var boost_multiplier: float = float(turbo.get("power_multiplier", 1.28)) if boost_on else 1.0
    _drive_ground(
        delta,
        float(controls.get("steer", 0.0)),
        float(controls.get("throttle", 0.0)),
        float(controls.get("brake", 0.0)),
        float(vehicle_data.get("engine_power", 14.0)) * boost_multiplier,
        float(vehicle_data.get("max_speed_kmh", 320.0)) * boost_multiplier,
        float(vehicle_data.get("grip", 1.1))
    )
    exhaust_particles.emitting = boost_on


func get_camera_distance() -> float:
    return 13.0


func get_camera_height() -> float:
    return 4.7


func get_camera_focus_height() -> float:
    return 0.8


func _build_placeholder_model() -> void:
    var body_color := Color(0.82, 0.12, 0.08, 1.0)
    var glass_color := Color(0.08, 0.19, 0.25, 1.0)
    var tire_color := Color(0.025, 0.03, 0.035, 1.0)
    _add_box(visual_root, Vector3(2.05, 0.62, 4.35), body_color, Vector3(0.0, 0.62, 0.0), "CarBody")
    _add_box(visual_root, Vector3(1.55, 0.72, 1.9), glass_color, Vector3(0.0, 1.22, -0.42), "CabinGlass")
    _add_box(visual_root, Vector3(1.92, 0.12, 1.1), body_color.lightened(0.1), Vector3(0.0, 0.9, -1.55), "Hood")
    _add_box(visual_root, Vector3(1.95, 0.16, 0.22), Color(0.95, 0.08, 0.04, 1.0), Vector3(0.0, 0.75, 2.18), "RearBumper")
    for side in [-1.0, 1.0]:
        _add_cylinder(visual_root, 0.48, 0.34, tire_color, Vector3(side * 1.02, 0.43, -1.42), "FrontWheel")
        _add_cylinder(visual_root, 0.48, 0.34, tire_color, Vector3(side * 1.02, 0.43, 1.42), "RearWheel")
        _add_box(visual_root, Vector3(0.12, 0.12, 0.28), Color(1.0, 0.86, 0.42, 1.0), Vector3(side * 0.78, 0.66, -2.17), "Headlight")
