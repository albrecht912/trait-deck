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
	check("every track has its file", m.TRACKS.keys().all(func(t): return m.players.has(t)))
	check("tracks loop on the Music bus", m.players.values().all(func(p): return p.stream.loop and p.bus == &"Music") and AudioServer.get_bus_index("Music") > 0)
	var steps: Array = load("res://scenes/story.gd").STEPS
	check("every step names a real track or none", steps.all(func(st): return not st.has("music") or m.TRACKS.has(st["music"])))
	check("every track is used", m.TRACKS.keys().all(func(t): return steps.any(func(st): return st.get("music", "") == t)))
	var quiet := ["musolla", "left_side_mosque", "shas_prayer_hall", "shas_foyer", "rain_corridor"]
	check("no music in the prayer places or the storm", steps.all(func(st): return st.has("music") != quiet.has(st["room"].get_file().get_basename())))

	var title: Node = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title)
	check("title screen starts the title track", m.current == "title")
	title.free()
	m._process(m.FADE_SEC)
	check("title fades in", is_equal_approx(m.players["title"].volume_db, m.TRACKS["title"][1]) and not m.players["title"].stream_paused)
	m.play("cafe")
	m._process(m.FADE_SEC)
	check("crossfades to the cafe track", m.players["title"].stream_paused and is_equal_approx(m.players["cafe"].volume_db, m.TRACKS["cafe"][1]))
	v._busy = true
	m._process(m.DUCK_SEC)
	check("lower while someone speaks", is_equal_approx(m.players["cafe"].volume_db, m.TRACKS["cafe"][1] + m.DUCK_DB))
	v._busy = false
	m._process(m.DUCK_SEC)
	check("comes back up", is_equal_approx(m.players["cafe"].volume_db, m.TRACKS["cafe"][1]))
	m.play("")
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
