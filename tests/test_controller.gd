extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_controller.gd
# Plays with simulated controller buttons and stick only. No real controller is needed (or tested).
# With an output folder after `--` (and no --headless) it also saves pictures.

const CROSS := JOY_BUTTON_A
const CIRCLE := JOY_BUTTON_B
const OPTIONS := JOY_BUTTON_START

var failed := false
var answered: Array = []
var device: Node
var names: Array  # the confirm, back and inventory buttons

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func press(button: JoyButton, wait := 0.0) -> void:
	for down in [true, false]:
		var b := InputEventJoypadButton.new()
		b.button_index = button
		b.pressed = down
		Input.parse_input_event(b)
		await process_frame
		await process_frame
	if wait > 0.0:
		await create_timer(wait).timeout

func stick(axis: JoyAxis, value: float) -> void:
	var m := InputEventJoypadMotion.new()
	m.axis = axis
	m.axis_value = value
	Input.parse_input_event(m)
	await process_frame
	await process_frame

func focused() -> String:
	var f := root.gui_get_focus_owner()
	return "" if f == null else String(f.name)

func picture(label: String) -> void:
	var out := OS.get_cmdline_user_args()
	if out.size() > 0:
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png("%s/pad_%s.png" % [out[0], label])

func _initialize() -> void:
	await process_frame
	device = root.get_node("InputDevice")
	check("hints start with the keyboard", device.accept_name() == "Enter")
	await _title_and_onboarding()
	await _game()
	quit(1 if failed else 0)

func _title_and_onboarding() -> void:
	var title = load("res://scenes/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	await press(CROSS, 0.6)
	check("any button opens the title menu", title.menu_open and focused() == "StartButton")
	# A real PlayStation controller may be plugged in while this runs; then its names are the right ones.
	names = ["Cross", "Circle", "Triangle"] if device.is_playstation() else ["A", "B", "Y"]
	check("hints switch to the controller", device.current == device.PAD and [device.accept_name(), device.back_name(), device.inventory_name()] == names)
	await stick(JOY_AXIS_LEFT_Y, 0.7)
	await stick(JOY_AXIS_LEFT_Y, 0.9)
	await stick(JOY_AXIS_LEFT_Y, 1.0)
	check("one push of the stick moves one button", focused() == "SettingsButton")
	await stick(JOY_AXIS_LEFT_Y, 0.0)
	await press(CROSS)
	var overlays := func() -> int: return title.get_children().filter(func(n): return n is CanvasLayer).size()
	check("Cross opens the settings", overlays.call() == 1)
	await press(CIRCLE)
	check("Circle closes them", overlays.call() == 0)
	title.queue_free()
	await process_frame

	var ob = load("res://scenes/ui/onboarding.tscn").instantiate()
	root.add_child(ob)
	await create_timer(0.2).timeout
	var scroll: ScrollContainer = ob._body.get_parent()
	await stick(JOY_AXIS_LEFT_Y, 1.0)
	await create_timer(0.2).timeout
	check("the stick scrolls the study information", scroll.scroll_vertical > 0 and focused() == "Next")
	await stick(JOY_AXIS_LEFT_Y, 0.0)
	await press(CROSS)
	for i in 3:
		await press(CROSS)
		await press(JOY_BUTTON_DPAD_DOWN)
	check("consent is ticked, on to I Agree", ob._consented() and focused() == "Next")
	await press(CROSS)
	await press(JOY_BUTTON_DPAD_RIGHT)
	check("the D-pad starts the age at 18", ob._age.text == "18" and focused() == "Age")
	for i in 3:
		await press(JOY_BUTTON_DPAD_RIGHT)
	await press(JOY_BUTTON_DPAD_LEFT)
	check("and counts up and down", ob._age.text == "20")
	for option in ["Gender", "Kulliyyah", "Year", "Nationality"]:
		await press(JOY_BUTTON_DPAD_DOWN)
		check("%s is next" % option, focused() == option)
		await press(CROSS)
		await press(JOY_BUTTON_DPAD_DOWN)
		await press(JOY_BUTTON_DPAD_DOWN)
		await press(CROSS)
	check("every list is filled in", ob.demographics_error() == "")
	await picture("1_about_you")
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(CROSS)
	check("the contact page follows", ob.page == 3)
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(CROSS)
	check("and can be skipped", ob.page == 4)
	await picture("2_how_to_play")
	await press(CIRCLE)
	check("Circle goes back a page", ob.page == 3)
	ob.queue_free()
	await process_frame

func _game() -> void:
	root.get_node("DatabaseManager").dev_session = true
	var main = load("res://scenes/main_scene.tscn").instantiate()
	root.add_child(main)
	var sm = main.get_node("SessionManager")
	var player = main.get_node("Player")
	var answers = main.get_node("AnswerUI")
	var hand = answers.get_node("Hand")
	Engine.time_scale = 5.0
	var until := Time.get_ticks_msec() + 40000
	while not (player.input_enabled and not sm._current_card_rows.is_empty()) and Time.get_ticks_msec() < until:
		await press(CROSS, 0.3)
	Engine.time_scale = 1.0
	var from: Vector3 = player.global_position
	await stick(JOY_AXIS_LEFT_X, 1.0)
	await create_timer(0.5).timeout
	var full: float = player.velocity.length()
	check("the stick walks", player.global_position.distance_to(from) > 0.3)
	await stick(JOY_AXIS_LEFT_X, 0.0)
	var hud = main.get_node("GameHUD")
	var inv := root.get_node("InventoryManager")
	inv.clear()
	await press(JOY_BUTTON_Y)
	check("Triangle with no items says so", not hud._expanded and player._toast_text == "No items yet")
	for id in ["umbrella", "cat_treats", "campus_map"]:
		inv.add(id)
	await stick(JOY_AXIS_LEFT_X, 1.0)  # walking
	await press(JOY_BUTTON_Y)
	check("Triangle opens the inventory", hud._by_key and hud._key_label.text == names[2])
	await stick(JOY_AXIS_LEFT_X, 0.95)
	check("a stick held from walking doesn't change item", hud._hovered == 2)
	await create_timer(0.6).timeout
	from = player.global_position
	await create_timer(0.3).timeout
	check("the player stands still meanwhile", player.global_position.distance_to(from) < 0.02)
	await stick(JOY_AXIS_LEFT_X, 0.0)
	await stick(JOY_AXIS_LEFT_Y, -1.0)
	await stick(JOY_AXIS_LEFT_Y, 0.0)
	check("up on the stick shows the next item", hud._hovered == 1)
	await picture("4_inventory")
	await press(CIRCLE)
	check("Circle closes it and the player can walk", not hud._by_key and not player.browsing and not paused)
	Input.joy_connection_changed.emit(0, false)
	await process_frame
	check("losing the controller pauses the game", paused)
	await press(OPTIONS)
	check("Options resumes", not paused)
	await press(OPTIONS)
	check("Options pauses", paused)
	await press(CIRCLE)
	check("Circle resumes", not paused)

	await stick(JOY_AXIS_LEFT_X, 1.0)  # still pushing the stick when the cards arrive
	sm._on_player_reached_waypoint()
	until = Time.get_ticks_msec() + 15000
	while answers.get_node_or_null("CardTutorial") == null and Time.get_ticks_msec() < until:
		await press(CROSS, 0.3)
	await create_timer(2.5).timeout
	hand.card_answer_submitted.disconnect(sm._on_card_answer_submitted)  # don't run the rest of the scene
	hand.card_answer_submitted.connect(func(c): answered.append(c.card_db_id))
	await stick(JOY_AXIS_LEFT_X, 0.95)
	check("a stick still held from walking picks no card", hand.selected == null)
	var tut = answers.get_node("CardTutorial")
	check("the tutorial names the controller's buttons", tut._hold.text.contains("D-pad") and tut._drag.text.contains("Press " + names[0]) and tut._submit.text.contains(names[1] + " to cancel"))
	await stick(JOY_AXIS_LEFT_X, 0.0)
	var cards: Array = hand.get_children().filter(func(c): return "drag_state" in c and not c.is_queued_for_deletion())
	for v in [0.6, 0.8, 1.0, 0.9]:
		await stick(JOY_AXIS_LEFT_X, v)
	check("one push selects one card", hand.selected == cards[0])
	await stick(JOY_AXIS_LEFT_X, 0.0)
	await stick(JOY_AXIS_LEFT_X, 1.0)
	await stick(JOY_AXIS_LEFT_X, 0.0)
	check("the next push moves on", hand.selected == cards[1])
	await press(JOY_BUTTON_DPAD_RIGHT)
	check("so does the D-pad", hand.selected == cards[2])
	await picture("3_card")
	await press(JOY_BUTTON_Y)
	await press(JOY_BUTTON_DPAD_UP)
	await picture("5_inventory_cards")
	check("the inventory opens over the cards without moving them", hud._hovered == 1 and hand.selected == cards[2])
	await press(CROSS)
	check("Cross only closes it", not hud._by_key and cards[2].drag_state == 0)
	await press(CROSS, 0.5)
	check("Cross places it", cards[2].drag_state == 3)
	await press(CIRCLE, 0.5)
	check("Circle puts it back", cards[2].drag_state == 0 and hand.selected == cards[2])
	await press(CROSS, 0.5)
	await press(CROSS, 1.0)
	check("Cross twice submits it, once", answered.size() == 1)
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	check("touching the keyboard switches the hints back", device.accept_name() == "Enter")
	Input.joy_connection_changed.emit(0, false)
	await process_frame
	check("losing an unused controller changes nothing", not paused)
	main.queue_free()
	await process_frame
