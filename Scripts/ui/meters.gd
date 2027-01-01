extends Control

@onready var speedometer := $BG/SpeedBar
@onready var accelmeter := $BG/AccelBar
@onready var brakemeter := $BG/BrakeBar
@onready var speed_label := $BG/SpeedLabel

@onready var boostmeter = $BG2/BoostBar
@onready var boost_label = $BG2/BoostLabel

func _process(delta: float) -> void:
	var state := get_node_or_null("/root/global")
	if not is_instance_valid(state) or not is_instance_valid(state.player_car):
		return
	var car: Vehicle = state.player_car

	speedometer.value = car.get_forward_speed() * 10.0
	speedometer.max_value = car.components.get_top_speed() * 10.0
	speed_label.text = str(abs(int(car.get_forward_speed())))
	accelmeter.value = car.current_accel * 100.0
	brakemeter.value = car.current_brake * 100.0

	boostmeter.value = float(round(car.get_boost_output() * 100) - 100) * 100.0
	boostmeter.max_value = car.components.get_boost() * 100 * 100.0 + 0.1
	boost_label.text = str(int(round(car.get_boost_output() * 100)) - 100)
