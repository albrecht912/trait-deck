extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_settings.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.path = "user://test_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))
	settings.load_settings()

	# Audio buses
	check("voice and ambience buses exist", AudioServer.get_bus_index("Voice") > 0 and AudioServer.get_bus_index("Ambience") > 0)
	settings.set_value("voice", 0.5)
	check("dialogue slider sets the Voice bus", is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice"))), 0.5))
	settings.set_value("master", 0.0)
	check("master at zero mutes", AudioServer.is_bus_mute(0))
	check("speech fallback follows master × dialogue", is_zero_approx(settings.voice_gain()))
	settings.set_value("master", 0.8)
	check("speech gain", is_equal_approx(settings.voice_gain(), 0.4))
	check("voice player on Voice bus", root.get_node("Voice")._player.bus == &"Voice")
	var amb = load("res://scenes/ambience.gd").new()
	root.add_child(amb)
	check("ambience on Ambience bus", amb.players.values().all(func(p): return p.bus == &"Ambience"))
	amb.free()

	# Display
	settings.set_value("anti_aliasing", 0)
	check("anti-aliasing off", root.msaa_3d == Viewport.MSAA_DISABLED and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED)
	settings.set_value("anti_aliasing", 5)
	check("anti-aliasing 8x + SMAA", root.msaa_3d == Viewport.MSAA_8X and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA)

	var main: Node = load("res://scenes/main_scene.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var env: Environment = settings.environment()
	settings.set_value("brightness", 1.3)
	settings.set_value("post_processing", false)
	check("brightness applied", env != null and is_equal_approx(env.adjustment_brightness, 1.3))
	check("post-processing off disables glow", env != null and not env.glow_enabled)

	# Save and reload
	settings.save_settings()
	settings.values = settings.DEFAULTS.duplicate()
	settings.load_settings()
	check("saved values come back", is_equal_approx(settings.get_value("voice"), 0.5) and settings.get_value("anti_aliasing") == 5 \
		and not settings.get_value("post_processing") and is_equal_approx(settings.get_value("brightness"), 1.3))

	# Pause over a cutscene: the pause screen must sit above it so it can be clicked.
	var cut = load("res://scenes/ui/cutscene_ui.gd").new()
	cut._lines = [["", "A line."]]
	root.add_child(cut)
	main._open_pause_menu()
	var pause: CanvasLayer = main._active_pause_screen
	check("pause screen sits above cutscenes", pause.layer > cut.layer)
	check("game paused", paused)
	pause._on_settings_button_pressed()
	await process_frame
	var menu: CanvasLayer = null
	for c in pause.get_children():
		if c.get_script() and c.get_script().resource_path.ends_with("settings_menu.gd"):
			menu = c
	check("settings opens from pause", menu != null and menu.layer > pause.layer and menu.can_process())
	if menu:
		var esc := InputEventAction.new()
		esc.action = "ui_cancel"
		esc.pressed = true
		root.push_input(esc)
		await process_frame
		await process_frame
		check("Esc closes settings but stays paused", not is_instance_valid(menu) or menu.is_queued_for_deletion())
		check("still paused after closing settings", paused and is_instance_valid(pause))

	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))
	paused = false
	quit(1 if failed else 0)
