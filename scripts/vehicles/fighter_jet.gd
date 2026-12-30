extends "res://scripts/core/vehicle_base.gd"

const TrainingPulsePoolScript = preload("res://scripts/vehicles/training_pulse_pool.gd")

var afterburner_particles: CPUParticles3D
var pulse_pool
var throttle_level: float = 0.0
var airborne: bool = false
var _guided_cooldown: float = 0.0


func _ready() -> void:
    super._ready()
    _ground_height = float(vehicle_data.get("spawn_height", 0.2))
    if not _attach_optional_model():
        _build_placeholder_model()
    afterburner_particles = _add_safe_flame_particles(visual_root, Vector3(0.0, 0.28, 3.65), 24)

    pulse_pool = TrainingPulsePoolScript.new()
    pulse_pool.name = "TrainingPulsePool"
    var arcade_config: Dictionary = vehicle_data.get("arcade_training", {})
    pulse_pool.pool_size = int(arcade_config.get("pulse_pool_size", 16))
    add_child(pulse_pool)


func _physics_process(delta: float) -> void:
    var boost_on: bool = _update_boost(delta)
    var throttle_input: float = clampf(float(controls.get("throttle", 0.0)), 0.0, 1.0)
    throttle_level = move_toward(throttle_level, throttle_input, delta * 0.75)
    var flight_data: Dictionary = vehicle_data.get("flight", {})
    var max_speed_kmh: float = float(vehicle_data.get("max_speed_kmh", flight_data.get("top_speed_kmh", 2100.0)))
    var max_speed_mps: float = max_speed_kmh / 3.6
    var engine_power: float = float(vehicle_data.get("engine_power", 32.0))
    var boost_multiplier: float = float(vehicle_data.get("turbo_boost", {}).get("power_multiplier", 1.2)) if boost_on else 1.0
    var target_speed: float = max_speed_mps * throttle_level * boost_multiplier
    _signed_speed_mps = move_toward(_signed_speed_mps, target_speed, engine_power * (1.35 if boost_on else 1.0) * delta)
    if throttle_level < 0.04:
        _signed_speed_mps = move_toward(_signed_speed_mps, 0.0, 2.4 * delta)

    var handling: Dictionary = vehicle_data.get("handling", {})
    var pitch_input: float = float(controls.get("pitch", 0.0))
    var roll_input: float = float(controls.get("roll", 0.0))
    var speed_factor: float = clampf(_signed_speed_mps / 65.0, 0.0, 1.0)
    rotate_object_local(Vector3.RIGHT, pitch_input * delta * float(handling.get("pitch_rate", 0.72)) * speed_factor)
    rotate_y(roll_input * delta * float(handling.get("yaw_rate", 0.28)) * speed_factor)
    rotate_object_local(Vector3.FORWARD, -roll_input * delta * float(handling.get("roll_rate", 1.05)) * speed_factor)

    var takeoff_speed_kmh: float = float(flight_data.get("takeoff_speed_kmh", 220.0))
    var takeoff_speed_mps: float = takeoff_speed_kmh / 3.6
    if not airborne and _signed_speed_mps >= takeoff_speed_mps and throttle_level > 0.68:
        airborne = true

    var forward: Vector3 = -global_basis.z
    velocity = forward * _signed_speed_mps
    if airborne:
        var lift: float = clampf((_signed_speed_mps - takeoff_speed_mps) * 0.12, 0.0, 18.0)
        velocity.y += lift + pitch_input * 9.0
    else:
        velocity.y = 0.0
    move_and_slide()
    if global_position.y < _ground_height:
        global_position.y = _ground_height
        if velocity.y < 0.0:
            velocity.y = 0.0

    afterburner_particles.emitting = boost_on and throttle_level > 0.25
    if _guided_cooldown > 0.0:
        _guided_cooldown = maxf(0.0, _guided_cooldown - delta)


func fire_training_pulse() -> void:
    if pulse_pool == null:
        return
    var origin: Vector3 = global_position + (-global_basis.z * 3.8) + Vector3.UP * 0.2
    pulse_pool.launch(origin, -global_basis.z, false)


func launch_guided_training_orb() -> void:
    if pulse_pool == null or _guided_cooldown > 0.0:
        return
    var origin: Vector3 = global_position + (-global_basis.z * 3.5) + Vector3.UP * 0.25
    pulse_pool.launch(origin, -global_basis.z, true)
    var arcade_config: Dictionary = vehicle_data.get("arcade_training", {})
    _guided_cooldown = float(arcade_config.get("guided_orb_cooldown_s", 1.5))


func get_camera_distance() -> float:
    return 27.0


func get_camera_height() -> float:
    return 8.5


func get_camera_focus_height() -> float:
    return 1.6


func get_altitude_m() -> float:
    return maxf(0.0, global_position.y - _ground_height)


func _build_placeholder_model() -> void:
    var fuselage_color := Color(0.58, 0.64, 0.7, 1.0)
    var wing_color := Color(0.34, 0.4, 0.48, 1.0)
    var canopy_color := Color(0.05, 0.19, 0.27, 1.0)
    _add_box(visual_root, Vector3(1.25, 0.92, 7.2), fuselage_color, Vector3(0.0, 0.45, 0.0), "Fuselage")
    _add_box(visual_root, Vector3(10.5, 0.18, 2.65), wing_color, Vector3(0.0, 0.25, 0.25), "MainWings")
    _add_box(visual_root, Vector3(3.8, 0.14, 1.35), wing_color, Vector3(0.0, 0.72, 2.55), "TailPlane")
    _add_box(visual_root, Vector3(0.2, 1.5, 1.9), fuselage_color.darkened(0.08), Vector3(0.0, 1.12, 2.55), "VerticalFin")
    _add_box(visual_root, Vector3(0.82, 0.62, 1.75), canopy_color, Vector3(0.0, 1.05, -1.18), "CockpitCanopy")
    _add_box(visual_root, Vector3(1.0, 0.12, 0.42), Color(0.82, 0.86, 0.9, 1.0), Vector3(0.0, 0.2, -3.72), "NoseTip")
