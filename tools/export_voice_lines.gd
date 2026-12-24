extends SceneTree
# Writes every voiced line to res://sounds/voice/lines.csv (id, speaker, where, recorded, text).
# Record each line and save it as sounds/voice/<id>.ogg (or .wav / .mp3).
# Run (editor closed): godot --headless --path <project> -s res://tools/export_voice_lines.gd

func _initialize() -> void:
	await process_frame
	var voice = load("res://voice.gd")
	var rows := {}  # id -> row, so a line used twice is listed once
	var add := func(speaker: String, text: String, where: String) -> void:
		if text.strip_edges() == "":
			return
		var id: String = voice.line_id(speaker, text)
		if not rows.has(id):
			rows[id] = [id, voice.speaker_key(speaker), where, "yes" if voice.recording_path(speaker, text) != "" else "no", text]

	var steps: Array = load("res://scenes/story.gd").STEPS
	for i in steps.size():
		var st: Dictionary = steps[i]
		var room: String = st["room"].get_file().get_basename()
		for key in ["intro", "pre", "post"]:
			for l in st.get(key, []):
				add.call(l[0], l[1], "step %d %s %s" % [i + 1, room, key])
		for scene: Array in st.get("during", []):
			for l in scene:
				add.call(l[0], l[1], "step %d %s during" % [i + 1, room])
		for offer: Dictionary in st.get("offers", []):
			for l in offer.get("yes_lines", []) + offer.get("no_lines", []):
				add.call(l[0], l[1], "step %d %s item offer" % [i + 1, room])
		for l in st.get("gate", {}).get("lines", []):
			add.call(l[0], l[1], "step %d %s gate" % [i + 1, room])
		var beat: Array = st.get("beat", [])
		if beat.size() > 4:
			add.call("YOU", beat[4], "step %d %s arrival monologue" % [i + 1, room])
		if st.get("item", 0) != 0:
			var seed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/seed.json"))
			for it in seed["ITEM"]:
				if int(it["item_id"]) == st["item"]:
					add.call("", it["context_text"], "step %d %s choice %d" % [i + 1, room, st["item"]])
	# Background lines: speech bubbles (speaker = node name) and press-E lines (speaker = interact_id).
	var replies: Dictionary = load("res://scenes/story.gd").RESPONSES
	for card_id in replies:
		for l: Array in replies[card_id]:
			add.call(l[0], l[1], "reply card %d" % card_id)
	var rooms := {}
	for st: Dictionary in steps:
		rooms[st["room"]] = true
	for path: String in rooms:
		var room: Node = load(path).instantiate()
		for n in room.find_children("*", "Area3D", true, false):
			if "interact_id" in n:
				for text: String in Array(n.line.split("|")) + [n.yes_line, n.no_line]:
					add.call(n.interact_id, text, "press E %s" % path.get_file().get_basename())
		room.free()
	var haris: Dictionary = load("res://trait_profile.gd").HARIS_LINES
	for item_id in haris:
		for trait_key in haris[item_id]:
			add.call("", haris[item_id][trait_key], "choice %d Haris line (%s)" % [item_id, trait_key])

	var f := FileAccess.open("res://sounds/voice/lines.csv", FileAccess.WRITE)
	f.store_csv_line(["id", "speaker", "where", "recorded", "text"])
	for row in rows.values():
		f.store_csv_line(row)
	f.close()
	var done: int = rows.values().filter(func(r): return r[3] == "yes").size()
	print("Wrote %d lines (%d recorded) to res://sounds/voice/lines.csv" % [rows.size(), done])
	quit()
