extends SceneTree
# Run WITHOUT --headless (it takes a screenshot): godot --path <project> -s res://tests/test_results.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var dir := "user://test_results"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))

	var ui = load("res://scenes/results_ui.tscn").instantiate()
	root.add_child(ui)
	var tp = load("res://trait_profile.gd")
	var scores := {"Extraversion": 3.1, "Agreeableness": 4.2, "Conscientiousness": 3.4, "Negative Emotionality": 2.2, "Open-Mindedness": 3.8}
	ui.display_scores(3.1, 2.2, 4.2, 3.4, 3.8)
	ui.display_profile(tp.archetype(scores), tp.summary(scores, [1101, 1111, 1121, 1135, 1141, 1175]))  # the most moments one run can show
	for i in 10:
		await process_frame

	ui.save_dir = dir
	ui.save_button.pressed.emit()
	for i in 5:
		await process_frame
	var files := DirAccess.get_files_at(dir)
	check("one picture saved", files.size() == 1)
	check("picture opens at window size", files.size() == 1 and Image.load_from_file(dir.path_join(files[0])).get_size() == Vector2i(root.get_texture().get_size()))
	check("button confirms", ui.save_button.text == "Results Saved" and not ui.save_button.disabled)
	check("buttons are back", ui.save_button.get_parent().modulate.a == 1.0)
	var screen := Rect2(Vector2.ZERO, ui.size)
	check("everything fits on screen", screen.encloses(ui.get_node("CenterContainer/Panel").get_global_rect()))
	root.get_texture().get_image().save_png(dir.path_join("screen_after.png"))

	ui.save_dir = "user://no_such_folder"
	ui.save_button.pressed.emit()
	for i in 5:
		await process_frame
	check("failed save says so", ui.save_button.text == "Couldn't Save")
	ui.display_profile("x", "y")
	check("next run resets the button", ui.save_button.text == "Save My Results")

	var dm = root.get_node("DatabaseManager")
	check("the editor keeps its data in user://", dm.data_dir == "user://")
	for who in ["TD-AAAAAA", "TD-BBBBBB"]:
		dm.save_result(who, scores, tp.archetype(scores), dir)
	var rows := FileAccess.get_file_as_string(dir.path_join(dm.RESULTS_FILE)).strip_edges().split("\n")
	check("results list has one heading and one row each", rows.size() == 3 and rows[0].begins_with("Participant,Session,Finished,Extraversion") and rows[1].begins_with("TD-AAAAAA,") and rows[2].begins_with("TD-BBBBBB,"))
	check("results list has the scores and title", rows[2].contains("3.10,4.20,3.40,2.20,3.80,The Gentle Soul"))
	ui.queue_free()
	await process_frame
	quit(1 if failed else 0)
