extends Panel

const chosen_scale := 0.5

var paths : Array[RoadPath]
var water_bodies : Array[Path3D]

@onready var static_map := $StaticMap
@onready var dynamic_map := $DynamicMap
@onready var map
var terrain: Terrain3D
var _mobile_update_elapsed := 0.0
const MOBILE_UPDATE_INTERVAL := 1.0 / 12.0

func update_offset(pos : Vector2) -> void:
	static_map.position = pos * chosen_scale + get_rect().size / 2.0 - static_map.get_rect().size / 2.0
	dynamic_map.position = pos * chosen_scale + get_rect().size / 2.0 - dynamic_map.get_rect().size / 2.0

func _ready() -> void:
	static_map.scale = Vector2(chosen_scale, chosen_scale)
	dynamic_map.scale = Vector2(chosen_scale, chosen_scale)
	map = get_tree().get_first_node_in_group("map")
	if not is_instance_valid(map):
		set_process(false)
		push_warning("Map UI: map node is not ready; dynamic tracking is disabled.")
		return
	terrain = map.get_node_or_null("Terrain") as Terrain3D

	if !static_map.has_drawn and is_instance_valid(terrain):
		static_map.paths = paths
		static_map.water_bodies = water_bodies
		static_map.map = map
		static_map.terrain = terrain
		static_map.races = map.get_node_or_null("Races")
		static_map.autoshops = map.get_node_or_null("Autoshops")
		static_map.queue_redraw()

func _process(delta: float) -> void:
	if not is_instance_valid(dynamic_map):
		return
	if OS.get_name() == "Android":
		_mobile_update_elapsed += delta
		if _mobile_update_elapsed < MOBILE_UPDATE_INTERVAL:
			return
		_mobile_update_elapsed = 0.0
	var pos := Vector2.ZERO
	var state := get_node_or_null("/root/global")
	if is_instance_valid(state) and is_instance_valid(state.player_car):
		var pc: Vehicle = state.player_car
		pos = Vector2(pc.global_position.x, pc.global_position.z)
	
	dynamic_map.center = pos
	dynamic_map.queue_redraw()
	
	update_offset(-pos)
