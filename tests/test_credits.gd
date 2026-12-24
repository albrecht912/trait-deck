extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_credits.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var title = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title)
	title.open_menu()
	title.credits_button.pressed.emit()
	await process_frame
	var menu: Node = title.get_child(-1)
	var shown := " ".join(menu.find_children("*", "Label", true, false).map(func(l): return l.text))
	for who in ["KerizzChika", "albrecht912", "meowpurristic", "AqilKanon", "Pix"]:
		check(who + " is credited", shown.contains(who))
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	await process_frame
	await process_frame
	check("Esc closes the credits", not is_instance_valid(menu))
	check("focus returns to the Credits button", title.credits_button.has_focus())
	quit(1 if failed else 0)
