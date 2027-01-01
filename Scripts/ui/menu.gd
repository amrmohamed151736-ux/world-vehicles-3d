extends Control

var _start_pending := false


func _ready() -> void:
	# Make the primary action explicitly available to mouse, keyboard and Android touch.
	var play_button := $VBox/Continue as Button
	play_button.disabled = false
	$VBox/Continue/Label.text = "PLAY"
	play_button.mouse_filter = Control.MOUSE_FILTER_STOP
	play_button.focus_mode = Control.FOCUS_ALL
	var save_button := $VBox/Save as Button
	save_button.disabled = false
	save_button.mouse_filter = Control.MOUSE_FILTER_STOP
	save_button.focus_mode = Control.FOCUS_ALL
	call_deferred("_refresh_profile_ui")


func _refresh_profile_ui() -> void:
	if global.player_data == null:
		global.load_player_data()
	update_player_data()


func _physics_process(delta: float) -> void:
	if visible:
		position.x = lerp(position.x, 0.0, 0.03)
	else:
		position.x = -size.x

	if Input.is_action_just_pressed("ui_cancel"):
		if not is_instance_valid(global.player_car):
			return
		if global.player_in_autoshop:
			return
		if not visible:
			global.ui_manager.show_unique_children(["Menu"])
		else:
			global.ui_manager.show_usual()
			if OS.get_name() != "Android":
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func update_player_data() -> void:
	if global.player_data == null:
		return
	$Cash.text = "$%d" % int(global.player_data.cash)
	var vehicle_name := "Oddi"
	if global.player_data.vehicle != null and not global.player_data.vehicle.model.is_empty():
		vehicle_name = global.player_data.vehicle.model
	if is_instance_valid(global.player_car):
		vehicle_name = global.player_car.components.model
	$Vehicle.text = "Car: " + vehicle_name
	$Tier.text = "Tier 1"
	$VBox/User.text = global.player_data.user


func _on_continue_pressed() -> void:
	if _start_pending:
		return
	_start_pending = true
	var play_button := $VBox/Continue as Button
	play_button.disabled = true
	await global.ui_manager.enable_black()
	var started := global.start_game()
	await get_tree().process_frame
	if started:
		global.ui_manager.show_usual()
	else:
		global.ui_manager.show_unique_children(["Menu"])
	update_player_data()
	await global.ui_manager.disable_black()
	play_button.disabled = false
	_start_pending = false


func _on_exit_pressed() -> void:
	await global.ui_manager.enable_black()
	get_tree().quit()


func _on_save_pressed() -> void:
	if global.player_data == null:
		global.load_player_data()
	await global.ui_manager.enable_black()
	var saved := global.save_player_data()
	await global.ui_manager.disable_black()
	if saved:
		print("Player save completed successfully.")


func _on_trophies_pressed() -> void:
	$"../Trophies".visible = !$"../Trophies".visible
	$"../Trophies".update()
