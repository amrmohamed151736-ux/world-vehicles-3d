extends Camera3D
class_name OrbitCamera

@export var target: Vector3 = Vector3.ZERO
@export_range(12.0, 80.0, 0.5) var distance: float = 34.0
@export_range(0.001, 0.03, 0.001) var rotation_sensitivity: float = 0.006

var _yaw: float = deg_to_rad(38.0)
var _pitch: float = deg_to_rad(28.0)
var _mouse_dragging: bool = false
var _touch_points: Dictionary = {}
var _last_pinch_distance: float = 0.0


func _ready() -> void:
    current = true
    _apply_orbit()


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_points[event.index] = event.position
            if _touch_points.size() == 2:
                _last_pinch_distance = _get_pinch_distance()
        else:
            _touch_points.erase(event.index)
            if _touch_points.size() < 2:
                _last_pinch_distance = 0.0

    elif event is InputEventScreenDrag:
        if not _touch_points.has(event.index):
            return

        _touch_points[event.index] = event.position
        if _touch_points.size() == 1:
            _orbit_by(event.relative)
        elif _touch_points.size() >= 2:
            var next_pinch_distance: float = _get_pinch_distance()
            if _last_pinch_distance > 0.0:
                distance = clampf(
                    distance + (_last_pinch_distance - next_pinch_distance) * 0.04,
                    12.0,
                    80.0
                )
                _apply_orbit()
            _last_pinch_distance = next_pinch_distance

    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            _mouse_dragging = event.pressed
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _change_zoom(-2.0)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _change_zoom(2.0)

    elif event is InputEventMouseMotion and _mouse_dragging:
        _orbit_by(event.relative)


func _orbit_by(relative_motion: Vector2) -> void:
    _yaw -= relative_motion.x * rotation_sensitivity
    _pitch = clampf(
        _pitch + relative_motion.y * rotation_sensitivity,
        deg_to_rad(-5.0),
        deg_to_rad(72.0)
    )
    _apply_orbit()


func _change_zoom(amount: float) -> void:
    distance = clampf(distance + amount, 12.0, 80.0)
    _apply_orbit()


func _get_pinch_distance() -> float:
    var points: Array = _touch_points.values()
    if points.size() < 2:
        return 0.0
    return points[0].distance_to(points[1])


func _apply_orbit() -> void:
    var horizontal: float = cos(_pitch)
    var direction := Vector3(
        sin(_yaw) * horizontal,
        sin(_pitch),
        cos(_yaw) * horizontal
    )
    global_position = target + direction * distance
    look_at(target, Vector3.UP)
