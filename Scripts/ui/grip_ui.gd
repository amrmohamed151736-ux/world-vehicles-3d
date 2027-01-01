extends Control

# bars[wheel ref] = panel ref
var panels : Dictionary[Wheel, Control]

@onready var gradient := preload("res://Curves/grip_gradient.tres")

func initialize() -> void:
	var state := get_node_or_null("/root/global")
	if not is_instance_valid(state) or not is_instance_valid(state.player_car):
		panels.clear()
		return
	var car: Vehicle = state.player_car
	if car.wheels.size() < 4:
		return

	var panels_refs = [$Grid/RLPanel, $Grid/RRPanel, $Grid/FLPanel, $Grid/FRPanel]
	panels.clear()
	for i in range(4):
		if is_instance_valid(car.wheels[i]):
			panels[car.wheels[i]] = panels_refs[i]

func _process(delta: float) -> void:
	if not visible:
		set_process(false)
		return
	var state := get_node_or_null("/root/global")
	if not is_instance_valid(state) or not is_instance_valid(state.player_car):
		panels.clear()
		return
	if panels.is_empty() or not is_instance_valid(panels.keys()[0]):
		initialize()
		return
	
	for wheel in panels:
		var panel: Control = panels[wheel]
		var label = panel.get_node("Label")
		
		var spring_grip_decimals = str(int(wheel.get_spring_grip_influence() * 100) % 100)
		if len(spring_grip_decimals) == 1: spring_grip_decimals = "0" + spring_grip_decimals
		
		label.text = "Used Long Grip - %s\nUsed Lat Grip - %s\nSpring Grip - %s\nCompression - %s" % \
			[str(int(wheel.get_used_long_grip()) / 10),
			str(int(wheel.get_used_lat_grip()) / 10),
			str(int(wheel.get_spring_grip_influence())) + spring_grip_decimals,
			str(int(wheel.spring_prev * 100)) ]
		
		var grip_used = (wheel.get_used_lat_grip() + wheel.get_used_long_grip()) / (wheel.get_lat_grip() + wheel.get_long_grip())
		panel.get_node("WheelRect").modulate = lerp(panel.get_node("WheelRect").modulate, gradient.gradient.sample(grip_used), 0.5)
	
	$DownForce.text = "Weight: %s\n Downforce: %s" % \
		[ str(int(state.player_car.components.get_weight())),
		str(int(state.player_car.get_downforce_output())) ]
	
	$Speed.text = "Speed: %s" % str(int(state.player_car.get_forward_speed()))

func _on_visibility_changed() -> void:
	set_physics_process(true)
