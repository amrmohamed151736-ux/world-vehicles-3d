extends CanvasLayer

var _controls: Control
var _buttons: Array[Button] = []
var _touch_index: Dictionary = {}
var _pressed_action_counts: Dictionary = {}
var _mouse_active := false
var _fps_label: Label
var _fps_elapsed := 0.0
const FPS_REFRESH_INTERVAL := 0.5

const BUTTON_NORMAL := Color(0.025, 0.055, 0.085, 0.82)
const BUTTON_PRESSED := Color(0.08, 0.28, 0.38, 0.96)
const BUTTON_BORDER := Color(0.38, 0.72, 0.88, 0.92)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_controls = $Controls
	_build_controls()
	_create_fps_label()


func _process(delta: float) -> void:
	var should_show := _should_show_hud()
	if visible != should_show:
		visible = should_show
		if not visible:
			_clear_all_touches()
	if visible and is_instance_valid(_fps_label):
		_fps_elapsed += delta
		if _fps_elapsed >= FPS_REFRESH_INTERVAL:
			_fps_elapsed = 0.0
			_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _create_fps_label() -> void:
	_fps_label = Label.new()
	_fps_label.name = "PerformanceFPS"
	_fps_label.text = "FPS: --"
	_fps_label.position = Vector2(14.0, 12.0)
	_fps_label.size = Vector2(120.0, 28.0)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_font_size_override("font_size", 18)
	_fps_label.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	_fps_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_fps_label.add_theme_constant_override("shadow_offset_x", 1)
	_fps_label.add_theme_constant_override("shadow_offset_y", 1)
	_controls.add_child(_fps_label)


func _should_show_hud() -> bool:
	if not is_instance_valid(global.player_car) or not is_instance_valid(global.ui_manager):
		return false
	var menu: Node = global.ui_manager.get_node_or_null("Menu")
	var garage: Node = global.ui_manager.get_node_or_null("Autoshop")
	if menu != null and menu.visible:
		return false
	if garage != null and garage.visible:
		return false
	return not global.player_in_autoshop


func _build_controls() -> void:
	_add_button("STEER_LEFT", "LEFT", 0.0, 1.0, 16.0, -108.0, 116.0, 92.0, ["left"])
	_add_button("STEER_RIGHT", "RIGHT", 0.0, 1.0, 140.0, -108.0, 116.0, 92.0, ["right"])
	_add_button("GAS", "GAS", 1.0, 1.0, -352.0, -108.0, 106.0, 92.0, ["forward"])
	_add_button("BRAKE_REV", "BRAKE\n/ REV", 1.0, 1.0, -238.0, -108.0, 106.0, 92.0, ["backward", "reverse"])
	_add_button("HANDBRAKE", "HAND\nBRAKE", 1.0, 1.0, -124.0, -108.0, 106.0, 92.0, ["handbrake"])
	_add_button("GARAGE", "GARAGE", 1.0, 0.0, -366.0, 12.0, 82.0, 48.0, [], "garage")
	_add_button("MAP", "MAP", 1.0, 0.0, -276.0, 12.0, 82.0, 48.0, [], "map")
	_add_button("CAMERA", "CAM", 1.0, 0.0, -186.0, 12.0, 82.0, 48.0, [], "camera")
	_add_button("RESET", "RESET", 1.0, 0.0, -96.0, 12.0, 82.0, 48.0, [], "reset")


func _add_button(node_name: String, label: String, ax: float, ay: float,
		left: float, top: float, width: float, height: float,
		actions: Array, utility: String = "") -> void:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.anchor_left = ax
	button.anchor_right = ax
	button.anchor_top = ay
	button.anchor_bottom = ay
	button.offset_left = left
	button.offset_top = top
	button.offset_right = left + width
	button.offset_bottom = top + height
	button.set_meta("actions", actions)
	button.set_meta("utility", utility)
	button.add_theme_font_size_override("font_size", 15 if width < 110.0 else 17)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = BUTTON_NORMAL
	normal.border_color = BUTTON_BORDER
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 4.0
	normal.content_margin_right = 4.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.055, 0.15, 0.21, 0.94)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = BUTTON_PRESSED
	pressed.border_color = Color(0.68, 0.9, 1.0, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)

	_controls.add_child(button)
	_buttons.append(button)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _begin_touch(touch.index, touch.position):
				get_viewport().set_input_as_handled()
		elif _end_touch(touch.index):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_active = _begin_touch(-1, event.position)
			if _mouse_active:
				get_viewport().set_input_as_handled()
		elif _mouse_active:
			_end_touch(-1)
			_mouse_active = false
			get_viewport().set_input_as_handled()


func _begin_touch(touch_id: int, position: Vector2) -> bool:
	if _touch_index.has(touch_id):
		return false
	for button in _buttons:
		if not button.is_visible_in_tree() or not button.get_global_rect().has_point(position):
			continue
		var actions: Array = button.get_meta("actions", [])
		var utility := String(button.get_meta("utility", ""))
		_touch_index[touch_id] = {"button": button, "actions": actions.duplicate()}
		button.modulate = Color(0.8, 0.94, 1.0, 1.0)
		for action in actions:
			_hold_action(String(action))
		if not utility.is_empty():
			call_deferred("_activate_utility", utility)
		return true
	return false


func _end_touch(touch_id: int) -> bool:
	if not _touch_index.has(touch_id):
		return false
	var info: Dictionary = _touch_index[touch_id]
	_touch_index.erase(touch_id)
	for action in info.get("actions", []):
		_release_action(String(action))
	var button: Button = info.get("button")
	if is_instance_valid(button):
		button.modulate = Color.WHITE
	return true


func _hold_action(action: String) -> void:
	var count := int(_pressed_action_counts.get(action, 0))
	_pressed_action_counts[action] = count + 1
	if count == 0:
		Input.action_press(action)


func _release_action(action: String) -> void:
	var count := int(_pressed_action_counts.get(action, 0)) - 1
	if count <= 0:
		_pressed_action_counts.erase(action)
		Input.action_release(action)
	else:
		_pressed_action_counts[action] = count


func _clear_all_touches() -> void:
	for action in _pressed_action_counts.keys():
		Input.action_release(String(action))
	_pressed_action_counts.clear()
	_touch_index.clear()
	_mouse_active = false
	for button in _buttons:
		if is_instance_valid(button):
			button.modulate = Color.WHITE


func _activate_utility(utility: String) -> void:
	match utility:
		"garage":
			if is_instance_valid(global.ui_manager):
				var popup: Node = global.ui_manager.get_node_or_null("AutoshopPopup")
				if popup != null:
					popup.call_deferred("enter_garage")
		"map":
			if is_instance_valid(global.minimap):
				global.minimap.visible = not global.minimap.visible
		"camera":
			if is_instance_valid(global.camera):
				global.camera.cycle_view()
		"reset":
			call_deferred("_request_reset")


func _request_reset() -> void:
	if not is_instance_valid(global.player_car):
		return
	var player_controller := global.player_car.controller as PlayerController
	if player_controller != null:
		player_controller.reset_cooldown = 0.0
	Input.action_press("respawn")
	await get_tree().create_timer(0.2).timeout
	Input.action_release("respawn")
