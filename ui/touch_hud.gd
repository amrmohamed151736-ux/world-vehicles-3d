extends Control
class_name TouchHUD

signal switch_vehicle_requested
signal guidance_requested
signal garage_requested
signal mute_requested(muted: bool)

var _is_jet_mode: bool = false
var _pressed_actions: Dictionary = {}
var _control_state: Dictionary = {}
var _audio_muted: bool = false

var _mode_label: Label
var _speed_label: Label
var _boost_bar: ProgressBar
var _left_grid: GridContainer
var _right_grid: GridContainer
var _mute_button: Button


func _ready() -> void:
    _build_interface()
    _rebuild_controls()


func get_control_state() -> Dictionary:
    return _control_state.duplicate()


func set_vehicle_mode(jet_mode: bool) -> void:
    if _is_jet_mode == jet_mode and _left_grid != null:
        return
    _is_jet_mode = jet_mode
    _pressed_actions.clear()
    _rebuild_controls()


func update_telemetry(
    speed_kmh: float,
    altitude_m: float,
    boost_ratio: float,
    vehicle_name: String,
    jet_mode: bool
) -> void:
    if _speed_label == null:
        return
    _mode_label.text = vehicle_name.to_upper()
    if jet_mode:
        _speed_label.text = "SPD  %04d km/h    ALT  %04d m" % [
            roundi(speed_kmh),
            roundi(altitude_m)
        ]
    else:
        _speed_label.text = "SPD  %04d km/h" % roundi(speed_kmh)
    _boost_bar.value = clampf(boost_ratio, 0.0, 1.0) * 100.0


func _build_interface() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS

    var info_panel := _create_panel(0.018, 0.02, 0.37, 0.17)
    var info_box := VBoxContainer.new()
    info_panel.add_child(info_box)

    _mode_label = Label.new()
    _mode_label.text = "WORLD VEHICLES"
    _mode_label.add_theme_font_size_override("font_size", 15)
    info_box.add_child(_mode_label)

    _speed_label = Label.new()
    _speed_label.text = "SPD  0000 km/h"
    _speed_label.add_theme_font_size_override("font_size", 17)
    info_box.add_child(_speed_label)

    _boost_bar = ProgressBar.new()
    _boost_bar.min_value = 0.0
    _boost_bar.max_value = 100.0
    _boost_bar.value = 100.0
    _boost_bar.show_percentage = false
    _boost_bar.custom_minimum_size = Vector2(180.0, 12.0)
    info_box.add_child(_boost_bar)

    var top_buttons := HBoxContainer.new()
    top_buttons.anchor_left = 0.48
    top_buttons.anchor_top = 0.025
    top_buttons.anchor_right = 0.982
    top_buttons.anchor_bottom = 0.12
    top_buttons.add_theme_constant_override("separation", 6)
    add_child(top_buttons)

    var switch_button := Button.new()
    switch_button.text = "SWITCH"
    switch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    switch_button.custom_minimum_size = Vector2(105, 44)
    switch_button.add_theme_font_size_override("font_size", 13)
    switch_button.pressed.connect(func() -> void: switch_vehicle_requested.emit())
    top_buttons.add_child(switch_button)

    var garage_button := Button.new()
    garage_button.text = "GARAGE"
    garage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    garage_button.custom_minimum_size = Vector2(95, 44)
    garage_button.add_theme_font_size_override("font_size", 13)
    garage_button.pressed.connect(func() -> void: garage_requested.emit())
    top_buttons.add_child(garage_button)

    _mute_button = Button.new()
    _mute_button.text = "SOUND ON"
    _mute_button.toggle_mode = true
    _mute_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _mute_button.custom_minimum_size = Vector2(92, 44)
    _mute_button.add_theme_font_size_override("font_size", 12)
    _mute_button.toggled.connect(_on_mute_toggled)
    top_buttons.add_child(_mute_button)

    var left_panel := _create_panel(0.018, 0.67, 0.37, 0.975)
    _left_grid = GridContainer.new()
    _left_grid.columns = 2
    left_panel.add_child(_left_grid)

    var right_panel := _create_panel(0.63, 0.67, 0.982, 0.975)
    _right_grid = GridContainer.new()
    _right_grid.columns = 2
    right_panel.add_child(_right_grid)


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
    panel.offset_left = 0.0
    panel.offset_top = 0.0
    panel.offset_right = 0.0
    panel.offset_bottom = 0.0

    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.025, 0.045, 0.065, 0.78)
    style.corner_radius_top_left = 12
    style.corner_radius_top_right = 12
    style.corner_radius_bottom_left = 12
    style.corner_radius_bottom_right = 12
    style.content_margin_left = 8.0
    style.content_margin_right = 8.0
    style.content_margin_top = 7.0
    style.content_margin_bottom = 7.0
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)
    return panel


func _rebuild_controls() -> void:
    if _left_grid == null or _right_grid == null:
        return
    for child in _left_grid.get_children():
        child.queue_free()
    for child in _right_grid.get_children():
        child.queue_free()

    _pressed_actions.clear()
    if _is_jet_mode:
        _add_action_button(_left_grid, "PITCH UP", "pitch_up")
        _add_action_button(_left_grid, "PITCH DOWN", "pitch_down")
        _add_action_button(_left_grid, "ROLL LEFT", "roll_left")
        _add_action_button(_left_grid, "ROLL RIGHT", "roll_right")
        _add_action_button(_right_grid, "THROTTLE +", "throttle")
        _add_action_button(_right_grid, "AFTERBURN", "boost")
        _add_action_button(_right_grid, "PULSE", "pulse")
        _add_action_button(_right_grid, "GUIDED ORB", "guided")
    else:
        _add_action_button(_left_grid, "STEER LEFT", "steer_left")
        _add_action_button(_left_grid, "STEER RIGHT", "steer_right")
        _add_action_button(_right_grid, "GAS", "throttle")
        _add_action_button(_right_grid, "BRAKE / REV", "brake")
        _add_action_button(_right_grid, "TURBO", "boost")
    _refresh_control_state()


func _add_action_button(parent: GridContainer, label: String, action: String) -> void:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size = Vector2(112.0, 52.0)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size", 13)
    button.button_down.connect(_on_action_down.bind(action))
    button.button_up.connect(_on_action_up.bind(action))
    parent.add_child(button)


func _on_action_down(action: String) -> void:
    if action == "guided":
        guidance_requested.emit()
    else:
        _pressed_actions[action] = true
        _refresh_control_state()


func _on_action_up(action: String) -> void:
    _pressed_actions[action] = false
    _refresh_control_state()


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
