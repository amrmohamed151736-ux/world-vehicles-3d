extends Camera3D
class_name OrbitCamera

@export_range(0.001, 0.03, 0.001) var rotation_sensitivity: float = 0.006
@export_range(3.0, 20.0, 0.5) var follow_smoothing: float = 10.0

var follow_target: Node3D
var follow_distance: float = 12.0
var follow_height: float = 4.5
var _yaw: float = 0.0
var _pitch: float = 0.12
var _mouse_dragging: bool = false
var _touch_points: Dictionary = {}
var _last_pinch_distance: float = 0.0

func _ready() -> void:
    current = true

func set_follow_target(target_node: Node3D, camera_distance: float, camera_height: float) -> void:
    var target_changed: bool = follow_target != target_node
    follow_target = target_node
    follow_distance = camera_distance
    follow_height = camera_height
    if target_changed and is_instance_valid(follow_target):
        _yaw = 0.0
        _pitch = 0.12
        _snap_to_target()

func _process(delta: float) -> void:
    if not is_instance_valid(follow_target):
        return
    var desired_position: Vector3 = _desired_position()
    var blend: float = 1.0 - exp(-follow_smoothing * delta)
    global_position = global_position.lerp(desired_position, blend)
    _look_at_target()

func _desired_position() -> Vector3:
    if not is_instance_valid(follow_target):
        return global_position
    var local_offset := Vector3(sin(_yaw) * follow_distance, 0.0, cos(_yaw) * follow_distance)
    return follow_target.global_position + follow_target.global_basis * local_offset + Vector3.UP * (follow_height + sin(_pitch) * follow_distance * 0.22)

func _snap_to_target() -> void:
    global_position = _desired_position()
    _look_at_target()

func _look_at_target() -> void:
    if not is_instance_valid(follow_target):
        return
    var focus_height: float = 1.1
    if follow_target.has_method("get_camera_focus_height"):
        focus_height = float(follow_target.get_camera_focus_height())
    look_at(follow_target.global_position + Vector3.UP * focus_height, Vector3.UP)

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
            var next_distance: float = _get_pinch_distance()
            if _last_pinch_distance > 0.0:
                follow_distance = clampf(follow_distance + (_last_pinch_distance - next_distance) * 0.04, 5.0, 48.0)
            _last_pinch_distance = next_distance
    elif event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            _mouse_dragging = event.pressed
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            follow_distance = clampf(follow_distance - 1.8, 5.0, 48.0)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            follow_distance = clampf(follow_distance + 1.8, 5.0, 48.0)
    elif event is InputEventMouseMotion and _mouse_dragging:
        _orbit_by(event.relative)

func _orbit_by(relative_motion: Vector2) -> void:
    _yaw -= relative_motion.x * rotation_sensitivity
    _pitch = clampf(_pitch + relative_motion.y * rotation_sensitivity, deg_to_rad(-4.0), deg_to_rad(54.0))

func _get_pinch_distance() -> float:
    var points: Array = _touch_points.values()
    if points.size() < 2:
        return 0.0
    return points[0].distance_to(points[1])
