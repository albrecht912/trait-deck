extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_chapter_eval.gd

const TEST_DB := "user://test_chapter_eval.db"

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _find(script_path: String) -> Node:
	for c in root.get_children():
		if c.get_script() != null and c.get_script().resource_path == script_path:
			return c
	return null

func _initialize() -> void:
	await process_frame
	var dm = root.get_node("DatabaseManager")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))
	dm.initialize_database(TEST_DB)
	dm.db.query("INSERT INTO SESSION (student_name) VALUES ('test_chapter_eval');")
	dm.active_session_id = dm.db.get_last_insert_rowid()

	# --- Post-chapter evaluation ---
	# Loaded at runtime: naming ChapterEval at compile time compiles it before the autoloads exist.
	var eval_script = load("res://scenes/ui/chapter_eval.gd")
	var result := {"done": false, "answers": {}}
	var run := func():
		result.answers = await eval_script.open(self, "Act I\nArrival in Solitude", 2.0)
		result.done = true
	run.call()
	await process_frame
	var ev := _find("res://scenes/ui/chapter_eval.gd")
	check("evaluation screen opens", ev != null)
	var n: int = eval_script.QUESTIONS.size()
	check("one row per question", ev.get_node("%Rows").get_child_count() == n)
	check("title names the act", ev.get_node("%Title").text.contains("Act I: Arrival in Solitude"))
	var cont: Button = ev.get_node("%Continue")
	check("Continue disabled before answering", cont.disabled)
	for qi in n - 1:
		ev.find_child("Q%dV%d" % [qi, 5], true, false).pressed.emit()
	check("Continue still disabled with one unanswered", cont.disabled)
	ev.find_child("Q%dV%d" % [n - 1, 4], true, false).pressed.emit()
	check("Continue enabled when all answered", not cont.disabled)
	cont.pressed.emit()
	await process_frame
	check("open() returns after Continue", result.done and result.answers.size() == n)

	dm.db.query("SELECT t.value AS value, t.weight AS weight, t.metadata_json AS meta FROM TELEMETRY_LOG t JOIN DOMAIN d ON t.domain_id = d.domain_id WHERE d.name = 'Negative Emotionality' AND t.event_type = 'chapter_eval';")
	var rows: Array = dm.db.query_result.duplicate()
	check("one Negative Emotionality event per answer", rows.size() == n)
	check("events carry the weight and act", rows.all(func(r): return float(r.weight) == 2.0 and str(r.meta).contains("Act I")))
	var expect := 5.0 * (n - 1) / n + 4.0 / n
	check("answers move the Negative Emotionality score", absf(dm.get_domain_score("Negative Emotionality") - expect) < 0.01)
	await process_frame
	check("evaluation screen closes", _find("res://scenes/ui/chapter_eval.gd") == null)

	# --- Title menu ---
	var title = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	check("title starts on press-any-key", not title.get_node("Menu").visible and title.get_node("PressBand").visible)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SPACE
	title._input(key)
	await process_frame
	await process_frame
	check("any key opens the menu", title.menu_open and title.get_node("Menu").visible)
	check("Begin is focused", title.start_button.has_focus())
	await create_timer(0.6).timeout
	var hl: Control = title.get_node("Menu/Highlight")
	var start_y: float = hl.position.y
	title.quit_button.grab_focus()
	await create_timer(0.4).timeout
	check("highlight follows focus", hl.position.y > start_y + 40.0)
	check("dev mode starts hidden", not title.dev_button.visible)
	for c in "rikxRiKo":
		check("still hidden before the code is complete", not title.dev_button.visible)
		var letter := InputEventKey.new()
		letter.pressed = true
		letter.unicode = c.unicode_at(0)
		title._input(letter)
	check("typing riko shows dev mode", title.dev_button.visible)
	title.dev_button.pressed.emit()
	await process_frame
	var picker: Node = title.get_child(-1)
	check("chapter picker lists every step", picker.find_children("*", "Button", true, false).size() == load("res://scenes/story.gd").STEPS.size() + 1)
	picker.picked.emit(-1)
	await process_frame
	await process_frame
	check("Back closes the picker and stays on the title", not is_instance_valid(picker) and not dm.dev_session)
	check("logo moved up",is_equal_approx(title.get_node("TitleLogo").position.y, title.LOGO_MENU_Y))
	title.queue_free()

	dm.db.close_db()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))
	print("ALL PASS" if not failed else "SOME FAILED")
	quit(1 if failed else 0)
