extends "res://scripts/core/vehicle_base.gd"

var exhaust_particles: CPUParticles3D
var _lean_angle: float = 0.0
var _wheelie_angle: float = 0.0
var _wheel_meshes: Array[MeshInstance3D] = []

func _ready() -> void:
    super._ready()
    if not _attach_optional_model():
        _build_placeholder_model()
    var exhaust_data: Dictionary = vehicle_data.get("exhaust_offset", {"x": 0.0, "y": 0.55, "z": 1.45})
    var exhaust_position := Vector3(float(exhaust_data.get("x", 0.0)), float(exhaust_data.get("y", 0.55)), float(exhaust_data.get("z", 1.45)))
    exhaust_particles = _add_safe_flame_particles(visual_root, exhaust_position, 18)

func _physics_process(delta: float) -> void:
    var boost_on: bool = _update_boost(delta)
    var turbo: Dictionary = vehicle_data.get("turbo_boost", {})
    var boost_multiplier: float = float(turbo.get("power_multiplier", 1.2)) if boost_on else 1.0
    var steering: float = float(controls.get("steer", 0.0))
    var throttle: float = float(controls.get("throttle", 0.0))
    _drive_ground(delta, steering, throttle, float(controls.get("brake", 0.0)), float(vehicle_data.get("engine_power", 21.0)) * boost_multiplier, float(vehicle_data.get("max_speed_kmh", 310.0)) * boost_multiplier, float(vehicle_data.get("grip", 1.08)))
    var speed_factor: float = clampf(absf(_signed_speed_mps) / 17.0, 0.0, 1.0)
    var lean_target: float = -steering * speed_factor * 0.66
    var acceleration_factor: float = clampf(throttle * speed_factor, 0.0, 1.0)
    var wheelie_target: float = (0.12 * acceleration_factor) + (0.055 if boost_on else 0.0)
    _lean_angle = lerp_angle(_lean_angle, lean_target, 1.0 - exp(-8.5 * delta))
    _wheelie_angle = lerp_angle(_wheelie_angle, wheelie_target, 1.0 - exp(-4.5 * delta))
    visual_root.rotation.z = _lean_angle
    visual_root.rotation.x = _wheelie_angle
    exhaust_particles.emitting = boost_on
    for wheel in _wheel_meshes:
        wheel.rotate_object_local(Vector3.UP, _signed_speed_mps * delta / 0.53)

func get_camera_distance() -> float:
    return 8.5

func get_camera_height() -> float:
    return 3.2

func get_camera_focus_height() -> float:
    return 0.92

func _build_placeholder_model() -> void:
    var frame_color := Color(0.045, 0.085, 0.12, 1.0)
    var fairing_color := Color(0.96, 0.42, 0.035, 1.0)
    var tire_color := Color(0.018, 0.02, 0.025, 1.0)
    var metal_color := Color(0.42, 0.48, 0.52, 1.0)
    var glass_color := Color(0.025, 0.12, 0.18, 1.0)
    var front_wheel := _add_cylinder(visual_root, 0.53, 0.22, tire_color, Vector3(0.0, 0.55, -1.34), "FrontWheel")
    var rear_wheel := _add_cylinder(visual_root, 0.53, 0.22, tire_color, Vector3(0.0, 0.55, 1.22), "RearWheel")
    _wheel_meshes.append(front_wheel)
    _wheel_meshes.append(rear_wheel)
    _add_cylinder(visual_root, 0.23, 0.24, metal_color, Vector3(0.0, 0.55, -1.34), "FrontHub")
    _add_cylinder(visual_root, 0.23, 0.24, metal_color, Vector3(0.0, 0.55, 1.22), "RearHub")
    _add_box(visual_root, Vector3(0.16, 0.16, 1.85), metal_color, Vector3(0.0, 0.81, -0.02), "TrellisFrame")
    _add_sphere(visual_root, 1.0, Vector3(0.46, 0.42, 0.68), fairing_color, Vector3(0.0, 1.12, -0.68), "FrontFairing", 0.28, 0.2)
    _add_sphere(visual_root, 1.0, Vector3(0.34, 0.28, 0.48), fairing_color.lightened(0.08), Vector3(0.0, 1.23, -1.02), "SportNose", 0.26, 0.18)
    _add_sphere(visual_root, 1.0, Vector3(0.31, 0.24, 0.28), glass_color, Vector3(0.0, 1.46, -0.75), "BikeWindscreen", 0.15, 0.38)
    _add_sphere(visual_root, 1.0, Vector3(0.4, 0.17, 0.58), frame_color, Vector3(0.0, 0.99, 0.36), "RiderSeat", 0.48, 0.0)
    _add_sphere(visual_root, 1.0, Vector3(0.29, 0.39, 0.34), Color(0.045, 0.055, 0.068, 1.0), Vector3(0.0, 1.48, 0.13), "RiderTorso", 0.52, 0.02)
    _add_sphere(visual_root, 1.0, Vector3(0.23, 0.24, 0.23), Color(0.025, 0.032, 0.045, 1.0), Vector3(0.0, 1.88, -0.16), "RiderHelmet", 0.22, 0.18)
    _add_sphere(visual_root, 1.0, Vector3(0.17, 0.11, 0.08), Color(0.06, 0.2, 0.28, 1.0), Vector3(0.0, 1.91, -0.35), "HelmetVisor", 0.1, 0.42)
    _add_box(visual_root, Vector3(0.95, 0.1, 0.12), metal_color, Vector3(0.0, 1.48, -0.57), "Handlebar")
    _add_box(visual_root, Vector3(0.12, 0.12, 0.72), Color(0.12, 0.13, 0.15, 1.0), Vector3(-0.29, 1.28, -0.4), "RiderLeftArm")
    _add_box(visual_root, Vector3(0.12, 0.12, 0.72), Color(0.12, 0.13, 0.15, 1.0), Vector3(0.29, 1.28, -0.4), "RiderRightArm")
    _add_emissive_box(visual_root, Vector3(0.22, 0.16, 0.08), Color(1.0, 0.9, 0.62, 1.0), Vector3(0.0, 1.12, -1.3), "BikeHeadlight", 4.0)
    _add_emissive_box(visual_root, Vector3(0.24, 0.1, 0.07), Color(1.0, 0.025, 0.02, 1.0), Vector3(0.0, 0.91, 1.42), "BikeTailLight", 3.5)
