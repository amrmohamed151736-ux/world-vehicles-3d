extends CharacterBody3D
class_name VehicleBase

const VehicleAudioScript = preload("res://scripts/core/vehicle_audio.gd")
const VehicleCatalog = preload("res://scripts/vehicles/vehicle_catalog.gd")

var vehicle_id: String = ""
var vehicle_type: String = "ground_vehicle"
var vehicle_data: Dictionary = {}
var stock_vehicle_data: Dictionary = {}
var controls: Dictionary = {}
var visual_root: Node3D
var vehicle_audio
var boost_charge: float = 1.0
var boost_active: bool = false
var garage_upgrades: Dictionary = {
    "engine_level": 1,
    "turbo_level": 0,
    "handling_level": 1,
    "paint_color": "d83b32"
}
var _signed_speed_mps: float = 0.0
var _ground_height: float = 0.2
var _paint_color: Color = Color("#d83b32")
var _audio_muted: bool = false


func configure(definition: Dictionary) -> void:
    stock_vehicle_data = definition.duplicate(true)
    vehicle_data = definition.duplicate(true)
    vehicle_id = str(vehicle_data.get("id", "vehicle"))
    vehicle_type = str(vehicle_data.get("category", "ground_vehicle"))


func set_controls(next_controls: Dictionary) -> void:
    controls = next_controls.duplicate()


func set_active(active: bool) -> void:
    set_process(active)
    set_physics_process(active)
    if is_instance_valid(vehicle_audio):
        vehicle_audio.set_enabled(active)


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


func get_garage_upgrades() -> Dictionary:
    return garage_upgrades.duplicate(true)


func set_audio_muted(muted: bool) -> void:
    _audio_muted = muted
    if is_instance_valid(vehicle_audio):
        vehicle_audio.set_muted(muted)


func set_garage_upgrades(upgrades: Dictionary) -> void:
    garage_upgrades = {
        "engine_level": clampi(int(upgrades.get("engine_level", 1)), 1, 5),
        "turbo_level": clampi(int(upgrades.get("turbo_level", 0)), 0, 5),
        "handling_level": clampi(int(upgrades.get("handling_level", 1)), 1, 5),
        "paint_color": str(upgrades.get("paint_color", stock_vehicle_data.get("stock_paint_color", "d83b32")))
    }
    _rebuild_tuned_stats()
    _apply_vehicle_paint()
    _apply_flame_tuning()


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

    vehicle_audio = VehicleAudioScript.new()
    vehicle_audio.name = "VehicleAudio"
    add_child(vehicle_audio)
    vehicle_audio.set_muted(_audio_muted)


func _process(_delta: float) -> void:
    if is_instance_valid(vehicle_audio):
        var speed_ratio: float = clampf(get_speed_kmh() / maxf(1.0, float(vehicle_data.get("max_speed_kmh", 300.0))), 0.0, 1.0)
        vehicle_audio.set_engine_state(speed_ratio, boost_active, float(controls.get("throttle", 0.0)))


func _rebuild_tuned_stats() -> void:
    vehicle_data = stock_vehicle_data.duplicate(true)

    var engine_level: int = int(garage_upgrades["engine_level"])
    var turbo_level: int = int(garage_upgrades["turbo_level"])
    var handling_level: int = int(garage_upgrades["handling_level"])

    var engine_multiplier: float = 1.0 + float(engine_level - 1) * 0.12
    var speed_multiplier: float = 1.0 + float(engine_level - 1) * 0.035
    vehicle_data["engine_power"] = float(stock_vehicle_data.get("engine_power", 15.0)) * engine_multiplier
    var flight_data: Dictionary = stock_vehicle_data.get("flight", {})
    var stock_speed: float = float(stock_vehicle_data.get("max_speed_kmh", flight_data.get("top_speed_kmh", 300.0)))
    vehicle_data["max_speed_kmh"] = stock_speed * speed_multiplier

    var turbo: Dictionary = stock_vehicle_data.get("turbo_boost", {}).duplicate(true)
    if not turbo.is_empty():
        turbo["power_multiplier"] = float(turbo.get("power_multiplier", 1.0)) * (1.0 + float(turbo_level) * 0.07)
        turbo["duration_s"] = float(turbo.get("duration_s", 4.0)) * (1.0 + float(turbo_level) * 0.045)
        vehicle_data["turbo_boost"] = turbo

    var handling_multiplier: float = 1.0 + float(handling_level - 1) * 0.1
    vehicle_data["grip"] = float(stock_vehicle_data.get("grip", 1.0)) * handling_multiplier
    var handling: Dictionary = stock_vehicle_data.get("handling", {}).duplicate(true)
    for key in ["pitch_rate", "roll_rate", "yaw_rate", "steering_response", "stability_assist"]:
        if handling.has(key):
            handling[key] = float(handling[key]) * handling_multiplier
    if not handling.is_empty():
        vehicle_data["handling"] = handling

    var paint_text: String = str(garage_upgrades["paint_color"])
    if not paint_text.begins_with("#"):
        paint_text = "#" + paint_text
    _paint_color = Color.from_string(paint_text, Color("#d83b32"))


func _apply_vehicle_paint() -> void:
    if is_instance_valid(visual_root):
        _paint_mesh_tree(visual_root)


func _paint_mesh_tree(node: Node) -> void:
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.material_override is StandardMaterial3D:
            var material := (mesh_instance.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
            if not _is_non_paint_surface(mesh_instance.name):
                material.albedo_color = _paint_color
            mesh_instance.material_override = material
        elif mesh_instance.mesh != null:
            for surface_index in range(mesh_instance.mesh.get_surface_count()):
                var material: Material = mesh_instance.get_surface_override_material(surface_index)
                if material == null:
                    material = mesh_instance.mesh.surface_get_material(surface_index)
                if material is StandardMaterial3D and not _is_non_paint_surface(mesh_instance.name):
                    var painted := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
                    painted.albedo_color = _paint_color
                    mesh_instance.set_surface_override_material(surface_index, painted)
    for child in node.get_children():
        _paint_mesh_tree(child)


func _is_non_paint_surface(node_name: String) -> bool:
    var lower_name: String = node_name.to_lower()
    return lower_name.contains("glass") or lower_name.contains("wheel") or lower_name.contains("tire") or lower_name.contains("cockpit") or lower_name.contains("canopy") or lower_name.contains("flame")


func _apply_flame_tuning() -> void:
    if is_instance_valid(visual_root):
        _tune_flame_tree(visual_root, int(garage_upgrades.get("turbo_level", 0)))


func _tune_flame_tree(node: Node, turbo_level: int) -> void:
    if node is CPUParticles3D and node.name == "BoostFlameParticles":
        var particles := node as CPUParticles3D
        particles.amount = 12 + turbo_level * 4
        particles.scale_amount_min = 0.2 + float(turbo_level) * 0.035
        particles.scale_amount_max = 0.42 + float(turbo_level) * 0.09
        particles.initial_velocity_max = 4.0 + float(turbo_level) * 0.7
    for child in node.get_children():
        _tune_flame_tree(child, turbo_level)


func _attach_optional_model() -> bool:
    var model_path: String = VehicleCatalog.get_optional_model_path(vehicle_data)
    if model_path.is_empty():
        return false

    var model_resource: Resource = load(model_path)
    if not model_resource is PackedScene:
        push_warning("Optional vehicle model is not a PackedScene: %s" % model_path)
        return false

    var model_instance: Node = (model_resource as PackedScene).instantiate()
    visual_root.add_child(model_instance)
    return true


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


func _drive_ground(delta: float, steer: float, throttle: float, brake: float, engine_power: float, max_speed_kmh: float, grip: float) -> void:
    var max_speed_mps: float = max_speed_kmh / 3.6
    var acceleration: float = maxf(1.0, engine_power)
    _signed_speed_mps += throttle * acceleration * delta
    if brake > 0.0:
        if _signed_speed_mps > 0.8:
            _signed_speed_mps = move_toward(_signed_speed_mps, 0.0, brake * acceleration * 1.65 * delta)
        else:
            _signed_speed_mps -= brake * acceleration * 0.45 * delta

    var reverse_limit: float = max_speed_mps * 0.18
    _signed_speed_mps = clampf(_signed_speed_mps, -reverse_limit, max_speed_mps)
    var speed_ratio: float = clampf(absf(_signed_speed_mps) / 9.0, 0.12, 1.0)
    var traction: float = clampf(grip, 0.35, 1.5)
    var steering_rate: float = lerpf(2.2, 1.02, speed_ratio)
    var steering_response: float = lerpf(0.32, 1.0, speed_ratio)
    rotate_y(-steer * steering_rate * steering_response * traction * delta)
    velocity = -global_basis.z * _signed_speed_mps
    velocity.y = 0.0
    move_and_slide()
    global_position.y = _ground_height


func _add_sphere(parent: Node3D, radius: float, mesh_scale: Vector3, color: Color, local_position: Vector3, node_name: String, roughness: float = 0.42, metallic: float = 0.08) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var sphere := SphereMesh.new()
    sphere.radius = radius
    sphere.height = radius * 2.0
    sphere.radial_segments = 24
    sphere.rings = 12
    instance.mesh = sphere
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    instance.material_override = material
    instance.scale = mesh_scale
    instance.position = local_position
    parent.add_child(instance)
    return instance


func _add_emissive_box(parent: Node3D, mesh_size: Vector3, color: Color, local_position: Vector3, node_name: String, energy: float = 3.0) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var box := BoxMesh.new()
    box.size = mesh_size
    instance.mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = energy
    instance.material_override = material
    instance.position = local_position
    parent.add_child(instance)
    return instance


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
    flame_material.emission_enabled = true
    flame_material.emission = Color(1.0, 0.28, 0.045, 1.0)
    flame_material.emission_energy_multiplier = 4.5
    sphere.material = flame_material
    particles.scale_amount_min = 0.32
    particles.scale_amount_max = 0.62
    particles.initial_velocity_min = 3.0
    particles.initial_velocity_max = 7.0
    particles.mesh = sphere
    particles.position = local_position
    parent.add_child(particles)
    return particles
