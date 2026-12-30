extends "res://scripts/core/vehicle_base.gd"

var exhaust_particles: CPUParticles3D
var _lean_angle: float = 0.0
var _wheelie_angle: float = 0.0


func _ready() -> void:
    super._ready()
    if not _attach_optional_model():
        _build_placeholder_model()
    var exhaust_data: Dictionary = vehicle_data.get("exhaust_offset", {"x": 0.0, "y": 0.55, "z": 1.45})
    var exhaust_position := Vector3(
        float(exhaust_data.get("x", 0.0)),
        float(exhaust_data.get("y", 0.55)),
        float(exhaust_data.get("z", 1.45))
    )
    exhaust_particles = _add_safe_flame_particles(visual_root, exhaust_position, 12)


func _physics_process(delta: float) -> void:
    var boost_on: bool = _update_boost(delta)
    var turbo: Dictionary = vehicle_data.get("turbo_boost", {})
    var boost_multiplier: float = float(turbo.get("power_multiplier", 1.15)) if boost_on else 1.0
    var steering: float = float(controls.get("steer", 0.0))
    var throttle: float = float(controls.get("throttle", 0.0))

    _drive_ground(
        delta,
        steering,
        throttle,
        float(controls.get("brake", 0.0)),
        float(vehicle_data.get("engine_power", 18.0)) * boost_multiplier,
        float(vehicle_data.get("max_speed_kmh", 299.0)) * boost_multiplier,
        float(vehicle_data.get("grip", 1.0))
    )

    var speed_factor: float = clampf(absf(_signed_speed_mps) / 18.0, 0.0, 1.0)
    var lean_target: float = -steering * speed_factor * 0.58
    var acceleration_factor: float = clampf(throttle * speed_factor, 0.0, 1.0)
    var wheelie_target: float = (0.10 * acceleration_factor) + (0.035 if boost_on else 0.0)
    _lean_angle = lerp_angle(_lean_angle, lean_target, 1.0 - exp(-7.5 * delta))
    _wheelie_angle = lerp_angle(_wheelie_angle, wheelie_target, 1.0 - exp(-4.0 * delta))
    visual_root.rotation.z = _lean_angle
    visual_root.rotation.x = _wheelie_angle
    exhaust_particles.emitting = boost_on


func get_camera_distance() -> float:
    return 9.0


func get_camera_height() -> float:
    return 3.6


func get_camera_focus_height() -> float:
    return 0.9


func _build_placeholder_model() -> void:
    var frame_color := Color(0.08, 0.16, 0.24, 1.0)
    var fairing_color := Color(0.95, 0.55, 0.05, 1.0)
    var tire_color := Color(0.018, 0.02, 0.025, 1.0)
    _add_box(visual_root, Vector3(0.42, 0.55, 1.9), frame_color, Vector3(0.0, 0.77, -0.05), "BikeFrame")
    _add_box(visual_root, Vector3(0.9, 0.52, 0.95), fairing_color, Vector3(0.0, 1.12, -0.7), "FrontFairing")
    _add_box(visual_root, Vector3(0.55, 0.2, 0.72), Color(0.06, 0.07, 0.08, 1.0), Vector3(0.0, 1.05, 0.48), "Seat")
    _add_box(visual_root, Vector3(1.35, 0.12, 0.18), frame_color, Vector3(0.0, 1.38, -1.0), "Handlebar")
    _add_cylinder(visual_root, 0.53, 0.22, tire_color, Vector3(0.0, 0.53, -1.42), "FrontWheel")
    _add_cylinder(visual_root, 0.53, 0.22, tire_color, Vector3(0.0, 0.53, 1.28), "RearWheel")
    _add_box(visual_root, Vector3(0.5, 0.35, 0.55), fairing_color.darkened(0.08), Vector3(0.0, 0.78, 0.45), "RearBody")
