extends Control
class_name GarageHUD

signal upgrades_changed(upgrades: Dictionary)
signal close_requested

const PAINT_SWATCHES: Array[String] = [
    "d83b32",
    "1768aa",
    "15966e",
    "e2a52e",
    "eeeeee",
    "24272b"
]

var _vehicle_id: String = ""
var _vehicle_type: String = "ground_vehicle"
var _stock_data: Dictionary = {}
var _upgrades: Dictionary = {}
var _level_labels: Dictionary = {}
var _stat_bars: Dictionary = {}
var _stat_labels: Dictionary = {}
var _swatch_buttons: Dictionary = {}


func _ready() -> void:
    _build_interface()


func configure(vehicle_id: String, vehicle_type: String, upgrades: Dictionary, stock_data: Dictionary) -> void:
    _vehicle_id = vehicle_id
    _vehicle_type = vehicle_type
    _stock_data = stock_data.duplicate(true)
    _upgrades = upgrades.duplicate(true)
    _refresh_interface()


func _build_interface() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP

    var shade := ColorRect.new()
    shade.color = Color(0.008, 0.018, 0.03, 0.88)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(shade)

    var panel := PanelContainer.new()
    panel.name = "GaragePanel"
    panel.anchor_left = 0.055
    panel.anchor_top = 0.045
    panel.anchor_right = 0.945
    panel.anchor_bottom = 0.955
    panel.add_theme_stylebox_override("panel", _panel_style())
    add_child(panel)

    var margin := MarginContainer.new()
    margin.name = "GarageMargin"
    margin.add_theme_constant_override("margin_left", 18)
    margin.add_theme_constant_override("margin_right", 18)
    margin.add_theme_constant_override("margin_top", 14)
    margin.add_theme_constant_override("margin_bottom", 14)
    panel.add_child(margin)

    var content := VBoxContainer.new()
    content.name = "GarageContent"
    content.add_theme_constant_override("separation", 10)
    margin.add_child(content)

    var header := HBoxContainer.new()
    content.add_child(header)
    var title := Label.new()
    title.text = "UNIVERSAL GARAGE"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 22)
    header.add_child(title)

    var close_button := Button.new()
    close_button.text = "CLOSE"
    close_button.custom_minimum_size = Vector2(94, 44)
    close_button.pressed.connect(func() -> void: close_requested.emit())
    header.add_child(close_button)

    var vehicle_label := Label.new()
    vehicle_label.name = "VehicleName"
    vehicle_label.add_theme_font_size_override("font_size", 15)
    vehicle_label.modulate = Color(0.58, 0.82, 0.95, 1.0)
    content.add_child(vehicle_label)

    var separator := HSeparator.new()
    content.add_child(separator)

    _add_level_row(content, "Engine Level", "engine_level", 1, 5)
    _add_level_row(content, "Turbo / Afterburner", "turbo_level", 0, 5)
    var handling_title: String = "Airframe Agility" if _vehicle_type == "air_vehicle" else "Tires / Grip"
    _add_level_row(content, handling_title, "handling_level", 1, 5)

    var paint_title := Label.new()
    paint_title.text = "PAINT COLOR"
    paint_title.add_theme_font_size_override("font_size", 14)
    content.add_child(paint_title)

    var swatches := HBoxContainer.new()
    swatches.add_theme_constant_override("separation", 12)
    content.add_child(swatches)
    for color_code in PAINT_SWATCHES:
        var swatch := Button.new()
        swatch.text = ""
        swatch.custom_minimum_size = Vector2(42, 42)
        swatch.focus_mode = Control.FOCUS_NONE
        var swatch_style := StyleBoxFlat.new()
        swatch_style.bg_color = Color("#" + color_code)
        swatch_style.set_corner_radius_all(22)
        swatch.add_theme_stylebox_override("normal", swatch_style)
        swatch.add_theme_stylebox_override("hover", swatch_style)
        swatch.pressed.connect(_select_paint.bind(color_code))
        swatches.add_child(swatch)
        _swatch_buttons[color_code] = swatch

    var stats_title := Label.new()
    stats_title.text = "LIVE PERFORMANCE PREVIEW"
    stats_title.add_theme_font_size_override("font_size", 14)
    content.add_child(stats_title)

    _add_stat_row(content, "Speed", "speed")
    _add_stat_row(content, "Acceleration", "acceleration")
    _add_stat_row(content, "Turbo", "turbo")
    _add_stat_row(content, "Handling", "handling")

    var footer := HBoxContainer.new()
    footer.size_flags_vertical = Control.SIZE_EXPAND
    footer.alignment = BoxContainer.ALIGNMENT_END
    content.add_child(footer)

    var reset_button := Button.new()
    reset_button.text = "RESET TO STOCK"
    reset_button.custom_minimum_size = Vector2(170, 46)
    reset_button.pressed.connect(_reset_to_stock)
    footer.add_child(reset_button)


func _panel_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.06, 0.085, 0.98)
    style.border_color = Color(0.18, 0.4, 0.53, 0.9)
    style.set_border_width_all(1)
    style.set_corner_radius_all(16)
    return style


func _add_level_row(parent: VBoxContainer, title: String, key: String, minimum: int, maximum: int) -> void:
    var row_box := VBoxContainer.new()
    row_box.add_theme_constant_override("separation", 2)
    parent.add_child(row_box)

    var title_label := Label.new()
    title_label.text = title
    title_label.add_theme_font_size_override("font_size", 14)
    row_box.add_child(title_label)

    var controls := HBoxContainer.new()
    controls.add_theme_constant_override("separation", 8)
    row_box.add_child(controls)

    var minus := Button.new()
    minus.text = "−"
    minus.custom_minimum_size = Vector2(48, 40)
    minus.pressed.connect(_change_level.bind(key, -1, minimum, maximum))
    controls.add_child(minus)

    var value_label := Label.new()
    value_label.custom_minimum_size = Vector2(68, 40)
    value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    value_label.add_theme_font_size_override("font_size", 17)
    controls.add_child(value_label)
    _level_labels[key] = value_label

    var plus := Button.new()
    plus.text = "+"
    plus.custom_minimum_size = Vector2(48, 40)
    plus.pressed.connect(_change_level.bind(key, 1, minimum, maximum))
    controls.add_child(plus)


func _add_stat_row(parent: VBoxContainer, title: String, key: String) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    parent.add_child(row)

    var label := Label.new()
    label.text = title
    label.custom_minimum_size = Vector2(108, 24)
    label.add_theme_font_size_override("font_size", 12)
    row.add_child(label)

    var bar := ProgressBar.new()
    bar.min_value = 0.0
    bar.max_value = 100.0
    bar.show_percentage = false
    bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.custom_minimum_size = Vector2(80, 14)
    row.add_child(bar)
    _stat_bars[key] = bar

    var value := Label.new()
    value.custom_minimum_size = Vector2(44, 24)
    value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    value.add_theme_font_size_override("font_size", 12)
    row.add_child(value)
    _stat_labels[key] = value


func _change_level(key: String, delta: int, minimum: int, maximum: int) -> void:
    _upgrades[key] = clampi(int(_upgrades.get(key, minimum)) + delta, minimum, maximum)
    _refresh_interface()
    upgrades_changed.emit(_upgrades.duplicate(true))


func _select_paint(color_code: String) -> void:
    _upgrades["paint_color"] = color_code
    _refresh_interface()
    upgrades_changed.emit(_upgrades.duplicate(true))


func _reset_to_stock() -> void:
    _upgrades = {
        "engine_level": 1,
        "turbo_level": 0,
        "handling_level": 1,
        "paint_color": str(_stock_data.get("stock_paint_color", "d83b32")).trim_prefix("#")
    }
    _refresh_interface()
    upgrades_changed.emit(_upgrades.duplicate(true))


func _refresh_interface() -> void:
    if not is_node_ready():
        return
    var vehicle_label := find_child("VehicleName", true, false)
    if vehicle_label is Label:
        vehicle_label.text = "%s  •  %s" % [_vehicle_id.replace("_", " ").to_upper(), "AIR VEHICLE" if _vehicle_type == "air_vehicle" else "GROUND VEHICLE"]

    for key in _level_labels.keys():
        var value_label: Label = _level_labels[key]
        value_label.text = "LEVEL %d" % int(_upgrades.get(key, 1))

    for color_code in _swatch_buttons.keys():
        var swatch: Button = _swatch_buttons[color_code]
        swatch.text = "✓" if str(_upgrades.get("paint_color", "")) == color_code else ""

    var engine_level: int = int(_upgrades.get("engine_level", 1))
    var turbo_level: int = int(_upgrades.get("turbo_level", 0))
    var handling_level: int = int(_upgrades.get("handling_level", 1))
    var base_speed: float = float(_stock_data.get("max_speed_kmh", _stock_data.get("flight", {}).get("top_speed_kmh", 300.0)))
    var preview_speed: float = base_speed * (1.0 + float(engine_level - 1) * 0.035)
    var speed_percent: float = clampf(preview_speed / maxf(base_speed * 1.15, 1.0) * 100.0, 0.0, 100.0)
    var acceleration_percent: float = clampf((1.0 + float(engine_level - 1) * 0.12) / 1.48 * 100.0, 0.0, 100.0)
    var turbo_percent: float = clampf(float(turbo_level) / 5.0 * 100.0, 0.0, 100.0)
    var handling_percent: float = clampf((1.0 + float(handling_level - 1) * 0.1) / 1.4 * 100.0, 0.0, 100.0)

    _set_stat("speed", speed_percent, "%d" % roundi(preview_speed))
    _set_stat("acceleration", acceleration_percent, "L%d" % engine_level)
    _set_stat("turbo", turbo_percent, "L%d" % turbo_level)
    _set_stat("handling", handling_percent, "L%d" % handling_level)


func _set_stat(key: String, value: float, label: String) -> void:
    if _stat_bars.has(key):
        (_stat_bars[key] as ProgressBar).value = value
    if _stat_labels.has(key):
        (_stat_labels[key] as Label).text = label
