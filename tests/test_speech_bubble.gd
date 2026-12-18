extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_speech_bubble.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame  # autoload names resolve only after the first frame
	var bubble_script := load("res://scenes/ui/speech_bubble.gd")

	# Every reply must point at a real card, and its speaker must be a node in that card's room
	# or one of the step's "cast".
	var seed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/seed.json"))
	var card_item := {}
	for c in seed["CARD_OPTION"]:
		card_item[int(c["card_id"])] = int(c["item_id"])
	var story := load("res://scenes/story.gd")
	for card_id in story.RESPONSES:
		check("reply %d is a real card" % card_id, card_item.has(card_id))
		var step: Array = story.STEPS.filter(func(st): return st.get("item", 0) == card_item.get(card_id, -1))
		if step.is_empty():
			continue
		var room: Node = load(step[0]["room"]).instantiate()
		for line: Array in story.RESPONSES[card_id]:
			check("reply %d speaker '%s' is in %s" % [card_id, line[0], step[0]["room"].get_file()],
				room.find_child(line[0], true, false) != null or step[0].get("cast", {}).has(line[0]))
		room.free()

	# A bubble sits above the NPC's head on screen and closes by itself.
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 1.5, 6)
	var npc := MeshInstance3D.new()
	npc.mesh = CapsuleMesh.new()  # 2 m tall, centred on its origin
	npc.position = Vector3(0, 1, 0)
	root.add_child(npc)
	check("head is above the model", bubble_script.head_of(npc).y > 2.0)

	var bubble = bubble_script.new()
	bubble.target = npc
	bubble.text = "Ha! The roundabout got us too."
	root.add_child(bubble)
	await process_frame
	await process_frame
	var tip: Vector2 = cam.unproject_position(bubble_script.head_of(npc))
	var npc_screen: Vector2 = cam.unproject_position(npc.global_position)
	check("bubble is visible", bubble._box.visible)
	check("bubble sits above the NPC on screen", bubble._box.get_global_rect().end.y <= tip.y + 1.0 and tip.y < npc_screen.y)
	var done := [false]
	bubble.finished.connect(func(): done[0] = true)
	await create_timer(bubble._left + 0.5).timeout
	check("bubble closes after its reading time", done[0])

	cam.position = Vector3(0, 1.5, -6)  # NPC now behind the camera
	var b2 = bubble_script.new()
	b2.target = npc
	b2.text = "hidden"
	root.add_child(b2)
	await process_frame
	check("bubble hides when the speaker is behind the camera", not b2._box.visible)
	b2.close()

	quit(1 if failed else 0)
