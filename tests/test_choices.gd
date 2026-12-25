extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_choices.gd
# The story's extra choices: two-way POI prompts, item offers, "find it first" gates,
# card-specific cutscene lines and the per-step cast.

var failed := false

class FakePlayer extends Node3D:
	var input_enabled := true
	var velocity := Vector3.ZERO

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _by_script(path: String) -> Node:
	for c in root.get_children():
		if c.get_script() != null and c.get_script().resource_path == path:
			return c
	return null

## Clicks Yes/No on the open popup and advances any cutscene until `done[0]` or the timeout.
func _drive(done: Array, yes: bool, seconds := 8.0) -> void:
	var t := 0.0
	while not done[0] and t < seconds:
		await create_timer(0.1).timeout
		t += 0.1
		var popup := _by_script("res://scenes/ui/item_popup.gd")
		if popup and popup.visible:
			popup.choose(yes)
		var cs := _by_script("res://scenes/ui/cutscene_ui.gd")
		if cs and cs._index >= 0:
			cs.advance()

func _initialize() -> void:
	await process_frame
	var dm := root.get_node("DatabaseManager")
	var inv := root.get_node("InventoryManager")
	var tt := root.get_node("TelemetryTracker")
	dm.db.query("INSERT INTO SESSION (student_name) VALUES ('test_choices');")
	dm.active_session_id = dm.db.get_last_insert_rowid()

	# --- A POI prompt that needs an item ---
	var room := Node3D.new()
	root.add_child(room)
	var board: Area3D = load("res://scenes/optional_interactable.tscn").instantiate()
	board.interact_id = "test_board"
	board.line = "No marker."
	board.choice_yes = "Write"
	board.choice_no = "Leave"
	board.yes_line = "Written."
	board.yes_effects = {"C": 4}
	board.requires_item = "highlighter_pen"
	room.add_child(board)
	var fake := FakePlayer.new()
	room.add_child(fake)
	await process_frame
	board.interact(fake)
	await process_frame
	check("without the item: no prompt, just the line", _by_script("res://scenes/ui/item_popup.gd") == null and _by_script("res://scenes/ui/speech_bubble.gd").text == "No marker.")
	_by_script("res://scenes/ui/speech_bubble.gd").free()
	inv.add("highlighter_pen")
	board.interact(fake)
	await process_frame
	var popup := _by_script("res://scenes/ui/item_popup.gd")
	check("with the item: prompt opens with the choice labels", popup != null and popup._pick.text == "Write" and popup._leave.text == "Leave")
	check("player frozen while choosing", not fake.input_enabled)
	popup.choose(false)
	await process_frame
	check("leave it: item kept, nothing logged or locked", inv.has("highlighter_pen") and not tt.poi_choices.has("test_board")
		and dm.get_domain_score("Conscientiousness") == 3.0)
	_by_script("res://scenes/ui/speech_bubble.gd").free()
	board.interact(fake)
	await process_frame
	popup = _by_script("res://scenes/ui/item_popup.gd")
	check("coming back opens the prompt again", popup != null)
	popup.choose(true)
	await process_frame
	check("yes: line shown, item used up, effect logged", _by_script("res://scenes/ui/speech_bubble.gd").text == "Written." and not inv.has("highlighter_pen")
		and dm.get_domain_score("Conscientiousness") == 4.0)
	board.interact(fake)
	await process_frame
	check("answered once per run", _by_script("res://scenes/ui/item_popup.gd") == null and tt.poi_choices["test_board"] == "Written.")
	room.queue_free()
	tt.reset()
	inv.clear()
	inv.found.clear()

	# --- SessionManager pieces, on the real main scene ---
	dm.dev_session = true
	var main = load("res://scenes/main_scene.tscn").instantiate()
	root.add_child(main)
	var sm = main.get_node("SessionManager")
	var player = main.get_node("Player")
	await create_timer(0.5).timeout
	var story := load("res://scenes/story.gd")
	var by_item := func(id: int) -> Dictionary:
		return story.STEPS.filter(func(st): return st.get("item", 0) == id)[0]

	var talk := {"post": [["", "both", "card:1051,1052"], ["", "solo", "card:1054"], ["", "everyone"]]}
	sm._played_card_id = 1054
	check("card lines: only that card's lines and the shared ones play", sm._lines(talk, "post").map(func(l): return l[1]) == ["solo", "everyone"])
	sm._played_card_id = 1052
	check("card lines: a line can belong to several cards", sm._lines(talk, "post").map(func(l): return l[1]) == ["both", "everyone"])

	# Offer after card C of the brochure choice: yes uses the wipes and logs A and C.
	inv.add("wet_wipes")
	sm._played_card_id = 1083
	var done := [false]
	var run_offer := func():
		await sm._run_offers(by_item.call(108), "card")
		done[0] = true
	run_offer.call()
	await _drive(done, true)
	check("offer: yes uses the wet wipes", done[0] and not inv.has("wet_wipes"))
	inv.items.append("wet_wipes")  # add() gives each item only once
	done[0] = false
	run_offer.call()
	await _drive(done, false)
	dm.db.query("SELECT value FROM TELEMETRY_LOG WHERE event_type = 'item_offer' ORDER BY log_id DESC LIMIT 1;")
	check("offer: no keeps the wipes and logs its own effect", done[0] and inv.has("wet_wipes") and dm.db.query_result[0]["value"] == 3.0)
	sm._played_card_id = 1081
	inv.add("umbrella")
	done[0] = false
	run_offer.call()
	await create_timer(0.3).timeout
	check("offer: skipped for other cards", done[0] and _by_script("res://scenes/ui/item_popup.gd") == null)

	# Gate: feeding the kitten without a dish lets the player go and find one.
	sm._played_card_id = 1121
	var kitten_step: Dictionary = by_item.call(112).duplicate(true)
	kitten_step["gate"].erase("back")  # needs the walkway and Haris; this room is another one
	done[0] = false
	var run_gate := func(step: Dictionary, at: String):
		await sm._run_gate(step, at)
		done[0] = true
	run_gate.call(kitten_step, "card")
	await _drive([false], true, 0.8)  # clears the gate's narration
	check("gate: player can move while looking for the dish", not done[0] and player.input_enabled)
	inv.add("plastic_dish")
	await create_timer(0.5).timeout
	check("gate: picking up the dish ends it and freezes the player", done[0] and not player.input_enabled)
	done[0] = false
	run_gate.call(kitten_step, "card")
	await create_timer(0.3).timeout
	check("gate: skipped when the dish is already held", done[0])

	# Gate on the rain QTE: without the hotline note, press E on the noticeboard.
	done[0] = false
	run_gate.call(by_item.call(115), "qte")
	await _drive([false], true, 0.8)
	check("hotline gate waits for the noticeboard", not done[0])
	tt.poi_interacted.emit("old_noticeboard")
	await _drive(done, true, 6.0)
	check("hotline gate ends after reading the board", done[0])
	inv.add("osem_hotline_note")
	done[0] = false
	run_gate.call(by_item.call(115), "qte")
	await create_timer(0.3).timeout
	check("hotline gate skipped with the note", done[0])

	# Cast: missing characters are added next to the waypoint, existing ones are left alone.
	var r: Node3D = load("res://scenes/mahallah_room.tscn").instantiate()
	root.add_child(r)
	var before: Vector3 = r.get_node("Haris").position
	sm._spawn_cast(r, {"Haris": ["haris", Vector3(1, 0, 0)], "Doctor": ["facilitator_m", Vector3(1, 0, 0)]})
	var wp: Vector3 = r.get_node("ActiveWaypoint").position
	check("cast: adds the doctor beside the waypoint", r.has_node("Doctor") and is_equal_approx(r.get_node("Doctor").position.x, wp.x + 1.0))
	check("cast: keeps the room's own Haris", r.get_node("Haris").position == before and r.find_children("Haris*", "", false, false).size() == 1)
	# Room 304: the whiteboard hangs on the back of the locker, met on the way to the bed.
	var hung: Node3D = r.get_node("CompartmentWhiteboard")
	var walkway := Vector3(1.6, 0.2, 1.0)
	check("whiteboard: in reach of the walkway, ahead of the messy books", hung.position.distance_to(walkway) < 1.6
		and hung.position.distance_to(walkway) < r.get_node("TidyDeskBooks").position.distance_to(walkway))
	check("whiteboard: well away from the bed that ends the scene", hung.position.distance_to(wp) > 2.0)
	r.free()

	# Quiz: the post-crisis reflection is black-screen multiple choice, not cards.
	var steps: Array = load("res://scenes/story.gd").STEPS
	check("quiz: the reflection step (115) uses it", steps.filter(func(st): return st.get("quiz")).map(func(st): return st["item"]) == [115])
	var quiz := CanvasLayer.new()
	quiz.set_script(load("res://scenes/ui/quiz_ui.gd"))
	root.add_child(quiz)
	quiz.setup("What hit you hardest?", [{"card_id": 1151, "dialogue_text": "A"}, {"card_id": 1152, "dialogue_text": "B"},
		{"card_id": 1153, "dialogue_text": "C"}, {"card_id": 1154, "dialogue_text": "D"}])
	var got := [0]
	quiz.picked.connect(func(id): got[0] = id)
	var tiles := quiz.find_children("Answer*", "Button", true, false)
	check("quiz: four answer tiles", tiles.size() == 4 and tiles[2].text.ends_with("C"))
	tiles[1].pressed.emit()
	check("quiz: picking a tile sends its card", got[0] == 1152)
	await create_timer(1.8).timeout  # stays black while the next fade comes in
	check("quiz: it closes by itself", not is_instance_valid(quiz))

	# What the player carried stays in its own scene.
	player._anim.set_meta("gait", "_plate")
	CharacterAnimator.set_walking(player._anim, false)
	var plate: Node3D = player._anim.get_meta("plate")
	check("hands: the plate shows while carried", plate.visible)
	sm.current_step = 5
	sm._load_scenario(5)
	await create_timer(5.0).timeout
	check("hands: empty in the next scene", sm.current_room_slot.get_child(0).name == "musolla" and not plate.visible)

	inv.clear()
	tt.reset()
	quit(1 if failed else 0)
