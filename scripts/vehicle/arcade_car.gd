extends RigidBody3D
class_name ArcadeCar3D

# Adapted from HaileNegash/godot4-vehicle-framework (MIT).
# Pure GDScript implementation; no editor plugin or native extension is required.

@export_category("Arcade suspension")
@export var spring_stiffness: float = 65000.0
@export var damper_stiffness: float = 4600.0
@export var suspension_length: float = 0.74
@export var tire_radius: float = 0.34
@export var anti_roll_force: float = 15500.0

@export_category("Driving")
@export var max_engine_force: float = 13500.0
@export var max_speed_mps: float = 55.0
@export var turbo_speed_mps: float = 68.0
@export var braking_force: float = 11500.0
@export var max_steer_angle: float = 0.48
@export var side_grip: float = 1.05
@export var steering_speed: float = 4.8

var turbo_active: bool = false
var current_speed_kmh: float = 0.0
var engine_rpm_ratio: float = 0.0
var _controls: Dictionary = {"steer": 0.0, "throttle": 0.0, "brake": 0.0, "turbo": false}
var _rays: Array[RayCast3D] = []
var _wheel_pivots: Array[Node3D] = []
var _wheel_base_positions: Array[Vector3] = []
var _wheel_spin: float = 0.0
var _smooth_steer: float = 0.0
var _engine_sound: AudioStreamPlayer3D
var _audio_phase: float = 0.0
var _turbo_particles: Array[CPUParticles3D] = []
var _brake_material: StandardMaterial3D

func _ready() -> void:
    mass = 1180.0
    center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
    center_of_mass = Vector3(0.0, -0.28, 0.0)
    linear_damp = 0.16
    angular_damp = 2.35
    continuous_cd = true
    can_sleep = false
    _install_keyboard_actions()
    _build_collision()
    _build_suspension_and_wheels()
    _build_car_body()
    _build_lights_and_exhaust()
    _build_engine_audio()

func set_controls(state: Dictionary) -> void:
    _controls = state.duplicate()

func get_speed_kmh() -> float:
    return current_speed_kmh

func _install_keyboard_actions() -> void:
    _ensure_key_action("drive_forward", [KEY_W, KEY_UP])
    _ensure_key_action("drive_reverse", [KEY_S, KEY_DOWN])
    _ensure_key_action("drive_left", [KEY_A, KEY_LEFT])
    _ensure_key_action("drive_right", [KEY_D, KEY_RIGHT])
    _ensure_key_action("drive_turbo", [KEY_E])

func _ensure_key_action(action_name: String, key_codes: Array) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name, 0.2)
        for key_code in key_codes:
            var event := InputEventKey.new()
            event.physical_keycode = int(key_code)
            InputMap.action_add_event(action_name, event)

func _build_collision() -> void:
    var collision := CollisionShape3D.new()
    collision.name = "ChassisCollision"
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.78, 0.58, 3.55)
    collision.shape = shape
    collision.position = Vector3(0.0, 0.27, 0.0)
    add_child(collision)

func _build_suspension_and_wheels() -> void:
    var positions: Array[Vector3] = [
        Vector3(-0.82, -0.12, -1.20),
        Vector3(0.82, -0.12, -1.20),
        Vector3(-0.82, -0.12, 1.20),
        Vector3(0.82, -0.12, 1.20)
    ]
    for i in range(4):
        var ray := RayCast3D.new()
        ray.name = ["FrontLeftRay", "FrontRightRay", "RearLeftRay", "RearRightRay"][i]
        ray.position = positions[i]
        ray.target_position = Vector3(0.0, -(suspension_length + tire_radius + 0.28), 0.0)
        ray.enabled = true
        ray.collision_mask = 1
        ray.collide_with_areas = false
        ray.collide_with_bodies = true
        add_child(ray)
        _rays.append(ray)

        var pivot := Node3D.new()
        pivot.name = ["FrontLeftWheel", "FrontRightWheel", "RearLeftWheel", "RearRightWheel"][i]
        pivot.position = positions[i]
        add_child(pivot)
        _wheel_pivots.append(pivot)
        _wheel_base_positions.append(positions[i])

        var tire := MeshInstance3D.new()
        tire.name = "Tire"
        var tire_mesh := CylinderMesh.new()
        tire_mesh.top_radius = tire_radius
        tire_mesh.bottom_radius = tire_radius
        tire_mesh.height = 0.24
        tire_mesh.radial_segments = 28
        tire_mesh.rings = 1
        tire.mesh = tire_mesh
        tire.rotation.z = PI * 0.5
        var rubber := StandardMaterial3D.new()
        rubber.albedo_color = Color(0.025, 0.03, 0.035)
        rubber.roughness = 0.94
        tire.material_override = rubber
        pivot.add_child(tire)

        var rim := MeshInstance3D.new()
        rim.name = "AlloyRim"
        var rim_mesh := CylinderMesh.new()
        rim_mesh.top_radius = 0.19
        rim_mesh.bottom_radius = 0.19
        rim_mesh.height = 0.255
        rim_mesh.radial_segments = 24
        rim.mesh = rim_mesh
        rim.rotation.z = PI * 0.5
        var alloy := StandardMaterial3D.new()
        alloy.albedo_color = Color(0.48, 0.57, 0.64)
        alloy.metallic = 0.88
        alloy.roughness = 0.24
        rim.material_override = alloy
        pivot.add_child(rim)

        var hub := MeshInstance3D.new()
        var hub_mesh := CylinderMesh.new()
        hub_mesh.top_radius = 0.075
        hub_mesh.bottom_radius = 0.075
        hub_mesh.height = 0.27
        hub.mesh = hub_mesh
        hub.rotation.z = PI * 0.5
        var hub_mat := StandardMaterial3D.new()
        hub_mat.albedo_color = Color(0.08, 0.10, 0.12)
        hub_mat.metallic = 0.8
        hub.material_override = hub_mat
        pivot.add_child(hub)

func _build_car_body() -> void:
    var albedo := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    albedo.fill(Color(0.025, 0.28, 0.72, 1.0))
    var normal := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    normal.fill(Color(0.5, 0.5, 1.0, 1.0))
    var roughness := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    roughness.fill(Color(0.19, 0.19, 0.19, 1.0))
    var metallic := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    metallic.fill(Color(0.78, 0.78, 0.78, 1.0))

    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color.WHITE
    paint.albedo_texture = ImageTexture.create_from_image(albedo)
    paint.normal_enabled = true
    paint.normal_texture = ImageTexture.create_from_image(normal)
    paint.normal_scale = 0.18
    paint.roughness = 0.19
    paint.roughness_texture = ImageTexture.create_from_image(roughness)
    paint.metallic = 0.78
    paint.metallic_texture = ImageTexture.create_from_image(metallic)
    paint.clearcoat_enabled = true
    paint.clearcoat = 0.8
    paint.clearcoat_roughness = 0.12

    _add_box(self, Vector3(1.78, 0.48, 3.48), paint, Vector3(0.0, 0.34, 0.0), "LowerChassis")
    _add_box(self, Vector3(1.68, 0.22, 1.08), paint, Vector3(0.0, 0.56, -1.12), "LongHood")
    _add_box(self, Vector3(1.64, 0.20, 0.88), paint, Vector3(0.0, 0.55, 1.26), "RearDeck")
    _add_box(self, Vector3(1.30, 0.66, 1.62), paint, Vector3(0.0, 0.86, 0.02), "RoofAndCabin")

    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.012, 0.055, 0.085, 0.91)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.metallic = 0.34
    glass.roughness = 0.10
    _add_box(self, Vector3(1.32, 0.48, 0.08), glass, Vector3(0.0, 0.90, -0.77), "FrontWindshield")
    _add_box(self, Vector3(1.32, 0.43, 0.07), glass, Vector3(0.0, 0.91, 0.83), "RearWindow")
    _add_box(self, Vector3(0.07, 0.39, 0.92), glass, Vector3(-0.80, 0.88, 0.02), "LeftTintedWindow")
    _add_box(self, Vector3(0.07, 0.39, 0.92), glass, Vector3(0.80, 0.88, 0.02), "RightTintedWindow")

    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.025, 0.032, 0.04)
    dark.metallic = 0.6
    dark.roughness = 0.3
    _add_box(self, Vector3(1.88, 0.16, 0.22), dark, Vector3(0.0, 0.30, -1.82), "FrontSplitter")
    _add_box(self, Vector3(1.92, 0.13, 0.24), dark, Vector3(0.0, 0.62, 1.72), "RearSpoilerBlade")
    _add_box(self, Vector3(0.10, 0.38, 0.10), dark, Vector3(-0.60, 0.52, 1.66), "SpoilerLeftSupport")
    _add_box(self, Vector3(0.10, 0.38, 0.10), dark, Vector3(0.60, 0.52, 1.66), "SpoilerRightSupport")
    _add_box(self, Vector3(0.14, 0.12, 0.25), paint, Vector3(-0.92, 0.72, -0.42), "LeftMirror")
    _add_box(self, Vector3(0.14, 0.12, 0.25), paint, Vector3(0.92, 0.72, -0.42), "RightMirror")

func _build_lights_and_exhaust() -> void:
    var head_material := _emissive_material(Color(0.72, 0.91, 1.0), 3.2)
    _add_box(self, Vector3(0.42, 0.13, 0.08), head_material, Vector3(-0.58, 0.48, -1.79), "LeftHeadlight")
    _add_box(self, Vector3(0.42, 0.13, 0.08), head_material, Vector3(0.58, 0.48, -1.79), "RightHeadlight")

    _brake_material = _emissive_material(Color(1.0, 0.018, 0.012), 2.1)
    _add_box(self, Vector3(0.56, 0.13, 0.07), _brake_material, Vector3(-0.55, 0.48, 1.78), "LeftTailLight")
    _add_box(self, Vector3(0.56, 0.13, 0.07), _brake_material, Vector3(0.55, 0.48, 1.78), "RightTailLight")

    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color(0.20, 0.23, 0.26)
    metal.metallic = 0.93
    metal.roughness = 0.22
    for x in [-0.43, 0.43]:
        var exhaust := MeshInstance3D.new()
        var pipe := CylinderMesh.new()
        pipe.top_radius = 0.075
        pipe.bottom_radius = 0.075
        pipe.height = 0.38
        exhaust.mesh = pipe
        exhaust.rotation.x = PI * 0.5
        exhaust.position = Vector3(x, 0.14, 1.90)
        exhaust.material_override = metal
        add_child(exhaust)

        var flame := CPUParticles3D.new()
        flame.name = "TurboFlame"
        flame.amount = 18
        flame.lifetime = 0.24
        flame.explosiveness = 0.12
        flame.emitting = false
        flame.direction = Vector3(0.0, 0.0, 1.0)
        flame.spread = 16.0
        flame.initial_velocity_min = 2.5
        flame.initial_velocity_max = 6.0
        flame.gravity = Vector3.ZERO
        flame.scale_amount_min = 0.22
        flame.scale_amount_max = 0.5
        flame.color = Color(1.0, 0.38, 0.055, 0.94)
        var flame_mesh := SphereMesh.new()
        flame_mesh.radius = 0.075
        flame_mesh.height = 0.15
        flame_mesh.material = _emissive_material(Color(1.0, 0.25, 0.025), 4.2)
        flame.mesh = flame_mesh
        flame.position = Vector3(x, 0.14, 2.00)
        add_child(flame)
        _turbo_particles.append(flame)

func _build_engine_audio() -> void:
    _engine_sound = AudioStreamPlayer3D.new()
    _engine_sound.name = "EngineAudio"
    _engine_sound.unit_size = 18.0
    _engine_sound.max_distance = 50.0
    var generator := AudioStreamGenerator.new()
    generator.mix_rate = 22050.0
    generator.buffer_length = 0.14
    _engine_sound.stream = generator
    add_child(_engine_sound)
    _engine_sound.play()

func _physics_process(delta: float) -> void:
    var keyboard_steer := Input.get_action_strength("drive_right") - Input.get_action_strength("drive_left")
    var keyboard_throttle := Input.get_action_strength("drive_forward")
    var keyboard_brake := Input.get_action_strength("drive_reverse")
    var steer_input := clampf(float(_controls.get("steer", 0.0)) + keyboard_steer, -1.0, 1.0)
    var throttle_input := clampf(float(_controls.get("throttle", 0.0)) + keyboard_throttle, 0.0, 1.0)
    var brake_input := maxf(float(_controls.get("brake", 0.0)), keyboard_brake)
    turbo_active = bool(_controls.get("turbo", false)) or Input.is_action_pressed("drive_turbo")
    _smooth_steer = move_toward(_smooth_steer, steer_input, steering_speed * delta)

    var car_forward := -global_transform.basis.z
    var forward_speed := linear_velocity.dot(car_forward)
    current_speed_kmh = linear_velocity.length() * 3.6
    var active_limit := turbo_speed_mps if turbo_active else max_speed_mps
    var speed_factor := clampf(1.0 - absf(forward_speed) / active_limit, 0.08, 1.0)
    var drive_command := throttle_input
    if brake_input > 0.05 and absf(forward_speed) < 1.0 and throttle_input < 0.1:
        drive_command = -brake_input * 0.58
    _wheel_spin += (forward_speed / maxf(tire_radius, 0.1)) * delta

    var compressions: Array[float] = [0.0, 0.0, 0.0, 0.0]
    for i in range(4):
        var ray := _rays[i]
        ray.force_raycast_update()
        if ray.is_colliding():
            var distance := ray.global_position.distance_to(ray.get_collision_point())
            compressions[i] = maxf(0.0, suspension_length - distance)

    var front_roll := (compressions[0] - compressions[1]) * anti_roll_force
    var rear_roll := (compressions[2] - compressions[3]) * anti_roll_force

    for i in range(4):
        var ray := _rays[i]
        var wheel := _wheel_pivots[i]
        var is_front := i < 2
        var steer_angle := _smooth_steer * max_steer_angle if is_front else 0.0
        ray.rotation.y = steer_angle
        var wheel_forward := -ray.global_transform.basis.z
        var wheel_right := ray.global_transform.basis.x

        if ray.is_colliding():
            var hit_point := ray.get_collision_point()
            var hit_normal := ray.get_collision_normal()
            var wheel_offset := ray.global_position - global_position
            var wheel_velocity := linear_velocity + angular_velocity.cross(wheel_offset)
            var normal_velocity := hit_normal.dot(wheel_velocity)
            var distance := ray.global_position.distance_to(hit_point)
            var compression := suspension_length - distance
            var spring_force := compression * spring_stiffness - normal_velocity * damper_stiffness
            if i == 0:
                spring_force += front_roll
            elif i == 1:
                spring_force -= front_roll
            elif i == 2:
                spring_force += rear_roll
            else:
                spring_force -= rear_roll
            spring_force = maxf(0.0, spring_force)
            var suspension_force := hit_normal * spring_force

            var drive_force := wheel_forward * drive_command * max_engine_force * speed_factor * 0.25
            drive_force.y = 0.0
            var braking := Vector3.ZERO
            if brake_input > 0.0 and absf(forward_speed) > 1.0:
                braking = -car_forward * signf(forward_speed) * braking_force * brake_input * 0.25

            var lateral_velocity := wheel_right.dot(wheel_velocity)
            var grip_fade := lerpf(side_grip, side_grip * 0.46, clampf(absf(forward_speed) / active_limit, 0.0, 1.0))
            var lateral_force := wheel_right * (-lateral_velocity * mass * grip_fade)
            lateral_force.y = 0.0
            apply_force(suspension_force + drive_force + braking + lateral_force, wheel_offset)

            var target_y := to_local(hit_point).y + tire_radius
            wheel.position.y = lerpf(wheel.position.y, target_y, 1.0 - exp(-17.0 * delta))
        else:
            var droop_y := _wheel_base_positions[i].y - suspension_length
            wheel.position.y = lerpf(wheel.position.y, droop_y, 1.0 - exp(-9.0 * delta))

        wheel.position.x = _wheel_base_positions[i].x
        wheel.position.z = _wheel_base_positions[i].z
        wheel.rotation = Vector3(_wheel_spin, steer_angle, 0.0)

    if _brake_material != null:
        _brake_material.emission_energy_multiplier = 5.0 if brake_input > 0.05 else 2.1
    for particles in _turbo_particles:
        particles.emitting = turbo_active

    engine_rpm_ratio = clampf(absf(forward_speed) / active_limit, 0.0, 1.0)
    if _engine_sound != null and _engine_sound.playing:
        var target_pitch := 0.86 + engine_rpm_ratio * 1.65 + (0.22 if turbo_active else 0.0)
        _engine_sound.pitch_scale = lerpf(_engine_sound.pitch_scale, target_pitch, 1.0 - exp(-4.5 * delta))
        var playback := _engine_sound.get_stream_playback() as AudioStreamGeneratorPlayback
        if playback != null:
            var available := playback.get_frames_available()
            if available > 0:
                var samples := PackedVector2Array()
                samples.resize(available)
                var frequency := 48.0 + engine_rpm_ratio * 112.0
                for frame in range(available):
                    var sample := (sin(_audio_phase) + sin(_audio_phase * 2.01) * 0.28) * 0.055
                    samples[frame] = Vector2(sample, sample)
                    _audio_phase = fposmod(_audio_phase + TAU * frequency / 22050.0, TAU)
                playback.push_buffer(samples)

func _add_box(parent: Node3D, size: Vector3, material: Material, local_position: Vector3, node_name: String) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var box := BoxMesh.new()
    box.size = size
    instance.mesh = box
    instance.material_override = material
    instance.position = local_position
    parent.add_child(instance)
    return instance

func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = energy
    return material
