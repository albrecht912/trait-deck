extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_keyboard.gd
# Plays cards and moves through the screens with key presses only: WASD / arrows, Enter, Space, Backspace.
# With an output folder after `--` (and no --headless) it also saves pictures.

var failed := false
var answered: Array = []

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func press(code: Key, wait := 0.0) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		if down and code >= KEY_0 and code <= KEY_Z:
			k.unicode = code if code <= KEY_9 else code + 32
		Input.parse_input_event(k)
		await process_frame
		await process_frame
	if wait > 0.0:
		await create_timer(wait).timeout

func hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await create_timer(seconds).timeout
	Input.action_release(action)

func focused() -> String:
	var f := root.gui_get_focus_owner()
	return "" if f == null else String(f.name)

func picture(label: String) -> void:
	var out := OS.get_cmdline_user_args()
	if out.size() > 0:
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png("%s/key_%s.png" % [out[0], label])

func _initialize() -> void:
	await process_frame
	await _cards()
	await _quiz_and_reflection()
	await _onboarding()
	await _menus()
	quit(1 if failed else 0)

func _cards() -> void:
	root.get_node("DatabaseManager").dev_session = true
	var main = load("res://scenes/main_scene.tscn").instantiate()
	root.add_child(main)
	var sm = main.get_node("SessionManager")
	var answers = main.get_node("AnswerUI")
	var hand = answers.get_node("Hand")
	Engine.time_scale = 5.0
	var until := Time.get_ticks_msec() + 40000
	while answers.get_node_or_null("CardTutorial") == null and Time.get_ticks_msec() < until:
		if main.get_node("Player").input_enabled and not sm._current_card_rows.is_empty() and not sm._assessing:
			sm._on_player_reached_waypoint()
		await press(KEY_ENTER, 0.3)
	Engine.time_scale = 1.0
	hand.card_answer_submitted.disconnect(sm._on_card_answer_submitted)  # don't run the rest of the scene
	hand.card_answer_submitted.connect(func(c): answered.append(c.card_db_id))
	hand.populate_hand_with_choices(sm._current_card_rows)
	await press(KEY_RIGHT)
	check("keys wait until the cards are dealt", hand.selected == null)
	await create_timer(2.0).timeout
	var cards: Array = hand.get_children().filter(func(c): return "drag_state" in c and not c.is_queued_for_deletion())
	await press(KEY_ENTER, 0.4)
	check("no card starts selected, and Enter alone plays nothing", hand.selected == null and cards.all(func(c): return c.drag_state == 0))
	await picture("1_none")
	await press(KEY_D)
	check("D selects the first card", hand.selected == cards[0])
	await press(KEY_RIGHT, 0.6)
	check("the right arrow moves on", hand.selected == cards[1] and cards[1]._glow.visible and not cards[0]._glow.visible)
	check("it rises out of the fan, the other drops back", cards[1].position.y < cards[1].slot.y - 60 and cards[0].position.distance_to(cards[0].slot) < 1.0)
	await picture("2_selected")
	await press(KEY_A)
	await press(KEY_A)
	check("A goes back and wraps round", hand.selected == cards[-1])
	await press(KEY_W)
	await press(KEY_S, 0.4)
	check("W and S step too", hand.selected == cards[-1])
	await press(KEY_ENTER, 0.5)
	var middle: Vector2 = answers.get_node("DropZone").global_position
	check("Enter moves it to the middle", cards[-1].drag_state == 3 and (cards[-1].global_position + cards[-1].size * 0.5).distance_to(middle) < 1.0)
	await picture("3_placed")
	await press(KEY_LEFT)
	check("arrows do nothing while a card is placed", hand.selected == cards[-1])
	await press(KEY_BACKSPACE, 1.2)
	check("Backspace puts it back, still selected", cards[-1].drag_state == 0 and hand.selected == cards[-1]
		and cards[-1].position.distance_to(cards[-1].slot + cards[-1].LIFT) < 1.0)
	check("and doesn't pause the game", not paused)
	check("at its normal size", absf(cards[-1].scale.x - 1.2) < 0.02)
	await picture("4_back")
	# Quick fingers: Enter before the lift has finished, then cancel.
	await press(KEY_LEFT)
	await press(KEY_ENTER, 0.5)
	await press(KEY_BACKSPACE, 0.6)
	await press(KEY_RIGHT, 0.6)
	check("a quickly placed card still finds its slot", cards[-2].position.distance_to(cards[-2].slot) < 1.0)
	await press(KEY_SPACE, 0.5)
	await press(KEY_SPACE)
	await press(KEY_SPACE, 1.0)
	check("Space places and submits, once", answered == [sm._current_card_rows[-1]["card_id"]])
	await press(KEY_D)
	check("nothing can be chosen after that", hand._answered and not is_instance_valid(hand.selected))
	await press(KEY_BACKSPACE)
	check("Backspace alone doesn't pause", not paused)
	await press(KEY_ESCAPE)
	check("Esc pauses", paused)
	await press(KEY_BACKSPACE)
	check("Backspace leaves the pause menu", not paused)

	var results = main.get_node("ResultsUI")
	answers.visible = false
	results.visible = true
	await process_frame
	check("the results screen starts on Save", focused() == "SaveButton")
	await press(KEY_D)
	check("and the keys move along its buttons", focused() != "SaveButton" and focused() != "")
	await picture("5_results")
	main.queue_free()
	await process_frame

func _quiz_and_reflection() -> void:
	var picked := []
	var quiz := CanvasLayer.new()
	quiz.set_script(load("res://scenes/ui/quiz_ui.gd"))
	root.add_child(quiz)
	quiz.setup("Question?", [{"dialogue_text": "A", "card_id": 1}, {"dialogue_text": "B", "card_id": 2}])
	quiz.picked.connect(func(id): picked.append(id))
	await process_frame
	await press(KEY_ENTER)
	check("the quiz suggests no answer", picked.is_empty() and focused() == "")
	await press(KEY_S)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	check("the quiz is answered by keys", picked == [2])
	await press(KEY_S)
	quiz.queue_free()

	var eval = load("res://scenes/ui/chapter_eval.tscn").instantiate()
	root.add_child(eval)
	eval.show()
	await process_frame
	await press(KEY_RIGHT)
	check("the reflection starts in the middle", focused() == "Q0V3" and eval.answers.is_empty())
	await press(KEY_D)
	await press(KEY_ENTER)
	await press(KEY_S)
	await press(KEY_ENTER)
	await press(KEY_DOWN)
	await press(KEY_SPACE)
	check("all three questions are answered by keys", eval.answers == {0: 4, 1: 4, 2: 4})
	await press(KEY_LEFT)
	await picture("6_reflection")
	await press(KEY_DOWN)
	check("down reaches Continue", focused() == "Continue")
	eval.queue_free()
	await process_frame

func _onboarding() -> void:
	var ob = load("res://scenes/ui/onboarding.tscn").instantiate()
	root.add_child(ob)
	await create_timer(0.2).timeout
	var scroll: ScrollContainer = ob._body.get_parent()
	await hold("ui_down", 0.2)
	check("holding down scrolls the study information", scroll.scroll_vertical > 0)
	await press(KEY_S)
	check("and doesn't leave the button", focused() == "Next")
	await hold("ui_up", 0.4)
	check("up scrolls back", scroll.scroll_vertical == 0)
	await press(KEY_ENTER)
	check("Enter goes to consent", ob.page == 1 and focused() == "ConsentCheck")
	for i in 3:
		await press(KEY_SPACE)
		await press(KEY_DOWN)
	check("the boxes are ticked by keys", ob._consented())
	await picture("7_consent")
	check("down from the last box is I Agree", focused() == "Next")
	await press(KEY_ENTER)
	check("then the age field", ob.page == 2 and focused() == "Age")
	await press(KEY_2)
	await press(KEY_A)
	await press(KEY_BACKSPACE)
	await press(KEY_1)
	check("Backspace deletes a typing slip", ob._age.text == "21" and ob.page == 2)
	await press(KEY_BACKSPACE)
	await press(KEY_BACKSPACE)
	await press(KEY_BACKSPACE)
	check("and never leaves the page from a text field", ob.page == 2)
	await press(KEY_DOWN)
	check("down moves to the next field", focused() == "Gender")
	await press(KEY_W)
	await press(KEY_3)
	check("coming back, typing works straight away", ob._age.text == "3")
	await press(KEY_DOWN)
	await press(KEY_BACKSPACE)
	check("elsewhere Backspace goes back a page", ob.page == 1)
	ob.queue_free()
	await process_frame

func _menus() -> void:
	var title = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	await press(KEY_SPACE, 0.6)
	await press(KEY_S)
	check("S moves down the title menu", focused() == "SettingsButton")
	await press(KEY_ENTER)
	await process_frame
	var menu = title.get_children().filter(func(n): return n is CanvasLayer)[0]
	for i in 3:
		await press(KEY_W)
	await picture("8_settings")
	check("W climbs the settings", root.gui_get_focus_owner() != menu._back)
	menu._resolution.get_parent().get_parent().find_children("*", "HSlider", true, false)[0].grab_focus()
	var before: float = root.gui_get_focus_owner().value
	await press(KEY_A)
	await picture("9_slider")
	check("A turns a slider down", root.gui_get_focus_owner().value < before)
	await press(KEY_D)
	var mode: OptionButton = menu.find_children("*", "OptionButton", true, false)[0]
	mode.grab_focus()
	await press(KEY_ENTER)
	check("Enter opens a list", mode.get_popup().visible)
	await press(KEY_BACKSPACE)
	check("Backspace closes the list, not the settings", not mode.get_popup().visible and is_instance_valid(menu))
	await press(KEY_BACKSPACE)
	await process_frame
	check("Backspace again leaves the settings", not is_instance_valid(menu) and focused() == "SettingsButton")
	title.queue_free()
	await process_frame
