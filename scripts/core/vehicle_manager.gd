extends Node3D
class_name VehicleManager

const VehicleCatalog = preload("res://scripts/vehicles/vehicle_catalog.gd")
const SportsCarScript = preload("res://scripts/vehicles/sports_car.gd")
const SuperbikeScript = preload("res://scripts/vehicles/superbike.gd")
const FighterJetScript = preload("res://scripts/vehicles/fighter_jet.gd")
const TrainingTargetScript = preload("res://scripts/vehicles/training_target.gd")
const GarageManagerScript = preload("res://scripts/core/garage_manager.gd")

var vehicles: Array = []
var active_vehicle
var active_vehicle_index: int = 0
var hud: TouchHUD
var garage_manager
var orbit_camera: OrbitCamera
var _pulse_timer: float = 0.0
var _guided_key_was_down: bool = false
var _audio_muted: bool = false


func _ready() -> void:
    var camera_node := get_parent().get_node_or_null("OrbitCamera")
    if camera_node is OrbitCamera:
        orbit_camera = camera_node

    hud = get_node_or_null("../HUDLayer/TouchHUD") as TouchHUD
    if hud == null:
        push_error("Startup failed: HUDLayer/TouchHUD is missing from scenes/main.tscn.")
        set_process(false)
        set_physics_process(false)
        return

    garage_manager = GarageManagerScript.new()
    garage_manager.name = "GarageManager"
    add_child(garage_manager)
    garage_manager.bind_canvas_layer(get_node_or_null("../GarageLayer") as CanvasLayer)

    _spawn_vehicles()
    _spawn_training_targets()
    hud.switch_vehicle_requested.connect(switch_next_vehicle)
    hud.guidance_requested.connect(_launch_guided_training_orb)
    hud.garage_requested.connect(_open_garage)
    hud.mute_requested.connect(_on_mute_toggled)

    if not vehicles.is_empty():
        _activate_vehicle(0)


func _process(delta: float) -> void:
    if not is_instance_valid(active_vehicle) or not is_instance_valid(hud):
        return

    var next_controls: Dictionary = hud.get_control_state()
    var jet_mode: bool = str(active_vehicle.vehicle_type) == "air_vehicle"
    if jet_mode:
        var pitch_input: float = 0.0
        var roll_input: float = 0.0
        if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
            pitch_input += 1.0
        if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
            pitch_input -= 1.0
        if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
            roll_input -= 1.0
        if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
            roll_input += 1.0
        next_controls["pitch"] = clampf(float(next_controls.get("pitch", 0.0)) + pitch_input, -1.0, 1.0)
        next_controls["roll"] = clampf(float(next_controls.get("roll", 0.0)) + roll_input, -1.0, 1.0)
        if Input.is_key_pressed(KEY_SPACE):
            next_controls["throttle"] = 1.0
    else:
        var steer_input: float = 0.0
        if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
            steer_input -= 1.0
        if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
            steer_input += 1.0
        next_controls["steer"] = clampf(float(next_controls.get("steer", 0.0)) + steer_input, -1.0, 1.0)
        if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
            next_controls["throttle"] = 1.0
        if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SPACE):
            next_controls["brake"] = 1.0

    if Input.is_key_pressed(KEY_SHIFT):
        next_controls["boost"] = true
    active_vehicle.set_controls(next_controls)

    var pulse_down: bool = jet_mode and (
        bool(next_controls.get("pulse", false)) or Input.is_key_pressed(KEY_F)
    )
    if pulse_down:
        _pulse_timer -= delta
        if _pulse_timer <= 0.0:
            if active_vehicle.has_method("fire_training_pulse"):
                active_vehicle.fire_training_pulse()
            _pulse_timer = 0.115
    else:
        _pulse_timer = 0.0

    var guided_down: bool = jet_mode and Input.is_key_pressed(KEY_E)
    if guided_down and not _guided_key_was_down:
        _launch_guided_training_orb()
    _guided_key_was_down = guided_down

    if orbit_camera != null:
        orbit_camera.set_follow_target(active_vehicle, active_vehicle.get_camera_distance(), active_vehicle.get_camera_height())
    hud.update_telemetry(
        active_vehicle.get_speed_kmh(),
        active_vehicle.get_altitude_m(),
        active_vehicle.get_boost_ratio(),
        str(active_vehicle.vehicle_data.get("display_name", active_vehicle.vehicle_id)),
        jet_mode
    )


func _spawn_vehicles() -> void:
    var all_data: Dictionary = VehicleCatalog.load_all_vehicle_data()
    var spawn_specs: Array[Dictionary] = [
        {"id": "sports_car", "script": SportsCarScript, "position": Vector3(-3.2, 0.2, 22.0)},
        {"id": "superbike", "script": SuperbikeScript, "position": Vector3(3.2, 0.2, 22.0)},
        {"id": "fighter_jet", "script": FighterJetScript, "position": Vector3(42.0, 0.2, 42.0)}
    ]
    for spec in spawn_specs:
        var vehicle_id: String = str(spec["id"])
        if not all_data.has(vehicle_id):
            push_warning("Vehicle definition is missing: %s" % vehicle_id)
            continue
        var vehicle_script: Script = spec["script"]
        var vehicle: Variant = vehicle_script.new()
        vehicle.configure(all_data[vehicle_id])
        vehicle.position = spec["position"]
        vehicle.name = vehicle_id.capitalize()
        add_child(vehicle)
        garage_manager.apply_saved(vehicle)
        vehicle.set_audio_muted(_audio_muted)
        vehicle.set_active(false)
        vehicles.append(vehicle)


func _spawn_training_targets() -> void:
    var target_positions: Array[Vector3] = [
        Vector3(42.0, 7.0, 4.0),
        Vector3(33.0, 13.0, -34.0),
        Vector3(53.0, 3.5, -58.0),
        Vector3(18.0, 2.0, -24.0)
    ]
    for index in range(target_positions.size()):
        var target: Node3D = TrainingTargetScript.new()
        target.name = "TrainingTarget_%02d" % index
        target.position = target_positions[index]
        add_child(target)


func _activate_vehicle(index: int) -> void:
    if vehicles.is_empty():
        return
    active_vehicle_index = posmod(index, vehicles.size())
    for vehicle in vehicles:
        vehicle.set_active(false)
        if vehicle.is_in_group("active_vehicle"):
            vehicle.remove_from_group("active_vehicle")
    active_vehicle = vehicles[active_vehicle_index]
    active_vehicle.add_to_group("active_vehicle")
    active_vehicle.set_audio_muted(_audio_muted)
    active_vehicle.set_active(true)

    var jet_mode: bool = str(active_vehicle.vehicle_type) == "air_vehicle"
    hud.set_vehicle_mode(jet_mode)
    if orbit_camera != null:
        orbit_camera.set_follow_target(active_vehicle, active_vehicle.get_camera_distance(), active_vehicle.get_camera_height())


func switch_next_vehicle() -> void:
    _activate_vehicle(active_vehicle_index + 1)


func _open_garage() -> void:
    if is_instance_valid(active_vehicle):
        garage_manager.open_for(active_vehicle)


func _on_mute_toggled(muted: bool) -> void:
    _audio_muted = muted
    for vehicle in vehicles:
        vehicle.set_audio_muted(muted)


func _launch_guided_training_orb() -> void:
    if is_instance_valid(active_vehicle) and active_vehicle.has_method("launch_guided_training_orb"):
        active_vehicle.launch_guided_training_orb()
