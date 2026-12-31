extends CanvasLayer

const HANDBRAKE_HOLD_MS := 420

var _controls: Control
var _buttons: Array[Button] = []
var _touches: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_controls = $Controls
	_build_buttons()
	visible = false
	if not Events.set_game_state.is_connected(_on_game_state_changed):
		Events.set_game_state.connect(_on_game_state_changed)


func _build_buttons() -> void:
	_add_button("STEER_LEFT", "LEFT", 0.0, 1.0, 24.0, -118.0, 120.0, 88.0, "A")
	_add_button("STEER_RIGHT", "RIGHT", 0.0, 1.0, 154.0, -118.0, 120.0, 88.0, "D")
	_add_button("BRAKE_REV", "BRAKE\n/ REV", 1.0, 1.0, -396.0, -118.0, 120.0, 88.0, "", "brake_rev")
	_add_button("GAS", "GAS", 1.0, 1.0, -266.0, -118.0, 120.0, 88.0, "W")
	_add_button("TURBO_HANDBRAKE", "TURBO\n/ HANDBRAKE", 1.0, 1.0, -136.0, -118.0, 120.0, 88.0, "", "boost")
	_add_button("RESET", "RESET", 1.0, 0.0, -294.0, 18.0, 86.0, 52.0, "RESET")
	_add_button("MENU", "MENU", 1.0, 0.0, -198.0, 18.0, 86.0, 52.0, "ESC")
	_add_button("CAM", "CAM", 1.0, 0.0, -102.0, 18.0, 86.0, 52.0, "CAM")


func _add_button(
	node_name: String,
	label: String,
	anchor_x: float,
	anchor_y: float,
	offset_x: float,
	offset_y: float,
	button_width: float,
	button_height: float,
	action: String,
	special: String = ""
) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.anchor_left = anchor_x
	button.anchor_right = anchor_x
	button.anchor_top = anchor_y
	button.anchor_bottom = anchor_y
	button.offset_left = offset_x
	button.offset_top = offset_y
	button.offset_right = offset_x + button_width
	button.offset_bottom = offset_y + button_height
	button.set_meta("action", action)
	button.set_meta("special", special)
	button.add_theme_font_size_override("font_size", 19 if button_height > 60.0 else 17)
	button.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.78, 0.94, 1.0, 1.0))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.055, 0.09, 0.78)
	normal.border_color = Color(0.32, 0.72, 0.94, 0.78)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(13)
	normal.content_margin_left = 5.0
	normal.content_margin_right = 5.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.06, 0.16, 0.23, 0.9)
	button.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.08, 0.3, 0.4, 0.96)
	pressed.border_color = Color(0.55, 0.9, 1.0, 1.0)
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
		else:
			if _end_touch(touch.index):
				get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var now := Time.get_ticks_msec()
	for touch_id in _touches.keys():
		var info: Dictionary = _touches[touch_id]
		if info.get("special", "") == "boost" and not bool(info.get("handbrake", false)):
			if now - int(info.get("started_ms", now)) >= HANDBRAKE_HOLD_MS:
				_release_action_if_unused("TURBO", int(touch_id))
				Input.action_press("HANDBRAKE")
				info["action"] = "HANDBRAKE"
				info["handbrake"] = true
				_touches[touch_id] = info


func _begin_touch(touch_id: int, screen_position: Vector2) -> bool:
	if _touches.has(touch_id):
		return false

	for button in _buttons:
		if not button.visible or not button.get_global_rect().has_point(screen_position):
			continue

		var action := String(button.get_meta("action", ""))
		var special := String(button.get_meta("special", ""))
		if special == "brake_rev":
			action = _choose_brake_or_reverse_action()
		elif special == "boost":
			action = "TURBO"

		if not action.is_empty():
			Input.action_press(action)

		button.modulate = Color(0.78, 0.93, 1.0, 1.0)
		_touches[touch_id] = {
			"action": action,
			"special": special,
			"started_ms": Time.get_ticks_msec(),
			"handbrake": false,
			"button": button
		}
		return true

	return false


func _end_touch(touch_id: int) -> bool:
	if not _touches.has(touch_id):
		return false

	var info: Dictionary = _touches[touch_id]
	_touches.erase(touch_id)
	_release_action_if_unused(String(info.get("action", "")))

	var button: Button = info.get("button")
	if is_instance_valid(button):
		button.modulate = Color.WHITE
	return true


func _release_action_if_unused(action: String, except_touch_id: int = -1) -> void:
	if action.is_empty():
		return
	for other_id in _touches.keys():
		if int(other_id) == except_touch_id:
			continue
		var other_info: Dictionary = _touches[other_id]
		if String(other_info.get("action", "")) == action:
			return
	Input.action_release(action)


func _release_all_touches() -> void:
	var actions_to_release: Dictionary = {}
	for info_value in _touches.values():
		var info: Dictionary = info_value
		var action := String(info.get("action", ""))
		if not action.is_empty():
			actions_to_release[action] = true
		var button: Button = info.get("button")
		if is_instance_valid(button):
			button.modulate = Color.WHITE

	_touches.clear()
	for action in actions_to_release.keys():
		Input.action_release(String(action))


func _choose_brake_or_reverse_action() -> String:
	var active_scene := get_tree().current_scene
	if active_scene != null:
		var player := active_scene.get_node_or_null("world/lc80_export")
		if player != null:
			var speed_value: Variant = player.get("current_speed_mps")
			if speed_value != null and float(speed_value) <= 0.65:
				return "S"
	return "SPACE"


func _on_game_state_changed(state: int) -> void:
	visible = state == GameState.STARTED
	if not visible:
		_release_all_touches()


func run_multitouch_self_test() -> bool:
	if _controls == null:
		return false

	var was_visible := visible
	visible = true
	_release_all_touches()

	var gas_button := _controls.get_node_or_null("GAS") as Button
	var left_button := _controls.get_node_or_null("STEER_LEFT") as Button
	var turbo_button := _controls.get_node_or_null("TURBO_HANDBRAKE") as Button
	if gas_button == null or left_button == null or turbo_button == null:
		visible = was_visible
		return false

	var gas_started := _begin_touch(701, gas_button.get_global_rect().get_center())
	var left_started := _begin_touch(702, left_button.get_global_rect().get_center())
	var turbo_started := _begin_touch(703, turbo_button.get_global_rect().get_center())
	var simultaneous := (
		gas_started and left_started and turbo_started
		and Input.is_action_pressed("W")
		and Input.is_action_pressed("A")
		and Input.is_action_pressed("TURBO")
	)

	_end_touch(702)
	var first_release := (
		Input.is_action_pressed("W")
		and Input.is_action_pressed("TURBO")
		and not Input.is_action_pressed("A")
	)
	_end_touch(701)
	var second_release := (
		not Input.is_action_pressed("W")
		and Input.is_action_pressed("TURBO")
	)
	_end_touch(703)
	var final_release := (
		not Input.is_action_pressed("W")
		and not Input.is_action_pressed("A")
		and not Input.is_action_pressed("TURBO")
		and not Input.is_action_pressed("HANDBRAKE")
	)

	visible = was_visible
	return simultaneous and first_release and second_release and final_release
