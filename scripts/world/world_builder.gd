extends Node3D
class_name WorldBuilder

var _rng := RandomNumberGenerator.new()

func build_world() -> void:
    _rng.seed = 4302027
    _build_environment_geometry()
    _build_instances()
    _load_optional_gltf_models()

func _build_environment_geometry() -> void:
    var grass_material := StandardMaterial3D.new()
    grass_material.albedo_color = Color(0.39, 0.49, 0.24)
    grass_material.roughness = 1.0
    grass_material.albedo_texture = _make_grass_texture()
    var ground_mesh := PlaneMesh.new()
    ground_mesh.size = Vector2(620.0, 620.0)
    _add_mesh(ground_mesh, grass_material, Vector3(0.0, -0.09, 0.0), "GrassWorld")

    var world_floor := StaticBody3D.new()
    world_floor.name = "WorldCollision"
    var boundary := CollisionShape3D.new()
    boundary.shape = WorldBoundaryShape3D.new()
    world_floor.add_child(boundary)
    add_child(world_floor)

    var road_material := _make_asphalt_material()
    var road := BoxMesh.new()
    road.size = Vector3(18.0, 0.16, 360.0)
    _add_mesh(road, road_material, Vector3(0.0, 0.02, -55.0), "MainAsphaltRoad")

    var sidewalk_material := StandardMaterial3D.new()
    sidewalk_material.albedo_color = Color(0.62, 0.65, 0.63)
    sidewalk_material.roughness = 0.88
    var curb_material := StandardMaterial3D.new()
    curb_material.albedo_color = Color(0.82, 0.78, 0.62)
    curb_material.roughness = 0.82
    _add_box(Vector3(0.0, 0.04, -55.0), Vector3(2.4, 0.12, 360.0), sidewalk_material, "RoadMedian")
    _add_box(Vector3(-10.1, 0.12, -55.0), Vector3(2.1, 0.22, 360.0), sidewalk_material, "LeftSidewalk")
    _add_box(Vector3(10.1, 0.12, -55.0), Vector3(2.1, 0.22, 360.0), sidewalk_material, "RightSidewalk")
    _add_box(Vector3(-9.05, 0.18, -55.0), Vector3(0.22, 0.30, 360.0), curb_material, "LeftCurb")
    _add_box(Vector3(9.05, 0.18, -55.0), Vector3(0.22, 0.30, 360.0), curb_material, "RightCurb")

    var sand_material := StandardMaterial3D.new()
    sand_material.albedo_color = Color(0.72, 0.59, 0.36)
    sand_material.roughness = 1.0
    sand_material.albedo_texture = _make_sand_texture()
    var sand_mesh := PlaneMesh.new()
    sand_mesh.size = Vector2(78.0, 72.0)
    _add_mesh(sand_mesh, sand_material, Vector3(48.0, 0.015, 42.0), "SandLot")

    var ramp_material := StandardMaterial3D.new()
    ramp_material.albedo_color = Color(0.30, 0.33, 0.36)
    ramp_material.roughness = 0.74
    var ramp := BoxMesh.new()
    ramp.size = Vector3(8.5, 0.62, 15.0)
    var ramp_left := MeshInstance3D.new()
    ramp_left.name = "JumpRampLeft"
    ramp_left.mesh = ramp
    ramp_left.material_override = ramp_material
    ramp_left.position = Vector3(-16.5, 0.56, -43.0)
    ramp_left.rotation.x = -0.18
    add_child(ramp_left)
    var ramp_right := MeshInstance3D.new()
    ramp_right.name = "JumpRampRight"
    ramp_right.mesh = ramp
    ramp_right.material_override = ramp_material
    ramp_right.position = Vector3(16.5, 0.56, -103.0)
    ramp_right.rotation.x = 0.18
    add_child(ramp_right)

func _build_instances() -> void:
    var building_material := StandardMaterial3D.new()
    building_material.albedo_color = Color(0.88, 0.87, 0.81)
    building_material.roughness = 0.84
    building_material.albedo_texture = _make_building_texture()
    var building_mesh := BoxMesh.new()
    building_mesh.size = Vector3.ONE
    var buildings: Array[Transform3D] = []
    for i in range(24):
        var side := -1.0 if i % 2 == 0 else 1.0
        var width := _rng.randf_range(7.0, 11.0)
        var depth := _rng.randf_range(7.0, 12.0)
        var height := _rng.randf_range(8.0, 24.0)
        var x := side * _rng.randf_range(23.0, 36.0)
        var z := -168.0 + float(i) * 13.8
        var basis := Basis().scaled(Vector3(width, height, depth))
        buildings.append(Transform3D(basis, Vector3(x, height * 0.5, z)))
    _add_multimesh("BuildingInstances", building_mesh, buildings, building_material)

    var pole_material := StandardMaterial3D.new()
    pole_material.albedo_color = Color(0.16, 0.19, 0.22)
    pole_material.metallic = 0.82
    pole_material.roughness = 0.32
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.055
    pole_mesh.bottom_radius = 0.10
    pole_mesh.height = 5.4
    var poles: Array[Transform3D] = []
    var lamp_heads: Array[Transform3D] = []
    for i in range(22):
        var z := -158.0 + float(i) * 15.0
        for side in [-1.0, 1.0]:
            var x := side * 12.2
            poles.append(Transform3D(Basis.IDENTITY, Vector3(x, 2.7, z)))
            var head_basis := Basis().scaled(Vector3(0.68, 0.16, 0.30))
            lamp_heads.append(Transform3D(head_basis, Vector3(x - side * 0.30, 5.35, z)))
    _add_multimesh("StreetlightPoles", pole_mesh, poles, pole_material)

    var lamp_mesh := BoxMesh.new()
    lamp_mesh.size = Vector3.ONE
    var lamp_material := _make_emission_material(Color(1.0, 0.83, 0.48), 2.2)
    _add_multimesh("StreetlightLamps", lamp_mesh, lamp_heads, lamp_material)

    var barrier_material := StandardMaterial3D.new()
    barrier_material.albedo_color = Color(0.82, 0.48, 0.14)
    barrier_material.roughness = 0.8
    var barrier_mesh := BoxMesh.new()
    barrier_mesh.size = Vector3(3.0, 0.78, 0.55)
    var barriers: Array[Transform3D] = []
    for i in range(44):
        var z := -150.0 + float(i) * 6.7
        for side in [-1.0, 1.0]:
            barriers.append(Transform3D(Basis.IDENTITY, Vector3(side * 13.4, 0.39, z)))
    _add_multimesh("RoadBarriers", barrier_mesh, barriers, barrier_material)

    var trunk_material := StandardMaterial3D.new()
    trunk_material.albedo_color = Color(0.28, 0.18, 0.10)
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.18
    trunk_mesh.bottom_radius = 0.26
    trunk_mesh.height = 2.7
    var trunks: Array[Transform3D] = []
    var crowns: Array[Transform3D] = []
    for i in range(28):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * _rng.randf_range(19.0, 25.0)
        var z := -145.0 + float(i) * 10.2
        trunks.append(Transform3D(Basis.IDENTITY, Vector3(x, 1.35, z)))
        var tree_scale := _rng.randf_range(0.85, 1.2)
        crowns.append(Transform3D(Basis().scaled(Vector3(tree_scale, tree_scale, tree_scale)), Vector3(x, 3.0, z)))
    _add_multimesh("TreeTrunks", trunk_mesh, trunks, trunk_material)

    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.45
    crown_mesh.height = 2.7
    var crown_material := StandardMaterial3D.new()
    crown_material.albedo_color = Color(0.13, 0.34, 0.18)
    crown_material.roughness = 1.0
    _add_multimesh("TreeCrowns", crown_mesh, crowns, crown_material)

func _load_optional_gltf_models() -> void:
    var directory := DirAccess.open("res://assets/models")
    if directory == null:
        return
    var files := directory.get_files()
    var loaded_count := 0
    for file_name in files:
        var extension := file_name.get_extension().to_lower()
        if extension != "glb" and extension != "gltf":
            continue
        var resource_path := "res://assets/models/" + file_name
        var resource := ResourceLoader.load(resource_path)
        if resource is PackedScene:
            var model := (resource as PackedScene).instantiate()
            model.name = "Imported_" + file_name.get_basename()
            model.position = Vector3(-18.0 + float(loaded_count) * 5.0, 0.0, 12.0)
            add_child(model)
            loaded_count += 1

func _make_asphalt_material() -> StandardMaterial3D:
    var albedo := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    albedo.fill(Color(0.075, 0.085, 0.095, 1.0))
    for y in range(1024):
        for x in range(73, 78):
            albedo.set_pixel(x, y, Color(0.98, 0.72, 0.16, 1.0))
        for x in range(946, 951):
            albedo.set_pixel(x, y, Color(0.98, 0.72, 0.16, 1.0))
        for x in range(255, 259):
            albedo.set_pixel(x, y, Color(0.82, 0.84, 0.82, 1.0))
        for x in range(765, 769):
            albedo.set_pixel(x, y, Color(0.82, 0.84, 0.82, 1.0))
    for segment_start in range(0, 1024, 112):
        for y in range(segment_start, mini(segment_start + 54, 1024)):
            for x in range(509, 515):
                albedo.set_pixel(x, y, Color(0.96, 0.96, 0.90, 1.0))

    var normal := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    normal.fill(Color(0.5, 0.5, 1.0, 1.0))
    var roughness := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    roughness.fill(Color(0.91, 0.91, 0.91, 1.0))
    var metallic := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    metallic.fill(Color(0.035, 0.035, 0.035, 1.0))

    var material := StandardMaterial3D.new()
    material.albedo_texture = ImageTexture.create_from_image(albedo)
    material.normal_enabled = true
    material.normal_texture = ImageTexture.create_from_image(normal)
    material.normal_scale = 0.22
    material.roughness = 1.0
    material.roughness_texture = ImageTexture.create_from_image(roughness)
    material.metallic = 0.04
    material.metallic_texture = ImageTexture.create_from_image(metallic)
    return material

func _make_grass_texture() -> Texture2D:
    var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
    image.fill(Color(0.34, 0.46, 0.23, 1.0))
    for y in range(0, 256, 9):
        for x in range(256):
            if (x + y) % 23 < 3:
                image.set_pixel(x, y, Color(0.39, 0.51, 0.27, 1.0))
    return ImageTexture.create_from_image(image)

func _make_sand_texture() -> Texture2D:
    var image := Image.create(256, 256, false, Image.FORMAT_RGBA8)
    image.fill(Color(0.72, 0.59, 0.37, 1.0))
    for y in range(0, 256, 7):
        for x in range(256):
            if (x + y * 2) % 31 < 2:
                image.set_pixel(x, y, Color(0.79, 0.67, 0.44, 1.0))
    return ImageTexture.create_from_image(image)

func _make_building_texture() -> Texture2D:
    var image := Image.create(512, 512, false, Image.FORMAT_RGBA8)
    image.fill(Color(0.72, 0.73, 0.70, 1.0))
    for y in range(18, 500, 44):
        for x in range(16, 500, 42):
            var window_color := Color(0.13, 0.24, 0.31, 1.0)
            if (x / 42 + y / 44) % 4 == 0:
                window_color = Color(0.95, 0.70, 0.34, 1.0)
            for wy in range(y, mini(y + 25, 512)):
                for wx in range(x, mini(x + 22, 512)):
                    image.set_pixel(wx, wy, window_color)
    return ImageTexture.create_from_image(image)

func _make_emission_material(color: Color, energy: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = energy
    return material

func _add_mesh(mesh: Mesh, material: Material, position: Vector3, node_name: String) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = mesh
    instance.material_override = material
    instance.position = position
    add_child(instance)
    return instance

func _add_box(position: Vector3, size: Vector3, material: Material, node_name: String) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return _add_mesh(mesh, material, position, node_name)

func _add_multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D], material: Material) -> void:
    if transforms.is_empty():
        return
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    for i in range(transforms.size()):
        multi.set_instance_transform(i, transforms[i])
    var instance := MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = multi
    instance.material_override = material
    add_child(instance)
