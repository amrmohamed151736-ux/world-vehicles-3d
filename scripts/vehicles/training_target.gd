extends Node3D
class_name TrainingTarget

var _target_mesh: MeshInstance3D
var _sparkle_particles: CPUParticles3D
var _hit_count: int = 0
var _base_color: Color = Color(0.12, 0.82, 0.72, 1.0)


func _ready() -> void:
    add_to_group("training_targets")
    _target_mesh = MeshInstance3D.new()
    _target_mesh.name = "TrainingCube"
    var cube := BoxMesh.new()
    cube.size = Vector3(1.45, 1.45, 1.45)
    _target_mesh.mesh = cube
    var material := StandardMaterial3D.new()
    material.albedo_color = _base_color
    material.roughness = 0.42
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _target_mesh.material_override = material
    add_child(_target_mesh)

    _sparkle_particles = CPUParticles3D.new()
    _sparkle_particles.name = "TrainingHitSparkles"
    _sparkle_particles.amount = 14
    _sparkle_particles.lifetime = 0.36
    _sparkle_particles.one_shot = true
    _sparkle_particles.emitting = false
    _sparkle_particles.explosiveness = 0.92
    _sparkle_particles.direction = Vector3.UP
    _sparkle_particles.spread = 180.0
    _sparkle_particles.initial_velocity_min = 1.5
    _sparkle_particles.initial_velocity_max = 4.0
    _sparkle_particles.gravity = Vector3.ZERO
    _sparkle_particles.scale_amount_min = 0.035
    _sparkle_particles.scale_amount_max = 0.09
    _sparkle_particles.color = Color(0.35, 0.95, 1.0, 1.0)
    var sparkle_mesh := SphereMesh.new()
    sparkle_mesh.radius = 0.06
    sparkle_mesh.height = 0.12
    var sparkle_material := StandardMaterial3D.new()
    sparkle_material.albedo_color = Color(0.35, 0.95, 1.0, 1.0)
    sparkle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    sparkle_mesh.material = sparkle_material
    _sparkle_particles.mesh = sparkle_mesh
    add_child(_sparkle_particles)


func receive_training_hit() -> void:
    _hit_count += 1
    var flash_color: Color = Color(0.95, 0.88, 0.3, 1.0) if _hit_count % 2 == 1 else _base_color
    var material := StandardMaterial3D.new()
    material.albedo_color = flash_color
    material.roughness = 0.42
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _target_mesh.material_override = material
    _sparkle_particles.restart()

    var tween := create_tween()
    tween.tween_property(_target_mesh, "scale", Vector3.ONE * 1.18, 0.08)
    tween.tween_property(_target_mesh, "scale", Vector3.ONE, 0.14)
