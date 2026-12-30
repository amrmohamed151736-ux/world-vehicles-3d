extends RefCounted
class_name VehicleCatalog

const DATA_DIRECTORY: String = "res://data/vehicles/"


static func load_all_vehicle_data() -> Dictionary:
    var definitions: Dictionary = {}
    var directory := DirAccess.open(DATA_DIRECTORY)
    if directory == null:
        push_error("Could not open vehicle data directory: %s" % DATA_DIRECTORY)
        return definitions

    directory.list_dir_begin()
    var file_name: String = directory.get_next()
    while not file_name.is_empty():
        if not directory.current_is_dir() and file_name.to_lower().ends_with(".json"):
            var vehicle_id: String = file_name.get_basename()
            var definition: Dictionary = load_vehicle_data(vehicle_id)
            if not definition.is_empty():
                definitions[vehicle_id] = definition
        file_name = directory.get_next()
    directory.list_dir_end()
    return definitions


static func load_vehicle_data(vehicle_id: String) -> Dictionary:
    var file_path: String = DATA_DIRECTORY + vehicle_id + ".json"
    if not FileAccess.file_exists(file_path):
        push_error("Vehicle data file was not found: %s" % file_path)
        return {}

    var file := FileAccess.open(file_path, FileAccess.READ)
    if file == null:
        push_error("Could not open vehicle data file: %s" % file_path)
        return {}

    var parser := JSON.new()
    var parse_result: Error = parser.parse(file.get_as_text())
    if parse_result != OK:
        push_error("Invalid JSON in %s: %s" % [file_path, parser.get_error_message()])
        return {}

    var parsed_data: Variant = parser.data
    if typeof(parsed_data) != TYPE_DICTIONARY:
        push_error("Vehicle JSON root must be an object: %s" % file_path)
        return {}
    return parsed_data


static func get_optional_model_path(definition: Dictionary) -> String:
    var model_path: String = str(definition.get("model_path", "")).strip_edges()
    if model_path.is_empty():
        return ""
    if not model_path.to_lower().ends_with(".glb"):
        push_warning("Vehicle model_path must point to a .glb file: %s" % model_path)
        return ""
    if not ResourceLoader.exists(model_path):
        push_warning("Vehicle GLB model is not present yet; using procedural fallback: %s" % model_path)
        return ""
    return model_path
