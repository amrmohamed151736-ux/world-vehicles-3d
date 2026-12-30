extends SceneTree

func _initialize() -> void:
    call_deferred("_run_startup_self_test")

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
    if hud == null:
        push_error("SELF_TEST_FAIL: HUDLayer/TouchHUD does not exist.")
        quit(1)
        return
    if not hud.is_inside_tree() or not hud.visible:
        push_error("SELF_TEST_FAIL: TouchHUD is outside the tree or hidden.")
        quit(1)
        return
    if not hud.has_method("get_visible_control_button_count"):
        push_error("SELF_TEST_FAIL: TouchHUD button-count method is missing.")
        quit(1)
        return
    var button_count: int = int(hud.call("get_visible_control_button_count"))
    if button_count < 5:
        push_error("SELF_TEST_FAIL: Expected at least 5 visible touch buttons; got %d." % button_count)
        quit(1)
        return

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
    garage_manager.call("_close_garage")
    await process_frame

    print("SELF_TEST_PASS: TouchHUD in-tree; %d visible touch buttons; 3 vehicles; GarageHUD on CanvasLayer 20." % button_count)
    main_instance.queue_free()
    await process_frame
    quit(0)
