extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_card_tutorial.gd
# The card tutorial follows real mouse input through hold, drop, cancel and submit, on the first hand only.
# With an output folder after `--` (and no --headless) it also saves a picture of each step.

enum { HIDDEN, DRAG, DROP, SUBMIT }  # CardTutorial.Step

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

var held := 0  # button mask, as a real mouse reports it while dragging

func _move(to: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.button_mask = held
	m.position = to
	m.global_position = to
	root.push_input(m, true)
	await process_frame

func _button(at: Vector2, button: MouseButton, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = button
	b.pressed = down
	held = (1 << (button - 1)) if down else 0
	b.button_mask = held
	b.position = at
	b.global_position = at
	root.window_input.emit(b)  # push_input skips this, a real click doesn't
	root.push_input(b, true)
	await process_frame
	await process_frame

func _picture(label: String) -> void:
	var out := OS.get_cmdline_user_args()
	if out.size() > 0:
		await create_timer(0.9).timeout
		root.get_texture().get_image().save_png("%s/tut_%s.png" % [out[0], label])

func _initialize() -> void:
	await process_frame
	root.get_node("DatabaseManager").dev_session = true
	var main = load("res://scenes/main_scene.tscn").instantiate()
	root.add_child(main)
	var sm = main.get_node("SessionManager")
	var answers = main.get_node("AnswerUI")
	var hand = answers.get_node("Hand")
	# Play the opening like a player in a hurry: press E through the lines, then talk to the freshmen.
	Engine.time_scale = 5.0
	var until := Time.get_ticks_msec() + 40000
	while answers.get_node_or_null("CardTutorial") == null and Time.get_ticks_msec() < until:
		if main.get_node("Player").input_enabled and not sm._current_card_rows.is_empty() and not sm._assessing:
			sm._on_player_reached_waypoint()
		var press := InputEventAction.new()
		press.action = "interact"
		press.pressed = true
		root.push_input(press)
		await create_timer(0.3).timeout
	Engine.time_scale = 1.0
	var tut = answers.get_node_or_null("CardTutorial")
	check("the first hand brings the tutorial", tut != null)
	if tut == null:
		quit(1)
		return
	hand.populate_hand_with_choices(sm._current_card_rows)  # deal again, at normal speed
	await process_frame
	await process_frame
	check("nothing shows while the cards are dealt", tut.step == HIDDEN and not tut._hold.visible)
	await create_timer(2.0).timeout
	check("after key presses it explains the keys", tut._hold.text.contains("arrow keys") and tut._submit.text.contains("Backspace"))
	await _button(Vector2(20, 1060), MOUSE_BUTTON_LEFT, true)
	await _button(Vector2(20, 1060), MOUSE_BUTTON_LEFT, false)
	check("after a click it explains the mouse", tut._hold.text.contains("hold any card") and tut._submit.text.contains("Right click"))
	check("then it says to hold and drag", tut.step == DRAG and tut._hold.visible and tut._drag.visible)
	check("its box is where cards are placed", tut.CENTRE == answers.get_node("DropZone").global_position)
	check("the scene is dark, behind the cards", is_equal_approx(tut._dim.modulate.a, 1.0) and tut._dim.get_index() < hand.get_index())
	await _picture("1_drag")

	var card = hand.get_children()[1]
	var grab: Vector2 = card.global_position + Vector2(75, 60)
	var middle: Vector2 = tut.CENTRE
	await _move(grab)
	await _button(grab, MOUSE_BUTTON_LEFT, true)
	await _move(middle)
	card.global_position = middle + Vector2(-140, 0)  # the game follows the real cursor, which a test shouldn't move
	check("while dragging it says to let go", tut.step == DROP and tut._drop.visible and not tut._hold.visible)
	await _picture("2_drop")
	await _button(middle, MOUSE_BUTTON_LEFT, false)
	check("a placed card explains submit and cancel", tut.step == SUBMIT and tut._submit.visible)
	await _picture("3_submit")
	await _button(middle, MOUSE_BUTTON_RIGHT, true)
	check("cancelling goes back to the first tip", tut.step == DRAG)

	await _button(middle, MOUSE_BUTTON_RIGHT, false)
	await create_timer(1.0).timeout
	grab = card.global_position + Vector2(75, 60)
	await _move(grab)
	await _button(grab, MOUSE_BUTTON_LEFT, true)
	card.global_position = middle
	await _button(middle, MOUSE_BUTTON_LEFT, false)
	hand.card_answer_submitted.disconnect(sm._on_card_answer_submitted)  # don't run the rest of the scene
	await _button(middle, MOUSE_BUTTON_LEFT, true)
	check("submitting hides it", tut.step == HIDDEN)
	await create_timer(1.0).timeout
	check("and it is gone after the answer, dark screen too", not is_instance_valid(tut) and not answers.get_children().any(func(n): return n is ColorRect))
	sm._show_answers()
	await process_frame
	check("the next hand has no tutorial", answers.get_node_or_null("CardTutorial") == null)
	quit(1 if failed else 0)
