extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _run() -> void:
	var packed_scene := load("res://world.tscn") as PackedScene
	if packed_scene == null:
		_fail("Could not load the upstream world.tscn main scene.")
		return

	var game := packed_scene.instantiate()
	root.add_child(game)
	paused = false
	await process_frame
	await process_frame

	var hud := game.get_node_or_null("MobileTouchHUD")
	if hud == null or not hud is CanvasLayer:
		_fail("The scene-instanced mobile CanvasLayer is missing.")
		return
	if hud.get_script() == null:
		_fail("The mobile HUD script did not load.")
		return

	for action in ["W", "S", "A", "D", "SPACE", "ESC", "RESET", "CAM", "TURBO", "HANDBRAKE"]:
		if not InputMap.has_action(action):
			_fail("Missing Input Map action: " + action)
			return

	var player := game.get_node_or_null("world/lc80_export")
	if player == null or not player is VehicleBody3D:
		_fail("The original VehicleBody3D player vehicle was not instantiated.")
		return
	if player.get_node_or_null("SpringArm3D/Camera3D") == null:
		_fail("The original vehicle chase camera did not load.")
		return

	var menu := game.get_node_or_null("MainMenu")
	if menu == null or not menu.visible:
		_fail("The original game menu is not visible at startup.")
		return
	if hud.visible:
		_fail("Driving controls should be hidden until the player starts.")

	if not hud.run_multitouch_self_test():
		_fail("Three-finger GAS + LEFT + TURBO input or independent release failed.")
		return

	print("ANDROID_STARTUP_SELF_TEST: PASS — upstream vehicle, menu, chase camera, touch CanvasLayer and independent multi-touch actions are ready.")
	game.queue_free()
	await process_frame
	quit(0)
