extends Node3D
class_name TrainingPulsePool

@export_range(4, 32, 1) var pool_size: int = 16
@export var pulse_speed: float = 95.0
@export var guided_speed: float = 70.0
@export var guided_turn_rate: float = 2.6

var _orbs: Array[MeshInstance3D] = []
var _states: Array[Dictionary] = []
var _next_index: int = 0


func _ready() -> void:
    var sphere := SphereMesh.new()
    sphere.radius = 0.16
    sphere.height = 0.32
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.26, 0.92, 1.0, 1.0)
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    sphere.material = material

    for index in range(pool_size):
        var orb := MeshInstance3D.new()
        orb.name = "PooledTrainingPulse_%02d" % index
        orb.mesh = sphere
        orb.visible = false
        add_child(orb)
        _orbs.append(orb)
        _states.append({"active": false})


func launch(origin: Vector3, forward: Vector3, guided: bool = false) -> void:
    if _orbs.is_empty():
        return
    var index: int = _find_available_slot()
    var direction: Vector3 = forward.normalized()
    var alignment: float = 0.15 if guided else 0.82
    var target: Node3D = _find_target(origin, direction, alignment)
    if guided and target != null:
        direction = (target.global_position - origin).normalized()

    var orb: MeshInstance3D = _orbs[index]
    orb.global_position = origin
    orb.visible = true
    _states[index] = {
        "active": true,
        "direction": direction,
        "target": target,
        "guided": guided,
        "life": 4.0 if guided else 1.6,
        "speed": guided_speed if guided else pulse_speed
    }


func _physics_process(delta: float) -> void:
    for index in range(_orbs.size()):
        var state: Dictionary = _states[index]
        if not bool(state.get("active", false)):
            continue
        var orb: MeshInstance3D = _orbs[index]
        var direction: Vector3 = state.get("direction", Vector3.FORWARD)
        var target: Node3D = state.get("target") as Node3D

        if bool(state.get("guided", false)) and is_instance_valid(target):
            var desired_direction: Vector3 = (target.global_position - orb.global_position).normalized()
            direction = direction.slerp(desired_direction, clampf(guided_turn_rate * delta, 0.0, 1.0)).normalized()

        orb.global_position += direction * float(state.get("speed", pulse_speed)) * delta
        state["direction"] = direction
        state["life"] = float(state.get("life", 0.0)) - delta

        if is_instance_valid(target) and orb.global_position.distance_to(target.global_position) < 1.25:
            if target.has_method("receive_training_hit"):
                target.receive_training_hit()
            _deactivate(index)
        elif float(state["life"]) <= 0.0:
            _deactivate(index)
        _states[index] = state


func _find_available_slot() -> int:
    for offset in range(_orbs.size()):
        var index: int = (_next_index + offset) % _orbs.size()
        if not bool(_states[index].get("active", false)):
            _next_index = (index + 1) % _orbs.size()
            return index
    var recycle_index: int = _next_index
    _next_index = (_next_index + 1) % _orbs.size()
    _deactivate(recycle_index)
    return recycle_index


func _find_target(origin: Vector3, forward: Vector3, minimum_alignment: float) -> Node3D:
    var best_target: Node3D
    var best_distance: float = INF
    for candidate in get_tree().get_nodes_in_group("training_targets"):
        if not candidate is Node3D:
            continue
        var offset: Vector3 = candidate.global_position - origin
        var distance: float = offset.length()
        if distance < best_distance and forward.dot(offset.normalized()) > minimum_alignment:
            best_distance = distance
            best_target = candidate
    return best_target


func _deactivate(index: int) -> void:
    _orbs[index].visible = false
    _states[index] = {"active": false}
