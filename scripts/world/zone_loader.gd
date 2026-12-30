extends Node3D
class_name ZoneLoader

const CULL_INTERVAL: float = 0.4
var _zones: Array[Dictionary] = []
var _cull_timer: float = 0.0
var _grass_texture: ImageTexture
var _sand_texture: ImageTexture
var _asphalt_material: ShaderMaterial


func _ready() -> void:
    _grass_texture = _create_procedural_texture(false)
    _sand_texture = _create_procedural_texture(true)
    _asphalt_material = _create_asphalt_material()
    _build_world_ground()
    _build_highway_zone()
    _build_airfield_zone()
    _build_desert_zone()
    _build_downtown_zone()
    _update_zone_visibility()


func _process(delta: float) -> void:
    _cull_timer += delta
    if _cull_timer < CULL_INTERVAL:
        return
    _cull_timer = 0.0
    _update_zone_visibility()


func _register_zone(zone_name: String, root: Node3D, center: Vector3, visible_distance: float) -> void:
    root.name = zone_name
    add_child(root)
    _zones.append({"root": root, "center": center, "distance": visible_distance})


func _update_zone_visibility() -> void:
    var focus := Vector3.ZERO
    var active_vehicles := get_tree().get_nodes_in_group("active_vehicle")
    if not active_vehicles.is_empty() and active_vehicles[0] is Node3D:
        focus = (active_vehicles[0] as Node3D).global_position
    for zone in _zones:
        var zone_root: Node3D = zone["root"]
        var zone_center: Vector3 = zone["center"]
        var horizontal_focus := Vector2(focus.x, focus.z)
        var horizontal_center := Vector2(zone_center.x, zone_center.z)
        zone_root.visible = horizontal_focus.distance_to(horizontal_center) <= float(zone["distance"])


func _build_world_ground() -> void:
    var ground := MeshInstance3D.new()
    ground.name = "WorldGround"
    var plane := PlaneMesh.new()
    plane.size = Vector2(920.0, 920.0)
    ground.mesh = plane
    ground.position = Vector3(0.0, -0.085, 0.0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.42, 0.62, 0.36, 1.0)
    material.albedo_texture = _grass_texture
    material.roughness = 1.0
    material.uv1_scale = Vector3(76.0, 76.0, 1.0)
    ground.material_override = material
    add_child(ground)


func _build_highway_zone() -> void:
    var root := Node3D.new()
    var asphalt := Color(0.075, 0.085, 0.095, 1.0)
    var rail_color := Color(0.58, 0.62, 0.64, 1.0)
    var line_color := Color(0.92, 0.9, 0.78, 1.0)

    _add_box(root, Vector3(16.0, 0.18, 80.0), asphalt, Vector3(0.0, 0.02, -130.0), "NorthFeederRoad")
    _add_box(root, Vector3(16.0, 0.18, 80.0), asphalt, Vector3(0.0, 0.02, 130.0), "SouthFeederRoad")
    _add_box(root, Vector3(120.0, 0.18, 16.0), asphalt, Vector3(-235.0, 0.02, 40.0), "DowntownAccessRoad")
    _add_box(root, Vector3(120.0, 0.18, 16.0), asphalt, Vector3(235.0, 0.02, -65.0), "DesertAccessRoad")
    _add_box(root, Vector3(18.0, 0.18, 360.0), asphalt, Vector3(-170.0, 0.02, 0.0), "HighwayWest")
    _add_box(root, Vector3(18.0, 0.18, 360.0), asphalt, Vector3(170.0, 0.02, 0.0), "HighwayEast")
    _add_box(root, Vector3(360.0, 0.18, 18.0), asphalt, Vector3(0.0, 0.02, -170.0), "HighwayNorth")
    _add_box(root, Vector3(360.0, 0.18, 18.0), asphalt, Vector3(0.0, 0.02, 170.0), "HighwaySouth")

    _add_box(root, Vector3(0.28, 0.025, 342.0), line_color, Vector3(-178.7, 0.125, 0.0), "WestEdgeLine")
    _add_box(root, Vector3(0.28, 0.025, 342.0), line_color, Vector3(-161.3, 0.125, 0.0), "WestEdgeLineInner")
    _add_box(root, Vector3(0.28, 0.025, 342.0), line_color, Vector3(161.3, 0.125, 0.0), "EastEdgeLineInner")
    _add_box(root, Vector3(0.28, 0.025, 342.0), line_color, Vector3(178.7, 0.125, 0.0), "EastEdgeLine")
    _add_box(root, Vector3(342.0, 0.025, 0.28), line_color, Vector3(0.0, 0.125, -178.7), "NorthEdgeLine")
    _add_box(root, Vector3(342.0, 0.025, 0.28), line_color, Vector3(0.0, 0.125, 178.7), "SouthEdgeLine")

    for side in [-1.0, 1.0]:
        _add_box(root, Vector3(0.45, 0.85, 340.0), rail_color, Vector3(side * 182.0, 0.58, 0.0), "LongGuardrail")
        _add_box(root, Vector3(340.0, 0.85, 0.45), rail_color, Vector3(0.0, 0.58, side * 182.0), "CrossGuardrail")

    var sign_positions: Array[Vector3] = [
        Vector3(-188.0, 4.2, -100.0), Vector3(-188.0, 4.2, 105.0),
        Vector3(188.0, 4.2, -100.0), Vector3(188.0, 4.2, 105.0),
        Vector3(-90.0, 4.2, -188.0), Vector3(95.0, 4.2, 188.0)
    ]
    for position in sign_positions:
        _add_box(root, Vector3(0.22, 3.2, 0.22), rail_color, position - Vector3(0.0, 1.7, 0.0), "SpeedSignPost")
        _add_box(root, Vector3(2.8, 1.35, 0.18), Color(0.08, 0.28, 0.42, 1.0), position, "SpeedSignBoard")
        _add_box(root, Vector3(1.9, 0.12, 0.08), Color(0.95, 0.91, 0.72, 1.0), position + Vector3(0.0, 0.12, -0.11), "SpeedSignMark")

    _register_zone("HighwayLoopZone", root, Vector3(0.0, 0.0, 0.0), 430.0)


func _build_airfield_zone() -> void:
    var root := Node3D.new()
    var runway_material := Color(0.14, 0.15, 0.17, 1.0)
    var stripe := Color(0.9, 0.89, 0.78, 1.0)
    _add_box(root, Vector3(36.0, 0.18, 360.0), runway_material, Vector3(42.0, 0.04, -110.0), "ExtendedRunway")
    _add_box(root, Vector3(0.4, 0.035, 348.0), stripe, Vector3(24.3, 0.15, -110.0), "RunwayEdgeLeft")
    _add_box(root, Vector3(0.4, 0.035, 348.0), stripe, Vector3(59.7, 0.15, -110.0), "RunwayEdgeRight")
    for index in range(15):
        var stripe_z: float = -278.0 + float(index) * 24.0
        _add_box(root, Vector3(0.42, 0.035, 10.0), stripe, Vector3(42.0, 0.15, stripe_z), "RunwayCenterStripe")

    var hangar_color := Color(0.48, 0.53, 0.57, 1.0)
    var roof_color := Color(0.25, 0.31, 0.37, 1.0)
    for row in range(2):
        for column in range(2):
            var x: float = 92.0 + float(column) * 43.0
            var z: float = -75.0 - float(row) * 76.0
            _add_box(root, Vector3(32.0, 12.0, 24.0), hangar_color, Vector3(x, 6.0, z), "HangarBody")
            _add_box(root, Vector3(35.0, 1.5, 27.0), roof_color, Vector3(x, 12.6, z), "HangarRoof")
            _add_box(root, Vector3(12.0, 8.0, 0.3), Color(0.1, 0.15, 0.19, 1.0), Vector3(x, 4.0, z + 12.15), "HangarDoor")

    var ring_material := StandardMaterial3D.new()
    ring_material.albedo_color = Color(0.1, 0.85, 0.94, 1.0)
    ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    for index in range(6):
        var ring := MeshInstance3D.new()
        ring.name = "AerialTrainingRing"
        var torus := TorusMesh.new()
        torus.inner_radius = 0.18
        torus.outer_radius = 4.0
        torus.rings = 12
        torus.ring_segments = 8
        ring.mesh = torus
        ring.material_override = ring_material
        ring.rotation.x = deg_to_rad(90.0)
        ring.position = Vector3(42.0 + (float(index % 2) - 0.5) * 8.0, 13.0 + float(index % 3) * 3.5, -42.0 - float(index) * 34.0)
        root.add_child(ring)
    _register_zone("AirfieldExpansionZone", root, Vector3(80.0, 0.0, -115.0), 330.0)


func _build_desert_zone() -> void:
    var root := Node3D.new()
    var sand := StandardMaterial3D.new()
    sand.albedo_color = Color(0.9, 0.82, 0.67, 1.0)
    sand.albedo_texture = _sand_texture
    sand.roughness = 1.0
    sand.uv1_scale = Vector3(18.0, 18.0, 1.0)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(290.0, 280.0)
    ground.mesh = plane
    ground.position = Vector3(365.0, -0.02, -65.0)
    ground.material_override = sand
    root.add_child(ground)

    var dune_colors: Array[Color] = [
        Color(0.72, 0.53, 0.31, 1.0),
        Color(0.61, 0.43, 0.26, 1.0),
        Color(0.78, 0.6, 0.37, 1.0)
    ]
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261230
    for index in range(18):
        var dune := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radial_segments = 24
        sphere.rings = 12
        dune.mesh = sphere
        dune.scale = Vector3(rng.randf_range(12.0, 26.0), rng.randf_range(2.5, 6.5), rng.randf_range(16.0, 30.0))
        dune.position = Vector3(260.0 + rng.randf_range(0.0, 210.0), -0.5, -175.0 + rng.randf_range(0.0, 220.0))
        var dune_material := StandardMaterial3D.new()
        dune_material.albedo_color = dune_colors[index % dune_colors.size()]
        dune_material.albedo_texture = _sand_texture
        dune_material.roughness = 1.0
        dune_material.uv1_scale = Vector3(3.0, 3.0, 1.0)
        dune.material_override = dune_material
        root.add_child(dune)

    var ramp_color := Color(0.55, 0.36, 0.2, 1.0)
    for index in range(3):
        var ramp := _add_box(root, Vector3(18.0, 2.0, 12.0), ramp_color, Vector3(320.0 + float(index) * 50.0, 1.0, -44.0 + float(index) * 48.0), "DesertJumpRamp")
        ramp.rotation.x = -0.22

    for index in range(7):
        var mountain := MeshInstance3D.new()
        var cone := CylinderMesh.new()
        cone.top_radius = 0.0
        cone.bottom_radius = 24.0 + float(index % 3) * 8.0
        cone.height = 40.0 + float(index % 4) * 11.0
        cone.radial_segments = 6
        mountain.mesh = cone
        mountain.position = Vector3(230.0 + float(index) * 45.0, cone.height * 0.5 - 1.0, -245.0 - float(index % 2) * 35.0)
        var mountain_material := StandardMaterial3D.new()
        mountain_material.albedo_color = Color(0.42, 0.36, 0.29, 1.0)
        mountain_material.roughness = 1.0
        mountain.material_override = mountain_material
        root.add_child(mountain)
    _register_zone("DesertOffroadZone", root, Vector3(365.0, 0.0, -65.0), 310.0)


func _build_downtown_zone() -> void:
    var root := Node3D.new()
    var concrete := StandardMaterial3D.new()
    concrete.albedo_color = Color(0.3, 0.33, 0.34, 1.0)
    concrete.roughness = 1.0
    var city_ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(260.0, 250.0)
    city_ground.mesh = plane
    city_ground.position = Vector3(-340.0, -0.025, 40.0)
    city_ground.material_override = concrete
    root.add_child(city_ground)
    var road_material := Color(0.08, 0.09, 0.1, 1.0)
    _add_box(root, Vector3(255.0, 0.15, 18.0), road_material, Vector3(-340.0, 0.06, 40.0), "DowntownMainStreet")
    _add_box(root, Vector3(18.0, 0.15, 240.0), road_material, Vector3(-340.0, 0.06, 40.0), "DowntownCrossStreet")

    var building_mesh := BoxMesh.new()
    building_mesh.size = Vector3.ONE
    var building_material := StandardMaterial3D.new()
    building_material.albedo_color = Color(0.38, 0.43, 0.47, 1.0)
    building_material.roughness = 0.95
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = building_mesh
    multi.instance_count = 44
    var rng := RandomNumberGenerator.new()
    rng.seed = 8675309
    for index in range(multi.instance_count):
        var width: float = rng.randf_range(12.0, 25.0)
        var height: float = rng.randf_range(16.0, 62.0)
        var depth: float = rng.randf_range(12.0, 24.0)
        var x: float = -340.0 + rng.randf_range(-112.0, 112.0)
        var z: float = 40.0 + rng.randf_range(-105.0, 105.0)
        if absf(x + 340.0) < 22.0 or absf(z - 40.0) < 22.0:
            x += 32.0
        var transform := Transform3D(Basis.IDENTITY.scaled(Vector3(width, height, depth)), Vector3(x, height * 0.5, z))
        multi.set_instance_transform(index, transform)
    var buildings := MultiMeshInstance3D.new()
    buildings.name = "DowntownBuildingsBatched"
    buildings.multimesh = multi
    buildings.material_override = building_material
    root.add_child(buildings)
    _register_zone("DowntownZone", root, Vector3(-340.0, 0.0, 40.0), 300.0)


func _create_procedural_texture(sand_surface: bool) -> ImageTexture:
    var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
    for y in range(128):
        for x in range(128):
            var noise: float = sin(float(x) * 12.9898 + float(y) * 78.233) * 0.5
            noise += sin(float(x) * 0.73 - float(y) * 1.19) * 0.25
            if sand_surface:
                var ripple: float = sin(float(y) * 0.19 + sin(float(x) * 0.055) * 2.2) * 0.028
                var grain: float = noise * 0.018
                image.set_pixel(x, y, Color(0.64 + ripple + grain, 0.47 + ripple * 0.72 + grain, 0.29 + ripple * 0.38 + grain, 1.0))
            else:
                var grid: bool = (x % 32 == 0) or (y % 32 == 0)
                var variation: float = noise * 0.022
                var base := Color(0.23 + variation, 0.4 + variation, 0.23 + variation, 1.0)
                if grid:
                    base = base.darkened(0.12)
                image.set_pixel(x, y, base)
    return ImageTexture.create_from_image(image)


func _create_asphalt_material() -> ShaderMaterial:
    var shader := Shader.new()
    shader.code = "shader_type spatial;\nfloat hash21(vec2 p) { p = fract(p * vec2(127.1, 311.7)); p += dot(p, p + 19.19); return fract(p.x * p.y); }\nvoid fragment() { vec2 p = UV * 42.0; float grain = hash21(floor(p * 4.0)); float lane = (1.0 - smoothstep(0.008, 0.02, abs(UV.x - 0.5))) * (1.0 - step(9.0, mod(UV.y * 72.0, 18.0))); float edge = max(1.0 - smoothstep(0.004, 0.012, abs(UV.x - 0.08)), 1.0 - smoothstep(0.004, 0.012, abs(UV.x - 0.92))); vec3 color = vec3(0.045, 0.052, 0.062) + (grain - 0.5) * 0.028; color = mix(color, vec3(0.88, 0.89, 0.84), lane); color = mix(color, vec3(0.88, 0.66, 0.24), edge * 0.8); ALBEDO = color; ROUGHNESS = 0.96; }"
    var material := ShaderMaterial.new()
    material.shader = shader
    return material


func _add_box(parent: Node3D, size: Vector3, color: Color, position: Vector3, node_name: String) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    var lower_name: String = node_name.to_lower()
    var is_asphalt: bool = (lower_name.contains("road") or lower_name.contains("highway") or lower_name.contains("runway") or lower_name.contains("street")) and not (lower_name.contains("edge") or lower_name.contains("line") or lower_name.contains("stripe"))
    instance.material_override = _asphalt_material if is_asphalt and _asphalt_material != null else material
    instance.position = position
    parent.add_child(instance)
    return instance
