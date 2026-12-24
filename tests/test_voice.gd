extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_voice.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var v = root.get_node("Voice")
	var id: String = v.line_id("HARIS", "Bro, you made it!")
	check("id is speaker + 8 hex", id.begins_with("haris_") and id.length() == 14)
	check("same text -> same id", id == v.line_id("HARIS", " Bro, you made it! "))
	check("edited text -> new id", id != v.line_id("HARIS", "Bro, you made it."))
	check("narration and player keys", v.line_id("", "x").begins_with("narrator_") and v.line_id("YOU", "x").begins_with("you_"))
	check("no recording -> empty path", v.recording_path("HARIS", "never recorded line") == "")

	# Headless has no TTS and no recordings: lines are skipped, never left hanging.
	v.speak("HARIS", "Hello.")
	v.queue("", "Narration.")
	check("unvoiceable lines don't block", not v.is_speaking())
	v.stop()
	check("stop clears", not v.is_speaking())

	# Bubbles and press-E lines play quieter than main dialogue, which cuts them off.
	check("unrecorded background line is silent", v.murmur("HARIS", "never recorded line") == 0.0)
	var f := FileAccess.open("res://sounds/voice/lines.csv", FileAccess.READ)
	var rec: PackedStringArray = f.get_csv_line()
	while rec[3] != "yes":
		rec = f.get_csv_line()
	v.speak(rec[1], rec[4])
	check("background line has a length", v.murmur(rec[1], rec[4]) > 0.0)
	check("background line is quieter", v._background.playing and v._background.volume_db < v._player.volume_db - 5.0)
	v.stop()
	check("stop also ends the background line", not v._background.playing)

	# Export covers every story line.
	var steps: Array = load("res://scenes/story.gd").STEPS
	var n := 0
	for st in steps:
		for key in ["intro", "pre", "post"]:
			n += st.get(key, []).size()
	check("story has lines to voice", n > 0)
	check("TTS setting is on", ProjectSettings.get_setting("audio/general/text_to_speech", false))

	quit(1 if failed else 0)
