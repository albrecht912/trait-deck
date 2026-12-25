extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_hud.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func press(key: Key) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = key
		k.physical_keycode = key
		k.pressed = down
		Input.parse_input_event(k)
		await process_frame
		await process_frame

func _initialize() -> void:
	await process_frame  # autoload names resolve only after the first frame
	var im = root.get_node("InventoryManager")
	im.clear()
	var hud = load("res://scenes/ui/game_hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame

	hud.set_status("17:30", "Sun", "3 Oct", "Room 304", "Settle in")
	check("status card shows the time and objective", hud.get_node("%Time").text == "17:30" and hud.get_node("%Objective").text == "Settle in")
	hud.set_status("18:00", "", "", "", "")
	check("empty fields keep the old text", hud.get_node("%Time").text == "18:00" and hud.get_node("%Day").text == "Sun")

	var mono: Label = hud.get_node("%MonologueText")
	hud.say("Hello there, this is a test line.", 0.1)
	await create_timer(0.2).timeout
	check("monologue types gradually", hud.get_node("%Monologue").visible and mono.visible_characters > 0 and mono.visible_characters < mono.text.length())
	await create_timer(1.5).timeout
	check("monologue fades out after holding", not hud.get_node("%Monologue").visible)

	var deck: Control = hud.get_node("%Deck")
	check("deck hidden with no items", not deck.visible)
	for id in ["umbrella", "cat_treats", "campus_map"]:
		im.add(id)
	await process_frame
	check("deck shows one card per held item", deck.visible and hud._cards.size() == 3)
	check("count badge shown while stacked", hud.get_node("%Count").visible)

	hud._expanded = true
	hud._layout(false)
	var ys: Array = hud._cards.map(func(c): return c.position.y)
	check("fan rises upward from the top of the stack", ys[2] > ys[1] and ys[1] > ys[0])
	check("fan stays below the portrait", hud._cards[0].get_global_rect().position.y >= hud.FAN_TOP - 1.0)

	hud._hovered = 1
	hud._layout(false)
	hud._update_bubble()
	check("hover bubble names the item", hud.get_node("%Bubble").visible and hud.get_node("%BubbleName").text == im.ITEMS["cat_treats"])

	hud._hovered = -1
	hud._expanded = false
	check("the deck shows its button", hud._key_label.text == "I")
	await press(KEY_I)
	check("I opens the inventory on the top item", hud._expanded and hud._hovered == 2 and hud.get_node("%BubbleName").text == im.ITEMS["campus_map"])
	await press(KEY_W)
	await press(KEY_UP)
	await press(KEY_UP)
	check("W and up move along the fan and stop at the end", hud._hovered == 0 and hud.get_node("%BubbleName").text == im.ITEMS["umbrella"])
	await press(KEY_I)
	check("I closes it again", not hud._expanded and hud._hovered == -1 and not hud.get_node("%Bubble").visible)
	await press(KEY_I)
	await press(KEY_BACKSPACE)
	check("so does Backspace", not hud._expanded)
	var box := Button.new()
	root.add_child(box)
	box.grab_focus()
	await press(KEY_I)
	check("it stays shut behind a popup", not hud._expanded)
	box.free()
	await press(KEY_I)
	check("(open again)", hud._expanded)

	im.consume("cat_treats")
	await process_frame
	check("consuming an item removes its card", hud._cards.size() == 2 and not hud.get_node("%Bubble").visible)
	im.clear()
	await process_frame
	check("clear hides the deck", not deck.visible)
	await press(KEY_I)
	check("nothing opens without items", not hud._expanded)

	quit(1 if failed else 0)
