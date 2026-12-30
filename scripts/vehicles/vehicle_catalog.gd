extends RefCounted
class_name VehicleCatalog

const DATA_DIRECTORY: String = "res://data/vehicles/"
const VEHICLE_IDS: Array[String] = [
    "sports_car",
    "superbike",
    "fighter_jet"
]


static func load_vehicle_data(vehicle_id: String) -> Dictionary:
    if not VEHICLE_IDS.has(vehicle_id):
        push_error("Unknown vehicle data id: %s" % vehicle_id)
        return {}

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
        push_error(
            "Invalid JSON in %s: %s" % [
                file_path,
                parser.get_error_message()
            ]
        )
        return {}

    var parsed_data: Variant = parser.data
    if typeof(parsed_data) != TYPE_DICTIONARY:
        push_error("Vehicle JSON root must be an object: %s" % file_path)
        return {}

    return parsed_data
