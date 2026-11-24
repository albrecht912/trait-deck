extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_hud.gd

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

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

	im.consume("cat_treats")
	await process_frame
	check("consuming an item removes its card", hud._cards.size() == 2 and not hud.get_node("%Bubble").visible)
	im.clear()
	await process_frame
	check("clear hides the deck", not deck.visible)

	quit(1 if failed else 0)
