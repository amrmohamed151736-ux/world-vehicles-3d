extends CharacterBody3D
class_name VehicleBase

var vehicle_id: String = ""
var vehicle_type: String = "ground_vehicle"
var vehicle_data: Dictionary = {}
var controls: Dictionary = {}
var visual_root: Node3D
var boost_charge: float = 1.0
var boost_active: bool = false
var _signed_speed_mps: float = 0.0
var _ground_height: float = 0.2


func configure(definition: Dictionary) -> void:
    vehicle_data = definition.duplicate(true)
    vehicle_id = str(vehicle_data.get("id", "vehicle"))
    vehicle_type = str(vehicle_data.get("category", "ground_vehicle"))


func set_controls(next_controls: Dictionary) -> void:
    controls = next_controls.duplicate()


func set_active(active: bool) -> void:
    set_physics_process(active)


func get_speed_kmh() -> float:
    return absf(_signed_speed_mps) * 3.6


func get_altitude_m() -> float:
    return maxf(0.0, global_position.y)


func get_boost_ratio() -> float:
    return clampf(boost_charge, 0.0, 1.0)


func get_camera_distance() -> float:
    return 12.0


func get_camera_height() -> float:
    return 4.5


func get_camera_focus_height() -> float:
    return 0.9


func _ready() -> void:
    collision_layer = 0
    collision_mask = 0
    _ground_height = float(vehicle_data.get("spawn_height", 0.2))

    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.55
    capsule.height = 1.35
    collision.shape = capsule
    add_child(collision)

    visual_root = Node3D.new()
    visual_root.name = "VisualRoot"
    add_child(visual_root)


func _update_boost(delta: float) -> bool:
    var boost_config: Dictionary = vehicle_data.get("turbo_boost", {})
    var duration: float = maxf(0.1, float(boost_config.get("duration_s", 4.0)))
    var cooldown: float = maxf(0.1, float(boost_config.get("cooldown_s", 8.0)))
    var requested: bool = bool(controls.get("boost", false))
    var enabled: bool = bool(boost_config.get("enabled", true))

    boost_active = requested and enabled and boost_charge > 0.0
    if boost_active:
        boost_charge = maxf(0.0, boost_charge - delta / duration)
    else:
        boost_charge = minf(1.0, boost_charge + delta / cooldown)
    return boost_active


func _drive_ground(
    delta: float,
    steer: float,
    throttle: float,
    brake: float,
    engine_power: float,
    max_speed_kmh: float,
    grip: float
) -> void:
    var max_speed_mps: float = max_speed_kmh / 3.6
    var acceleration: float = maxf(1.0, engine_power)
    _signed_speed_mps += throttle * acceleration * delta

    if brake > 0.0:
        if _signed_speed_mps > 0.8:
            _signed_speed_mps = move_toward(
                _signed_speed_mps,
                0.0,
                brake * acceleration * 1.65 * delta
            )
        else:
            _signed_speed_mps -= brake * acceleration * 0.45 * delta

    var reverse_limit: float = max_speed_mps * 0.18
    _signed_speed_mps = clampf(_signed_speed_mps, -reverse_limit, max_speed_mps)

    var speed_ratio: float = clampf(absf(_signed_speed_mps) / 9.0, 0.12, 1.0)
    var traction: float = clampf(grip, 0.35, 1.5)
    var steering_rate: float = lerpf(1.7, 0.78, speed_ratio) * traction
    rotate_y(-steer * steering_rate * speed_ratio * delta)

    velocity = -global_basis.z * _signed_speed_mps
    velocity.y = 0.0
    move_and_slide()
    global_position.y = _ground_height


func _add_box(parent: Node3D, mesh_size: Vector3, color: Color, local_position: Vector3, node_name: String) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var box := BoxMesh.new()
    box.size = mesh_size
    instance.mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.72
    instance.material_override = material
    instance.position = local_position
    parent.add_child(instance)
    return instance


func _add_cylinder(parent: Node3D, radius: float, height: float, color: Color, local_position: Vector3, node_name: String) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = radius
    cylinder.bottom_radius = radius
    cylinder.height = height
    instance.mesh = cylinder
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.86
    instance.material_override = material
    instance.position = local_position
    instance.rotation.z = PI * 0.5
    parent.add_child(instance)
    return instance


func _add_safe_flame_particles(parent: Node3D, local_position: Vector3, particle_count: int = 18) -> CPUParticles3D:
    var particles := CPUParticles3D.new()
    particles.name = "BoostFlameParticles"
    particles.amount = particle_count
    particles.lifetime = 0.28
    particles.explosiveness = 0.08
    particles.emitting = false
    particles.direction = Vector3(0.0, 0.0, 1.0)
    particles.spread = 24.0
    particles.initial_velocity_min = 1.8
    particles.initial_velocity_max = 5.0
    particles.gravity = Vector3.ZERO
    particles.scale_amount_min = 0.25
    particles.scale_amount_max = 0.48
    particles.color = Color(1.0, 0.47, 0.12, 0.92)

    var sphere := SphereMesh.new()
    sphere.radius = 0.075
    sphere.height = 0.15
    var flame_material := StandardMaterial3D.new()
    flame_material.albedo_color = Color(1.0, 0.42, 0.08, 1.0)
    flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    sphere.material = flame_material
    particles.mesh = sphere
    particles.position = local_position
    parent.add_child(particles)
    return particles
