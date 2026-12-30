extends Control
class_name TouchHUD

signal switch_vehicle_requested
signal guidance_requested
signal garage_requested
signal mute_requested(muted: bool)

var _is_jet_mode: bool = false
var _pressed_actions: Dictionary = {}
var _active_action_counts: Dictionary = {}
var _touch_actions_by_index: Dictionary = {}
var _mouse_action: String = ""
var _control_state: Dictionary = {}
var _audio_muted: bool = false
var _mode_label: Label
var _speed_label: Label
var _boost_bar: ProgressBar
var _left_grid: GridContainer
var _right_grid: GridContainer
var _mute_button: Button
var _action_buttons: Array[Button] = []
var _action_button_map: Dictionary = {}

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_PASS
    _build_interface()
    _rebuild_controls()

func get_control_state() -> Dictionary:
    return _control_state.duplicate()

func get_visible_control_button_count() -> int:
    var count: int = 0
    for button in _action_buttons:
        if is_instance_valid(button) and button.visible and button.is_visible_in_tree():
            count += 1
    return count


func get_action_button_center(action: String) -> Vector2:
    var buttons: Array = _action_button_map.get(action, [])
    if buttons.is_empty() or not is_instance_valid(buttons[0]):
        return Vector2(-1.0, -1.0)
    return (buttons[0] as Button).get_global_rect().get_center()

func set_vehicle_mode(jet_mode: bool) -> void:
    if _is_jet_mode == jet_mode and _left_grid != null:
        return
    _is_jet_mode = jet_mode
    _clear_all_holds()
    _rebuild_controls()

func update_telemetry(speed_kmh: float, altitude_m: float, boost_ratio: float, vehicle_name: String, jet_mode: bool) -> void:
    if _speed_label == null:
        return
    _mode_label.text = vehicle_name.to_upper()
    if jet_mode:
        _speed_label.text = "SPD  %04d km/h    ALT  %04d m" % [roundi(speed_kmh), roundi(altitude_m)]
    else:
        _speed_label.text = "SPD  %04d km/h" % roundi(speed_kmh)
    _boost_bar.value = clampf(boost_ratio, 0.0, 1.0) * 100.0

func _build_interface() -> void:
    var info_panel := _create_panel(0.018, 0.018, 0.405, 0.165)
    var info_box := VBoxContainer.new()
    info_box.add_theme_constant_override("separation", 3)
    info_panel.add_child(info_box)
    _mode_label = Label.new()
    _mode_label.text = "WORLD VEHICLES"
    _mode_label.add_theme_font_size_override("font_size", 16)
    _mode_label.add_theme_color_override("font_color", Color(0.75, 0.91, 1.0, 1.0))
    info_box.add_child(_mode_label)
    _speed_label = Label.new()
    _speed_label.text = "SPD  0000 km/h"
    _speed_label.add_theme_font_size_override("font_size", 19)
    _speed_label.add_theme_color_override("font_color", Color.WHITE)
    info_box.add_child(_speed_label)
    _boost_bar = ProgressBar.new()
    _boost_bar.min_value = 0.0
    _boost_bar.max_value = 100.0
    _boost_bar.value = 100.0
    _boost_bar.show_percentage = false
    _boost_bar.custom_minimum_size = Vector2(180.0, 13.0)
    info_box.add_child(_boost_bar)

    var top_buttons := HBoxContainer.new()
    top_buttons.anchor_left = 0.48
    top_buttons.anchor_top = 0.025
    top_buttons.anchor_right = 0.982
    top_buttons.anchor_bottom = 0.125
    top_buttons.add_theme_constant_override("separation", 8)
    add_child(top_buttons)
    var switch_button := _make_utility_button("SWITCH", Vector2(110, 50), 14)
    switch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    switch_button.pressed.connect(func() -> void: switch_vehicle_requested.emit())
    top_buttons.add_child(switch_button)
    var garage_button := _make_utility_button("GARAGE", Vector2(110, 50), 14)
    garage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    garage_button.pressed.connect(func() -> void: garage_requested.emit())
    top_buttons.add_child(garage_button)
    _mute_button = _make_utility_button("SOUND ON", Vector2(110, 50), 13)
    _mute_button.toggle_mode = true
    _mute_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mute_button.toggled.connect(_on_mute_toggled)
    top_buttons.add_child(_mute_button)

    var left_panel := _create_panel(0.018, 0.635, 0.435, 0.982)
    _left_grid = GridContainer.new()
    _left_grid.columns = 2
    _left_grid.add_theme_constant_override("h_separation", 9)
    _left_grid.add_theme_constant_override("v_separation", 9)
    left_panel.add_child(_left_grid)
    var right_panel := _create_panel(0.565, 0.635, 0.982, 0.982)
    _right_grid = GridContainer.new()
    _right_grid.columns = 2
    _right_grid.add_theme_constant_override("h_separation", 9)
    _right_grid.add_theme_constant_override("v_separation", 9)
    right_panel.add_child(_right_grid)

func _make_utility_button(label: String, minimum_size: Vector2, font_size: int) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size = minimum_size
    button.add_theme_font_size_override("font_size", font_size)
    button.focus_mode = Control.FOCUS_NONE
    _apply_button_style(button, Color(0.055, 0.16, 0.23, 0.96), Color(0.08, 0.32, 0.43, 1.0), Color(0.12, 0.43, 0.53, 1.0))
    return button

func _on_mute_toggled(muted: bool) -> void:
    _audio_muted = muted
    _mute_button.text = "MUTED" if muted else "SOUND ON"
    mute_requested.emit(muted)

func _create_panel(left: float, top: float, right: float, bottom: float) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.anchor_left = left
    panel.anchor_top = top
    panel.anchor_right = right
    panel.anchor_bottom = bottom
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.018, 0.034, 0.052, 0.88)
    style.border_color = Color(0.17, 0.43, 0.57, 0.95)
    style.set_border_width_all(2)
    style.set_corner_radius_all(13)
    style.content_margin_left = 9.0
    style.content_margin_right = 9.0
    style.content_margin_top = 8.0
    style.content_margin_bottom = 8.0
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)
    return panel

func _rebuild_controls() -> void:
    if _left_grid == null or _right_grid == null:
        return
    _clear_all_holds()
    _action_buttons.clear()
    _action_button_map.clear()
    for child in _left_grid.get_children():
        child.queue_free()
    for child in _right_grid.get_children():
        child.queue_free()
    if _is_jet_mode:
        _add_action_button(_left_grid, "PITCH UP", "pitch_up", Color(0.08, 0.27, 0.42, 1.0))
        _add_action_button(_left_grid, "PITCH DOWN", "pitch_down", Color(0.08, 0.27, 0.42, 1.0))
        _add_action_button(_left_grid, "ROLL LEFT", "roll_left", Color(0.08, 0.27, 0.42, 1.0))
        _add_action_button(_left_grid, "ROLL RIGHT", "roll_right", Color(0.08, 0.27, 0.42, 1.0))
        _add_action_button(_right_grid, "THROTTLE +", "throttle", Color(0.08, 0.36, 0.22, 1.0))
        _add_action_button(_right_grid, "AFTERBURN", "boost", Color(0.66, 0.22, 0.045, 1.0))
        _add_action_button(_right_grid, "PULSE", "pulse", Color(0.15, 0.26, 0.48, 1.0))
        _add_action_button(_right_grid, "GUIDED ORB", "guided", Color(0.15, 0.26, 0.48, 1.0))
    else:
        _add_action_button(_left_grid, "STEER LEFT", "steer_left", Color(0.08, 0.27, 0.42, 1.0))
        _add_action_button(_left_grid, "STEER RIGHT", "steer_right", Color(0.08, 0.27, 0.42, 1.0))
        _add_action_button(_right_grid, "GAS", "throttle", Color(0.08, 0.36, 0.22, 1.0))
        _add_action_button(_right_grid, "BRAKE / REV", "brake", Color(0.25, 0.25, 0.28, 1.0))
        _add_action_button(_right_grid, "TURBO", "boost", Color(0.66, 0.22, 0.045, 1.0))

func _add_action_button(parent: GridContainer, label: String, action: String, base_color: Color) -> void:
    var button := Button.new()
    button.name = "Action_" + action
    button.text = label
    button.custom_minimum_size = Vector2(142.0, 70.0)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.size_flags_vertical = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 15)
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.toggle_mode = true
    button.set_meta("action", action)
    _apply_button_style(button, base_color, base_color.lightened(0.16), Color(1.0, 0.43, 0.12, 1.0))
    parent.add_child(button)
    _action_buttons.append(button)
    if not _action_button_map.has(action):
        _action_button_map[action] = []
    _action_button_map[action].append(button)

func _apply_button_style(button: Button, normal_color: Color, hover_color: Color, pressed_color: Color) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = normal_color
    normal.border_color = Color(0.75, 0.9, 1.0, 0.82)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(12)
    normal.content_margin_left = 8.0
    normal.content_margin_right = 8.0
    normal.content_margin_top = 7.0
    normal.content_margin_bottom = 7.0
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = hover_color
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = pressed_color
    pressed.border_color = Color(1.0, 0.88, 0.55, 1.0)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", hover)
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if _touch_actions_by_index.has(event.index):
                return
            var touch_button := _find_action_button_at(event.position)
            if touch_button != null:
                var action: String = str(touch_button.get_meta("action"))
                _touch_actions_by_index[event.index] = action
                _press_action(action)
                get_viewport().set_input_as_handled()
        elif _touch_actions_by_index.has(event.index):
            var action: String = str(_touch_actions_by_index[event.index])
            _touch_actions_by_index.erase(event.index)
            _release_action(action)
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        if _touch_actions_by_index.has(event.index):
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            var mouse_button := _find_action_button_at(event.position)
            if mouse_button != null:
                _mouse_action = str(mouse_button.get_meta("action"))
                _press_action(_mouse_action)
                get_viewport().set_input_as_handled()
        elif not _mouse_action.is_empty():
            _release_action(_mouse_action)
            _mouse_action = ""
            get_viewport().set_input_as_handled()

func _find_action_button_at(screen_position: Vector2) -> Button:
    for button in _action_buttons:
        if is_instance_valid(button) and button.is_visible_in_tree() and button.get_global_rect().has_point(screen_position):
            return button
    return null

func _press_action(action: String) -> void:
    if action == "guided":
        guidance_requested.emit()
        return
    _active_action_counts[action] = int(_active_action_counts.get(action, 0)) + 1
    _pressed_actions[action] = true
    _update_action_visual(action)
    _refresh_control_state()

func _release_action(action: String) -> void:
    if action == "guided":
        return
    var next_count: int = maxi(0, int(_active_action_counts.get(action, 0)) - 1)
    _active_action_counts[action] = next_count
    _pressed_actions[action] = next_count > 0
    _update_action_visual(action)
    _refresh_control_state()

func _update_action_visual(action: String) -> void:
    var held: bool = bool(_pressed_actions.get(action, false))
    var buttons: Array = _action_button_map.get(action, [])
    for button_variant in buttons:
        if is_instance_valid(button_variant):
            (button_variant as Button).button_pressed = held

func _clear_all_holds() -> void:
    _touch_actions_by_index.clear()
    _active_action_counts.clear()
    _pressed_actions.clear()
    _mouse_action = ""
    _refresh_control_state()
    for action in _action_button_map.keys():
        _update_action_visual(str(action))

func _refresh_control_state() -> void:
    if _is_jet_mode:
        _control_state = {
            "steer": 0.0,
            "throttle": 1.0 if _pressed_actions.get("throttle", false) else 0.0,
            "brake": 0.0,
            "boost": bool(_pressed_actions.get("boost", false)),
            "pitch": (1.0 if _pressed_actions.get("pitch_up", false) else 0.0) - (1.0 if _pressed_actions.get("pitch_down", false) else 0.0),
            "roll": (1.0 if _pressed_actions.get("roll_right", false) else 0.0) - (1.0 if _pressed_actions.get("roll_left", false) else 0.0),
            "pulse": bool(_pressed_actions.get("pulse", false))
        }
    else:
        _control_state = {
            "steer": (1.0 if _pressed_actions.get("steer_right", false) else 0.0) - (1.0 if _pressed_actions.get("steer_left", false) else 0.0),
            "throttle": 1.0 if _pressed_actions.get("throttle", false) else 0.0,
            "brake": 1.0 if _pressed_actions.get("brake", false) else 0.0,
            "boost": bool(_pressed_actions.get("boost", false)),
            "pitch": 0.0,
            "roll": 0.0,
            "pulse": false
        }
