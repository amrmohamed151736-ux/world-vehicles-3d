extends CanvasLayer
class_name TouchHUD

signal controls_changed(state: Dictionary)
signal camera_requested
signal reset_requested
signal mute_requested(muted: bool)
signal glow_requested(enabled: bool)
signal fog_requested(enabled: bool)

var _root: Control
var _speed_label: Label
var _action_buttons: Array[Button] = []
var _touch_actions: Dictionary = {}
var _mouse_action: String = ""
var _pressed_counts: Dictionary = {}
var _pressed: Dictionary = {}
var _glow_enabled := false
var _fog_enabled := false
var _settings_panel: PanelContainer

func _ready() -> void:
    layer = 8
    process_mode = Node.PROCESS_MODE_ALWAYS
    _root = Control.new()
    _root.name = "TouchInterface"
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_PASS
    add_child(_root)
    _build_top_bar()
    _build_driving_controls()
    _build_settings_panel()
    _emit_controls()

func set_telemetry(speed_kmh: float) -> void:
    if _speed_label != null:
        _speed_label.text = "%03d  KM/H" % roundi(maxf(0.0, speed_kmh))

func set_fx_state(glow: bool, fog: bool) -> void:
    _glow_enabled = glow
    _fog_enabled = fog
    if _settings_panel != null:
        _update_settings_labels()

func _build_top_bar() -> void:
    var info := PanelContainer.new()
    info.anchor_left = 0.018
    info.anchor_top = 0.025
    info.anchor_right = 0.215
    info.anchor_bottom = 0.135
    info.add_theme_stylebox_override("panel", _panel_style(Color(0.018, 0.045, 0.07, 0.88)))
    _root.add_child(info)

    var info_row := HBoxContainer.new()
    info_row.alignment = BoxContainer.ALIGNMENT_CENTER
    info.add_child(info_row)
    _speed_label = Label.new()
    _speed_label.text = "000  KM/H"
    _speed_label.add_theme_font_size_override("font_size", 22)
    _speed_label.add_theme_color_override("font_color", Color(0.87, 0.96, 1.0))
    info_row.add_child(_speed_label)

    var top := HBoxContainer.new()
    top.anchor_left = 0.48
    top.anchor_top = 0.025
    top.anchor_right = 0.982
    top.anchor_bottom = 0.13
    top.add_theme_constant_override("separation", 7)
    _root.add_child(top)

    var cam := _utility_button("CAM", Vector2(80, 48))
    cam.pressed.connect(func() -> void: camera_requested.emit())
    top.add_child(cam)
    var reset := _utility_button("RESET", Vector2(88, 48))
    reset.pressed.connect(func() -> void: reset_requested.emit())
    top.add_child(reset)
    var mute := _utility_button("MUTE", Vector2(82, 48))
    mute.toggle_mode = true
    mute.toggled.connect(_on_mute_toggled)
    top.add_child(mute)
    var settings := _utility_button("SETTINGS", Vector2(112, 48))
    settings.pressed.connect(_toggle_settings)
    top.add_child(settings)

func _build_driving_controls() -> void:
    _add_action_button("LEFT", "steer_left", 0.025, 0.735, 0.145, 0.955, Color(0.05, 0.20, 0.31, 0.84))
    _add_action_button("RIGHT", "steer_right", 0.155, 0.735, 0.275, 0.955, Color(0.05, 0.20, 0.31, 0.84))
    _add_action_button("GAS", "throttle", 0.845, 0.64, 0.975, 0.825, Color(0.05, 0.34, 0.18, 0.90))
    _add_action_button("BRAKE / REV", "brake", 0.705, 0.79, 0.835, 0.955, Color(0.22, 0.23, 0.27, 0.90))
    _add_action_button("TURBO", "turbo", 0.845, 0.835, 0.975, 0.975, Color(0.60, 0.20, 0.045, 0.92))

func _build_settings_panel() -> void:
    _settings_panel = PanelContainer.new()
    _settings_panel.anchor_left = 0.68
    _settings_panel.anchor_top = 0.15
    _settings_panel.anchor_right = 0.982
    _settings_panel.anchor_bottom = 0.36
    _settings_panel.visible = false
    _settings_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.045, 0.065, 0.96)))
    _root.add_child(_settings_panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 7)
    _settings_panel.add_child(layout)
    var title := Label.new()
    title.text = "ANDROID GRAPHICS"
    title.add_theme_font_size_override("font_size", 14)
    title.add_theme_color_override("font_color", Color(0.75, 0.89, 1.0))
    layout.add_child(title)
    var glow := _utility_button("GLOW: OFF", Vector2(170, 42))
    glow.name = "GlowToggle"
    glow.pressed.connect(_toggle_glow)
    layout.add_child(glow)
    var fog := _utility_button("FOG: OFF", Vector2(170, 42))
    fog.name = "FogToggle"
    fog.pressed.connect(_toggle_fog)
    layout.add_child(fog)

func _add_action_button(label_text: String, action: String, left: float, top: float, right: float, bottom: float, color: Color) -> void:
    var button := Button.new()
    button.name = "Action_" + action
    button.text = label_text
    button.anchor_left = left
    button.anchor_top = top
    button.anchor_right = right
    button.anchor_bottom = bottom
    button.add_theme_font_size_override("font_size", 17)
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    button.toggle_mode = true
    button.set_meta("action", action)
    button.add_theme_stylebox_override("normal", _panel_style(color))
    button.add_theme_stylebox_override("hover", _panel_style(color.lightened(0.10)))
    button.add_theme_stylebox_override("pressed", _panel_style(Color(0.95, 0.43, 0.12, 0.97)))
    button.add_theme_color_override("font_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    _root.add_child(button)
    _action_buttons.append(button)

func _utility_button(label_text: String, minimum_size: Vector2) -> Button:
    var button := Button.new()
    button.text = label_text
    button.custom_minimum_size = minimum_size
    button.focus_mode = Control.FOCUS_NONE
    button.add_theme_font_size_override("font_size", 13)
    button.add_theme_stylebox_override("normal", _panel_style(Color(0.035, 0.12, 0.18, 0.94)))
    button.add_theme_stylebox_override("hover", _panel_style(Color(0.07, 0.22, 0.30, 0.96)))
    button.add_theme_stylebox_override("pressed", _panel_style(Color(0.12, 0.34, 0.43, 0.98)))
    button.add_theme_color_override("font_color", Color.WHITE)
    return button

func _panel_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color(0.46, 0.72, 0.84, 0.88)
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    style.content_margin_left = 10.0
    style.content_margin_right = 10.0
    style.content_margin_top = 6.0
    style.content_margin_bottom = 6.0
    return style

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if _touch_actions.has(event.index):
                return
            var button := _find_action_button(event.position)
            if button != null:
                var action := str(button.get_meta("action"))
                _touch_actions[event.index] = action
                _press_action(action)
                get_viewport().set_input_as_handled()
        elif _touch_actions.has(event.index):
            var action := str(_touch_actions[event.index])
            _touch_actions.erase(event.index)
            _release_action(action)
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        if _touch_actions.has(event.index):
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            var button := _find_action_button(event.position)
            if button != null and _mouse_action.is_empty():
                _mouse_action = str(button.get_meta("action"))
                _press_action(_mouse_action)
                get_viewport().set_input_as_handled()
        elif not _mouse_action.is_empty():
            _release_action(_mouse_action)
            _mouse_action = ""
            get_viewport().set_input_as_handled()

func _find_action_button(screen_position: Vector2) -> Button:
    for button in _action_buttons:
        if is_instance_valid(button) and button.is_visible_in_tree() and button.get_global_rect().has_point(screen_position):
            return button
    return null

func _press_action(action: String) -> void:
    _pressed_counts[action] = int(_pressed_counts.get(action, 0)) + 1
    _pressed[action] = true
    _update_action_button(action, true)
    _emit_controls()

func _release_action(action: String) -> void:
    var count := maxi(0, int(_pressed_counts.get(action, 0)) - 1)
    _pressed_counts[action] = count
    _pressed[action] = count > 0
    _update_action_button(action, count > 0)
    _emit_controls()

func _update_action_button(action: String, is_pressed: bool) -> void:
    for button in _action_buttons:
        if str(button.get_meta("action")) == action:
            button.button_pressed = is_pressed

func _emit_controls() -> void:
    var state := {
        "steer": (1.0 if _pressed.get("steer_right", false) else 0.0) - (1.0 if _pressed.get("steer_left", false) else 0.0),
        "throttle": 1.0 if _pressed.get("throttle", false) else 0.0,
        "brake": 1.0 if _pressed.get("brake", false) else 0.0,
        "turbo": bool(_pressed.get("turbo", false))
    }
    controls_changed.emit(state)

func _toggle_settings() -> void:
    _settings_panel.visible = not _settings_panel.visible

func _toggle_glow() -> void:
    _glow_enabled = not _glow_enabled
    _update_settings_labels()
    glow_requested.emit(_glow_enabled)

func _toggle_fog() -> void:
    _fog_enabled = not _fog_enabled
    _update_settings_labels()
    fog_requested.emit(_fog_enabled)

func _update_settings_labels() -> void:
    var glow_button := _settings_panel.find_child("GlowToggle", true, false) as Button
    var fog_button := _settings_panel.find_child("FogToggle", true, false) as Button
    if glow_button != null:
        glow_button.text = "GLOW: ON" if _glow_enabled else "GLOW: OFF"
    if fog_button != null:
        fog_button.text = "FOG: ON" if _fog_enabled else "FOG: OFF"

func _on_mute_toggled(enabled: bool) -> void:
    mute_requested.emit(enabled)
