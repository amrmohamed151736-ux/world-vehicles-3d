extends Node3D

const CAR_SCRIPT = preload("res://scripts/vehicle/arcade_car.gd")
const WORLD_SCRIPT = preload("res://scripts/world/world_builder.gd")
const HUD_SCRIPT = preload("res://scripts/ui/touch_hud.gd")

var _car
var _hud
var _camera: Camera3D
var _environment: Environment
var _spawn_transform := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.88, 20.0))
var _camera_mode := 0
var _muted := false

func _ready() -> void:
    _create_environment()
    var world = WORLD_SCRIPT.new()
    world.name = "GeneratedCity"
    add_child(world)
    world.build_world()

    _car = CAR_SCRIPT.new()
    _car.name = "SportsCar"
    _car.global_transform = _spawn_transform
    add_child(_car)

    _create_camera()
    _create_hud()

func _process(delta: float) -> void:
    if _car == null or _camera == null:
        return
    _update_camera(delta)
    _hud.set_telemetry(_car.linear_velocity.length() * 3.6)

func _create_environment() -> void:
    _environment = Environment.new()
    _environment.background_mode = Environment.BG_SKY
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color(0.15, 0.43, 0.78)
    sky_material.sky_horizon_color = Color(0.74, 0.86, 0.96)
    sky_material.ground_bottom_color = Color(0.30, 0.35, 0.26)
    sky_material.ground_horizon_color = Color(0.66, 0.71, 0.63)
    sky_material.sun_angle_max = 22.0
    var sky := Sky.new()
    sky.sky_material = sky_material
    _environment.sky = sky
    _environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    _environment.ambient_light_color = Color(0.72, 0.79, 0.88)
    _environment.ambient_light_energy = 0.72
    _environment.glow_enabled = false
    _environment.fog_enabled = false
    _environment.ssao_enabled = false
    _environment.ssr_enabled = false
    _environment.adjustment_enabled = false
    _environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC

    var world_environment := WorldEnvironment.new()
    world_environment.name = "WorldEnvironment"
    world_environment.environment = _environment
    add_child(world_environment)

    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_color = Color(1.0, 0.91, 0.78)
    sun.light_energy = 1.22
    sun.shadow_enabled = true
    sun.shadow_blur = 1.0
    sun.directional_shadow_max_distance = 70.0
    add_child(sun)

func _create_camera() -> void:
    _camera = Camera3D.new()
    _camera.name = "ChaseCamera"
    _camera.current = true
    _camera.near = 0.2
    _camera.far = 1500.0
    _camera.fov = 72.0
    _camera.position = Vector3(0.0, 4.2, 8.0)
    add_child(_camera)
    _camera.global_position = _car.global_position + Vector3(0.0, 4.2, 8.0)
    _camera.look_at(_car.global_position + Vector3(0.0, 0.8, 0.0), Vector3.UP)

func _create_hud() -> void:
    _hud = HUD_SCRIPT.new()
    _hud.name = "TouchHUD"
    add_child(_hud)
    _hud.controls_changed.connect(_on_controls_changed)
    _hud.camera_requested.connect(_cycle_camera)
    _hud.reset_requested.connect(_reset_car)
    _hud.mute_requested.connect(_set_muted)
    _hud.glow_requested.connect(_set_glow)
    _hud.fog_requested.connect(_set_fog)
    _hud.set_fx_state(false, false)

func _on_controls_changed(state: Dictionary) -> void:
    _car.set_controls(state)

func _cycle_camera() -> void:
    _camera_mode = (_camera_mode + 1) % 3

func _update_camera(delta: float) -> void:
    var offset := Vector3(0.0, 4.4, 8.7)
    if _camera_mode == 1:
        offset = Vector3(0.0, 2.55, 4.35)
    elif _camera_mode == 2:
        offset = Vector3(0.0, 1.30, -0.35)

    var desired_position: Vector3 = _car.global_transform * offset
    var look_target := _car.global_position + Vector3(0.0, 0.8, 0.0)
    if _camera_mode == 2:
        look_target = _car.global_position + (-_car.global_transform.basis.z * 18.0) + Vector3(0.0, 0.25, 0.0)
    var follow_weight := 1.0 - exp(-5.8 * delta)
    _camera.global_position = _camera.global_position.lerp(desired_position, follow_weight)
    _camera.look_at(look_target, Vector3.UP)
    var turbo := bool(_car.get("turbo_active"))
    var desired_fov := 82.0 if turbo else 72.0
    _camera.fov = lerpf(_camera.fov, desired_fov, 1.0 - exp(-3.5 * delta))

func _reset_car() -> void:
    _car.global_transform = _spawn_transform
    _car.linear_velocity = Vector3.ZERO
    _car.angular_velocity = Vector3.ZERO
    _car.rotation = Vector3.ZERO
    _car.sleeping = false
    _camera.global_position = _car.global_position + Vector3(0.0, 4.4, 8.7)

func _set_muted(enabled: bool) -> void:
    _muted = enabled
    var master_bus := AudioServer.get_bus_index("Master")
    if master_bus >= 0:
        AudioServer.set_bus_mute(master_bus, _muted)

func _set_glow(enabled: bool) -> void:
    _environment.glow_enabled = enabled

func _set_fog(enabled: bool) -> void:
    _environment.fog_enabled = enabled
    _environment.fog_light_color = Color(0.66, 0.78, 0.91)
    _environment.fog_density = 0.0024 if enabled else 0.0
