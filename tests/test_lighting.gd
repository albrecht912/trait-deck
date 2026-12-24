extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_lighting.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func scores(e := 3.0, a := 3.0, c := 3.0, n := 3.0, o := 3.0) -> Dictionary:
	return {"Extraversion": e, "Agreeableness": a, "Conscientiousness": c, "Negative Emotionality": n, "Open-Mindedness": o}

func run(rl, seconds: float) -> void:
	for i in int(seconds / 0.05):
		rl._process(0.05)

func _initialize() -> void:
	await process_frame
	var RL = load("res://scenes/reactive_lighting.gd")

	# Layer 1: formulas.
	var hi_e: Dictionary = RL.trait_targets(scores(5.0))
	var lo_e: Dictionary = RL.trait_targets(scores(1.0))
	check("extraversion warms the sun", hi_e["sun_colour"].r > lo_e["sun_colour"].r and hi_e["sun_colour"].b < lo_e["sun_colour"].b)
	check("extraversion brightens the sun", hi_e["sun_energy"] > lo_e["sun_energy"])
	check("negative emotionality dims and greys", RL.trait_targets(scores(3, 3, 3, 5))["sun_energy"] < RL.trait_targets(scores(3, 3, 3, 1))["sun_energy"]
		and RL.trait_targets(scores(3, 3, 3, 5))["saturation"] < RL.trait_targets(scores(3, 3, 3, 1))["saturation"])
	check("open-mindedness saturates", RL.trait_targets(scores(3, 3, 3, 3, 5))["saturation"] > RL.trait_targets(scores(3, 3, 3, 3, 1))["saturation"])
	check("agreeableness warms the ambient", RL.trait_targets(scores(3, 5))["ambient"].r > RL.trait_targets(scores(3, 1))["ambient"].r)
	check("conscientiousness sharpens contrast", RL.trait_targets(scores(3, 3, 5))["contrast"] > RL.trait_targets(scores(3, 3, 1))["contrast"])

	# Easing, moods and story moments on a bare sun + environment.
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	var env := Environment.new()
	env.adjustment_enabled = true
	var rl = RL.new()
	root.add_child(rl)
	rl.set_process(false)  # driven by hand below
	rl.setup(sun, env)
	rl.set_scores(scores(5.0), "")
	rl._process(0.05)
	check("eases rather than snaps", absf(sun.light_energy - hi_e["sun_energy"]) > 0.05)
	run(rl, 6.0)
	check("settles on the trait target", absf(sun.light_energy - hi_e["sun_energy"]) < 0.02)
	rl.set_scores(scores(5.0), "storm")
	rl._next_strike = 999.0
	run(rl, 6.0)
	check("story mood overrides the trait sun", absf(sun.light_energy - RL.MOOD_LIGHT["storm"]["sun"][1]) < 0.02)
	rl.set_scores(scores(), "")
	run(rl, 6.0)
	var calm: float = sun.light_energy
	rl.set_cutscene(true)
	run(rl, 6.0)
	check("cutscene dims the world", absf(sun.light_energy - calm * RL.CUTSCENE_DIM) < 0.02)
	rl.set_cutscene(false)
	rl.set_crisis(true)
	run(rl, 6.0)
	check("crisis is colder and darker", sun.light_energy < calm and sun.light_color.b > sun.light_color.r)
	rl.set_crisis(false)
	run(rl, 1.5)
	check("relief warms after the crisis", rl._relief_left > 0.0 and sun.light_energy > calm)
	rl.set_scores(scores(), "storm")
	rl._next_strike = 0.0
	rl._process(0.05)
	check("storm throws lightning", rl._flash > 1.0)

	# Layer 3 in a real room: musolla has its own sun and wall lamps.
	var room: Node3D = load("res://scenes/musolla.tscn").instantiate()
	root.add_child(room)
	var player := Node3D.new()
	root.add_child(player)
	player.global_position = room.get_node("SpawnPoint").global_position
	rl.set_scores(scores(), "")
	rl.grey = true
	run(rl, 6.0)
	check("a story fade drains the colour", env.adjustment_saturation < 0.02)
	rl.begin_room(room, player)
	check("the next room is back in colour", not rl.grey and env.adjustment_saturation > 0.5)
	var room_sun: DirectionalLight3D = room.get_node("DirectionalLight3D")
	check("room's own sun hands over", not room_sun.visible and sun.global_basis.is_equal_approx(room_sun.global_basis))
	check("wall lamps found", rl._lamps.size() >= 6)
	check("room floor split into cells", rl._walkable.size() > 10)
	run(rl, 0.5)
	var before: float = rl.explored()
	var lamp: OmniLight3D = rl._lamps[0]["light"]
	var far_glow := lamp.light_energy
	var lamp_pos := lamp.global_position
	for cell in rl._walkable.keys().slice(0, 8):
		player.global_position = Vector3((cell.x + 0.5) * RL.EXPLORE_CELL, player.global_position.y, (cell.y + 0.5) * RL.EXPLORE_CELL)
		rl._process(0.05)
	check("exploring brightens the room", rl.explored() > before)
	player.global_position = lamp_pos
	run(rl, 4.0)
	check("lamps glow as you walk up", lamp.light_energy > far_glow + 0.3)
	# Every step has a light of its own, and a new room starts in it instead of easing over.
	for st: Dictionary in load("res://scenes/story.gd").STEPS:
		check("light for %s exists" % st["beat"][0], RL.MOOD_LIGHT.has(st.get("mood", "")))
	rl.begin_room(room, player, "night_hall")
	rl.set_scores(scores(), "night_hall")
	check("a new room starts in its own light", is_equal_approx(rl._energy, RL.MOOD_LIGHT["night_hall"]["sun"][1]))
	check("an indoor room is lit from above, not by the sun", rl._ceiling != null and rl._ceiling.shadow_enabled and not sun.shadow_enabled)
	check("windows are dark at night", room.find_child("SlideGlass0", true, false).get_active_material(0).albedo_color.v < 0.3)
	room.free()
	rl._process(0.05)
	check("survives the room being swapped out", true)

	quit(1 if failed else 0)
