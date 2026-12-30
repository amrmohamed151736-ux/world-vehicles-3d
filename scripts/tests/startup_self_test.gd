extends SceneTree

func _initialize() -> void:
    call_deferred("_run_startup_self_test")


func _send_touch(hud: Control, touch_index: int, pressed: bool, position: Vector2) -> void:
    var event := InputEventScreenTouch.new()
    event.index = touch_index
    event.pressed = pressed
    event.position = position
    hud.call("_input", event)


func _run_startup_self_test() -> void:
    var packed_scene := load("res://scenes/main.tscn") as PackedScene
    if packed_scene == null:
        push_error("SELF_TEST_FAIL: scenes/main.tscn could not be loaded.")
        quit(1)
        return
    var main_instance: Node = packed_scene.instantiate()
    root.add_child(main_instance)
    await process_frame

    var hud := main_instance.get_node_or_null("HUDLayer/TouchHUD") as Control
    if hud == null or not hud.is_inside_tree() or not hud.visible:
        push_error("SELF_TEST_FAIL: HUDLayer/TouchHUD is missing, outside the tree or hidden.")
        quit(1)
        return
    if not hud.has_method("get_visible_control_button_count") or not hud.has_method("get_action_button_center"):
        push_error("SELF_TEST_FAIL: TouchHUD input/test methods did not load.")
        quit(1)
        return

    var button_count: int = int(hud.call("get_visible_control_button_count"))
    if button_count < 5:
        push_error("SELF_TEST_FAIL: Expected at least 5 visible touch buttons; got %d." % button_count)
        quit(1)
        return

    var gas_center: Vector2 = hud.call("get_action_button_center", "throttle")
    var steer_center: Vector2 = hud.call("get_action_button_center", "steer_left")
    var boost_center: Vector2 = hud.call("get_action_button_center", "boost")
    if gas_center.x < 0.0 or steer_center.x < 0.0 or boost_center.x < 0.0:
        push_error("SELF_TEST_FAIL: GAS, STEER LEFT or TURBO touch buttons could not be located.")
        quit(1)
        return

    _send_touch(hud, 0, true, gas_center)
    _send_touch(hud, 1, true, steer_center)
    _send_touch(hud, 2, true, boost_center)
    var held_controls: Dictionary = hud.call("get_control_state")
    if float(held_controls.get("throttle", 0.0)) < 0.99 or float(held_controls.get("steer", 0.0)) > -0.99 or not bool(held_controls.get("boost", false)):
        push_error("SELF_TEST_FAIL: Simultaneous three-finger driving controls did not register.")
        quit(1)
        return

    _send_touch(hud, 1, false, steer_center)
    var remaining_controls: Dictionary = hud.call("get_control_state")
    if float(remaining_controls.get("throttle", 0.0)) < 0.99 or not bool(remaining_controls.get("boost", false)) or absf(float(remaining_controls.get("steer", 0.0))) > 0.01:
        push_error("SELF_TEST_FAIL: Releasing one touch incorrectly released another active control.")
        quit(1)
        return
    _send_touch(hud, 0, false, gas_center)
    _send_touch(hud, 2, false, boost_center)

    var manager := main_instance.get_node_or_null("VehicleManager")
    if manager == null:
        push_error("SELF_TEST_FAIL: VehicleManager is missing.")
        quit(1)
        return
    var vehicles: Array = manager.get("vehicles")
    if vehicles.size() != 3 or manager.get("active_vehicle") == null:
        push_error("SELF_TEST_FAIL: The three Phase 3 vehicles did not spawn correctly.")
        quit(1)
        return

    var garage_layer := main_instance.get_node_or_null("GarageLayer") as CanvasLayer
    if garage_layer == null or not garage_layer.is_inside_tree() or garage_layer.layer <= 10:
        push_error("SELF_TEST_FAIL: GarageLayer is missing or not above HUDLayer.")
        quit(1)
        return
    var garage_manager := manager.get_node_or_null("GarageManager")
    garage_manager.call("open_for", manager.get("active_vehicle"))
    await process_frame
    var garage_ui := garage_layer.get_node_or_null("GarageHUD") as Control
    if garage_ui == null or not garage_ui.is_inside_tree() or not garage_ui.visible:
        push_error("SELF_TEST_FAIL: GarageHUD was not added to GarageLayer.")
        quit(1)
        return
    if not garage_ui.has_method("configure") or not garage_ui.has_signal("upgrades_changed") or not garage_ui.has_signal("close_requested"):
        push_error("SELF_TEST_FAIL: GarageHUD script failed to load or its interface is incomplete.")
        quit(1)
        return
    var garage_vehicle_label := garage_ui.find_child("VehicleName", true, false)
    if garage_vehicle_label == null or not garage_vehicle_label is Label:
        push_error("SELF_TEST_FAIL: GarageHUD VehicleName label was not created.")
        quit(1)
        return

    garage_manager.call("_close_garage")
    await process_frame
    print("SELF_TEST_PASS: HUD + %d visible buttons; 3-finger GAS/STEER/TURBO; independent touch release; 3 vehicles; working GarageHUD on CanvasLayer 20." % button_count)
    main_instance.queue_free()
    await process_frame
    quit(0)
