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
    afterburner_particles = _add_safe_flame_particles(visual_root, Vector3(0.0, 0.3, 3.65), 30)
    pulse_pool = TrainingPulsePoolScript.new()
    pulse_pool.name = "TrainingPulsePool"
    var arcade_config: Dictionary = vehicle_data.get("arcade_training", {})
    pulse_pool.pool_size = int(arcade_config.get("pulse_pool_size", 16))
    add_child(pulse_pool)

func _physics_process(delta: float) -> void:
    var boost_on: bool = _update_boost(delta)
    var throttle_input: float = clampf(float(controls.get("throttle", 0.0)), 0.0, 1.0)
    throttle_level = move_toward(throttle_level, throttle_input, delta * 1.15)
    var flight_data: Dictionary = vehicle_data.get("flight", {})
    var max_speed_kmh: float = float(vehicle_data.get("max_speed_kmh", flight_data.get("top_speed_kmh", 2100.0)))
    var max_speed_mps: float = max_speed_kmh / 3.6
    var engine_power: float = float(vehicle_data.get("engine_power", 36.0))
    var boost_multiplier: float = float(vehicle_data.get("turbo_boost", {}).get("power_multiplier", 1.26)) if boost_on else 1.0
    var target_speed: float = max_speed_mps * throttle_level * boost_multiplier
    _signed_speed_mps = move_toward(_signed_speed_mps, target_speed, engine_power * (1.55 if boost_on else 1.0) * delta)
    if throttle_level < 0.04:
        _signed_speed_mps = move_toward(_signed_speed_mps, 0.0, 2.4 * delta)

    var handling: Dictionary = vehicle_data.get("handling", {})
    var pitch_input: float = float(controls.get("pitch", 0.0))
    var roll_input: float = float(controls.get("roll", 0.0))
    var speed_factor: float = clampf(_signed_speed_mps / 55.0, 0.0, 1.0)
    rotate_object_local(Vector3.RIGHT, pitch_input * delta * float(handling.get("pitch_rate", 0.82)) * maxf(0.35, speed_factor))
    rotate_y(roll_input * delta * float(handling.get("yaw_rate", 0.34)) * maxf(0.3, speed_factor))
    rotate_object_local(Vector3.FORWARD, -roll_input * delta * float(handling.get("roll_rate", 1.2)) * maxf(0.35, speed_factor))

    var takeoff_speed_kmh: float = float(flight_data.get("takeoff_speed_kmh", 220.0))
    var takeoff_speed_mps: float = takeoff_speed_kmh / 3.6
    if not airborne and _signed_speed_mps >= takeoff_speed_mps and throttle_level > 0.55:
        airborne = true
    var forward: Vector3 = -global_basis.z
    velocity = forward * _signed_speed_mps
    if airborne:
        var lift: float = clampf((_signed_speed_mps - takeoff_speed_mps) * 0.16, 0.0, 22.0)
        velocity.y += lift + pitch_input * 11.0
    else:
        velocity.y = 0.0
    move_and_slide()
    if global_position.y < _ground_height:
        global_position.y = _ground_height
        if velocity.y < 0.0:
            velocity.y = 0.0
    afterburner_particles.emitting = boost_on and throttle_level > 0.2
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
    return 22.0

func get_camera_height() -> float:
    return 7.0

func get_camera_focus_height() -> float:
    return 1.15

func get_altitude_m() -> float:
    return maxf(0.0, global_position.y - _ground_height)

func _build_placeholder_model() -> void:
    var fuselage_color := Color(0.56, 0.65, 0.72, 1.0)
    var wing_color := Color(0.28, 0.37, 0.46, 1.0)
    var canopy_color := Color(0.025, 0.13, 0.2, 1.0)
    var dark_metal := Color(0.08, 0.11, 0.15, 1.0)
    _add_sphere(visual_root, 1.0, Vector3(0.48, 0.36, 3.65), fuselage_color, Vector3(0.0, 0.48, 0.05), "JetFuselage", 0.34, 0.38)
    _add_sphere(visual_root, 1.0, Vector3(0.28, 0.26, 1.18), fuselage_color.lightened(0.18), Vector3(0.0, 0.5, -3.45), "SharpNose", 0.24, 0.26)
    _add_sphere(visual_root, 1.0, Vector3(0.42, 0.31, 0.88), canopy_color, Vector3(0.0, 0.82, -1.35), "GlassCockpit", 0.13, 0.5)
    _add_swept_surface(visual_root, 1.0, wing_color, "RightSweptWing")
    _add_swept_surface(visual_root, -1.0, wing_color, "LeftSweptWing")
    _add_tailplane(visual_root, wing_color, "Tailplane")
    _add_box(visual_root, Vector3(0.16, 1.45, 1.28), wing_color, Vector3(0.0, 1.0, 2.42), "CenterTailFin")
    for side in [-1.0, 1.0]:
        var fin := _add_box(visual_root, Vector3(0.12, 1.05, 1.0), wing_color.darkened(0.08), Vector3(side * 0.58, 1.03, 2.5), "TwinAngledTailFin")
        fin.rotation.z = side * deg_to_rad(18.0)
    var nozzle := _add_cylinder(visual_root, 0.34, 0.32, dark_metal, Vector3(0.0, 0.48, 3.46), "AfterburnerNozzle")
    nozzle.rotation = Vector3(PI * 0.5, 0.0, 0.0)
    _add_emissive_box(visual_root, Vector3(0.12, 0.08, 0.38), Color(0.86, 0.92, 1.0, 1.0), Vector3(0.0, 0.47, -4.47), "NoseNavigationLight", 2.5)

func _add_swept_surface(parent: Node3D, side: float, color: Color, node_name: String) -> void:
    var root := MeshInstance3D.new()
    root.name = node_name
    var a := Vector3(side * 0.42, 0.49, -0.95)
    var b := Vector3(side * 5.1, 0.45, 0.55)
    var c := Vector3(side * 4.55, 0.39, 2.5)
    var d := Vector3(side * 0.42, 0.43, 1.28)
    root.mesh = _make_solid_quad(a, b, c, d, 0.1)
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.52
    material.metallic = 0.22
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    root.material_override = material
    parent.add_child(root)

func _add_tailplane(parent: Node3D, color: Color, node_name: String) -> void:
    var right := MeshInstance3D.new()
    right.name = node_name
    var a := Vector3(0.3, 0.69, 2.15)
    var b := Vector3(2.15, 0.65, 2.8)
    var c := Vector3(1.92, 0.61, 3.35)
    var d := Vector3(0.3, 0.65, 2.9)
    var material := StandardMaterial3D.new()
    material.albedo_color = color.lightened(0.06)
    material.roughness = 0.48
    material.metallic = 0.2
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    right.mesh = _make_solid_quad(a, b, c, d, 0.075)
    right.material_override = material
    parent.add_child(right)
    var left := MeshInstance3D.new()
    left.name = node_name + "Left"
    left.mesh = _make_solid_quad(Vector3(-a.x, a.y, a.z), Vector3(-b.x, b.y, b.z), Vector3(-c.x, c.y, c.z), Vector3(-d.x, d.y, d.z), 0.075)
    left.material_override = material
    parent.add_child(left)

func _make_solid_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, thickness: float) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var a_bottom := a - Vector3.UP * thickness
    var b_bottom := b - Vector3.UP * thickness
    var c_bottom := c - Vector3.UP * thickness
    var d_bottom := d - Vector3.UP * thickness
    st.add_vertex(a)
    st.add_vertex(b)
    st.add_vertex(c)
    st.add_vertex(a)
    st.add_vertex(c)
    st.add_vertex(d)
    st.add_vertex(a_bottom)
    st.add_vertex(c_bottom)
    st.add_vertex(b_bottom)
    st.add_vertex(a_bottom)
    st.add_vertex(d_bottom)
    st.add_vertex(c_bottom)
    st.add_vertex(a)
    st.add_vertex(a_bottom)
    st.add_vertex(b_bottom)
    st.add_vertex(a)
    st.add_vertex(b_bottom)
    st.add_vertex(b)
    st.add_vertex(b)
    st.add_vertex(b_bottom)
    st.add_vertex(c_bottom)
    st.add_vertex(b)
    st.add_vertex(c_bottom)
    st.add_vertex(c)
    st.add_vertex(c)
    st.add_vertex(c_bottom)
    st.add_vertex(d_bottom)
    st.add_vertex(c)
    st.add_vertex(d_bottom)
    st.add_vertex(d)
    st.add_vertex(d)
    st.add_vertex(d_bottom)
    st.add_vertex(a_bottom)
    st.add_vertex(d)
    st.add_vertex(a_bottom)
    st.add_vertex(a)
    st.generate_normals()
    return st.commit()
