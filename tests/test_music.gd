extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_music.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var m = root.get_node("Music")
	var v = root.get_node("Voice")
	for track in m.TRACKS:  # stand-in sound for any track without a file yet
		if not m.players.has(track):
			m.add_track(track, load("res://sounds/voice/narrator_f1edb2d7.ogg").duplicate())
	check("tracks loop on the Music bus", m.players.values().all(func(p): return p.stream.loop and p.bus == &"Music") and AudioServer.get_bus_index("Music") > 0)
	check("cafe has the story track", m.track_for("res://scenes/cafe.tscn", "golden") == "story")
	check("the storm is silent", m.track_for("res://scenes/cafe.tscn", "storm") == "")
	check("silent rooms are real scenes", m.SILENT_ROOMS.all(func(r): return ResourceLoader.exists("res://scenes/%s.tscn" % r)))
	check("prayer hall is silent", m.track_for("res://scenes/shas_prayer_hall.tscn", "bright") == "")

	var title: Node = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title)
	check("title screen starts the menu track", m.current == "menu")
	title.free()
	m._process(m.FADE_SEC)
	check("menu fades in", is_equal_approx(m.players["menu"].volume_db, m.TRACKS["menu"][1]) and not m.players["menu"].stream_paused)
	m.set_room("res://scenes/cafe.tscn", "")
	m._process(m.FADE_SEC)
	check("crossfades to the story track", m.players["menu"].stream_paused and is_equal_approx(m.players["story"].volume_db, m.TRACKS["story"][1]))
	v._busy = true
	m._process(m.DUCK_SEC)
	check("lower while someone speaks", is_equal_approx(m.players["story"].volume_db, m.TRACKS["story"][1] + m.DUCK_DB))
	v._busy = false
	m._process(m.DUCK_SEC)
	check("comes back up", is_equal_approx(m.players["story"].volume_db, m.TRACKS["story"][1]))
	m.set_room("res://scenes/rain_corridor.tscn", "storm")
	m._process(m.FADE_SEC)
	check("fades to silence", m.players.values().all(func(p): return p.stream_paused))

	var settings = root.get_node("Settings")
	var was: float = settings.get_value("music")
	settings.set_value("music", 0.5)
	check("music slider sets the Music bus", is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.5))
	settings.set_value("music", was)
	root.size = Vector2i(1920, 1080)
	var menu = load("res://scenes/ui/settings_menu.gd").new()
	root.add_child(menu)
	await process_frame
	await process_frame
	var panel: Control = menu.find_children("*", "PanelContainer", true, false)[0]
	print("settings panel ", panel.size, " in ", menu.get_viewport().get_visible_rect().size)
	check("settings menu still fits the screen", panel.size.y <= menu.get_viewport().get_visible_rect().size.y)
	menu.free()
	quit(1 if failed else 0)
