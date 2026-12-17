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

	# Export covers every story line.
	var steps: Array = load("res://scenes/story.gd").STEPS
	var n := 0
	for st in steps:
		for key in ["intro", "pre", "after_qte", "post"]:
			n += st.get(key, []).size()
	check("story has lines to voice", n > 0)
	check("TTS setting is on", ProjectSettings.get_setting("audio/general/text_to_speech", false))

	quit(1 if failed else 0)
