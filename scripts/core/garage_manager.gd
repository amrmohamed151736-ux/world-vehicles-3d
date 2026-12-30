extends Node
class_name GarageManager

const GarageHudScene = preload("res://ui/garage_hud.tscn")
const SAVE_PATH: String = "user://garage_save.json"

var _save_data: Dictionary = {}
var _garage_ui: Control
var _paused_vehicle
var _garage_layer: CanvasLayer


func bind_canvas_layer(layer: CanvasLayer) -> void:
    _garage_layer = layer


func _ready() -> void:
    load_storage()


func load_storage() -> void:
    _save_data.clear()
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        push_warning("Garage save could not be opened.")
        return
    var parser := JSON.new()
    if parser.parse(file.get_as_text()) != OK:
        push_warning("Garage save contains invalid JSON; stock tuning will be used.")
        return
    if typeof(parser.data) == TYPE_DICTIONARY:
        _save_data = parser.data


func apply_saved(vehicle: Variant) -> void:
    if not is_instance_valid(vehicle) or not vehicle.has_method("set_garage_upgrades"):
        return
    var vehicle_id: String = str(vehicle.vehicle_id)
    var upgrades: Dictionary = _save_data.get(vehicle_id, _default_upgrades(vehicle))
    vehicle.set_garage_upgrades(upgrades)


func open_for(vehicle: Variant) -> void:
    if not is_instance_valid(vehicle):
        return
    if is_instance_valid(_garage_ui):
        return

    _paused_vehicle = vehicle
    if _paused_vehicle.has_method("set_active"):
        _paused_vehicle.set_active(false)

    if not is_instance_valid(_garage_layer):
        push_error("GarageLayer is missing; garage overlay was not opened.")
        _paused_vehicle.set_active(true)
        _paused_vehicle = null
        return

    _garage_ui = GarageHudScene.instantiate()
    _garage_ui.name = "GarageHUD"
    _garage_ui.process_mode = Node.PROCESS_MODE_ALWAYS
    _garage_layer.add_child(_garage_ui)
    _garage_ui.upgrades_changed.connect(_on_upgrades_changed)
    _garage_ui.close_requested.connect(_close_garage)
    _garage_ui.configure(
        str(vehicle.vehicle_id),
        str(vehicle.vehicle_type),
        vehicle.get_garage_upgrades(),
        vehicle.stock_vehicle_data
    )


func _on_upgrades_changed(upgrades: Dictionary) -> void:
    if not is_instance_valid(_paused_vehicle):
        return
    _paused_vehicle.set_garage_upgrades(upgrades)
    _save_data[str(_paused_vehicle.vehicle_id)] = upgrades.duplicate(true)
    _write_save()


func _close_garage() -> void:
    if is_instance_valid(_paused_vehicle) and _paused_vehicle.has_method("set_active"):
        _paused_vehicle.set_active(true)
    _paused_vehicle = null
    if is_instance_valid(_garage_ui):
        _garage_ui.queue_free()
    _garage_ui = null


func _default_upgrades(vehicle: Variant) -> Dictionary:
    var stock_paint: String = str(vehicle.stock_vehicle_data.get("stock_paint_color", "d83b32"))
    return {
        "engine_level": 1,
        "turbo_level": 0,
        "handling_level": 1,
        "paint_color": stock_paint.trim_prefix("#")
    }


func _write_save() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_warning("Garage tuning could not be saved.")
        return
    file.store_string(JSON.stringify(_save_data, "\t"))
