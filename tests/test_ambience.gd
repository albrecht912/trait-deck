extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_ambience.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame  # autoload names resolve only after the first frame
	var rooms: Array = load("res://scenes/story.gd").STEPS.map(func(st): return st["room"].get_file().get_basename())
	check("every timeline room has ambience", rooms.all(func(r): return Ambience.ROOMS.has(r)))
	for path in ["res://sounds/sfx/footstep.wav", "res://sounds/sfx/pickup.wav"]:
		check("loads " + path, load(path) is AudioStream)

	var amb := Ambience.new()
	root.add_child(amb)
	check("layers loop", amb.players.values().all(func(p): return p.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD))
	check("storm overrides the room", amb.targets_for("res://scenes/cafe.tscn", "storm") == Ambience.STORM)
	amb.set_room("res://scenes/cafe.tscn", "")
	await create_timer(Ambience.FADE_SEC + 0.3).timeout
	check("cafe fades chatter in", is_equal_approx(amb.players["chatter"].volume_db, -6.0))
	check("cafe keeps rain silent", amb.players["rain"].volume_db == Ambience.SILENT_DB)

	quit(1 if failed else 0)
