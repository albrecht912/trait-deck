extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_story.gd
# The flow in scenes/story.gd, the cards in data/seed.json, the bag items and the results text agree.

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _initialize() -> void:
	await process_frame
	var steps: Array = load("res://scenes/story.gd").STEPS
	var seed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/seed.json"))
	var bag: Dictionary = load("res://inventory_manager.gd").ITEMS
	var tp = load("res://trait_profile.gd")

	var item_ids: Array = seed["ITEM"].map(func(i): return int(i["item_id"]))
	var used: Array = steps.map(func(st): return int(st.get("item", 0))).filter(func(i): return i != 0)
	check("every story choice is in the seed", used.all(func(i): return item_ids.has(i)))
	check("every seed item is played exactly once", item_ids.all(func(i): return used.count(i) == 1))
	check("every room scene exists", steps.all(func(st): return ResourceLoader.exists(st["room"])))

	var cards_by_item := {}
	for c in seed["CARD_OPTION"]:
		cards_by_item.get_or_add(int(c["item_id"]), []).append(c)
	check("3–4 cards per choice (plus optional bag card)", item_ids.all(func(i):
		var n: int = cards_by_item.get(i, []).filter(func(c): return c.get("requires_item") == null).size()
		return n >= 3 and n <= 4))
	var effect_cards := {}
	var values_ok := true
	for e in seed["CARD_EFFECT"]:
		effect_cards[int(e["card_id"])] = true
		values_ok = values_ok and e["value"] >= 1 and e["value"] <= 5
	check("every card has a trait effect", seed["CARD_OPTION"].all(func(c): return effect_cards.has(int(c["card_id"]))))
	check("effect values on the 1–5 scale", values_ok)
	check("bag cards need/grant real items", seed["CARD_OPTION"].all(func(c):
		return (c.get("requires_item") == null or bag.has(c["requires_item"])) \
			and (c.get("grants_item") == null or bag.has(c["grants_item"]))))

	var lines_ok := true
	for st in steps:
		for key in ["intro", "pre", "after_qte", "post"]:
			for l in st.get(key, []):
				lines_ok = lines_ok and (l.size() == 2 or (l.size() == 3 and (l[2].begins_with("has:") or l[2].begins_with("not:")) and bag.has(l[2].get_slice(":", 1))))
	check("cutscene lines well formed", lines_ok)
	check("cutscene-only steps have something to play", steps.all(func(st): return st.get("item", 0) != 0 or not st.get("post", []).is_empty()))

	var card_ids: Array = seed["CARD_OPTION"].map(func(c): return int(c["card_id"]))
	check("results moments point at real cards", tp.MOMENTS.keys().all(func(k): return card_ids.has(k)))
	check("Haris lines point at played choices", tp.HARIS_LINES.keys().all(func(k): return used.has(k)))

	# The cutscene player shows each line, finishes typing on the first press, then closes.
	var ui = load("res://scenes/ui/cutscene_ui.gd").new()
	ui._lines = [["HARIS", "Hello there, this line is long enough that it is still being typed when the test presses."], ["", "Narration."]]
	var done := [false]
	ui.finished.connect(func(): done[0] = true)
	root.add_child(ui)
	await create_timer(0.6).timeout
	check("first line shown with speaker", ui._speaker.text == "Haris" and ui._text.text.begins_with("Hello there"))
	ui.advance()
	check("first press finishes typing", ui._text.visible_ratio == 1.0 and ui._index == 0)
	ui.advance()
	check("second press shows narration without a speaker", ui._index == 1 and not ui._speaker.visible)
	ui.advance()
	ui.advance()
	await create_timer(0.5).timeout
	check("closes after the last line", done[0])

	quit(1 if failed else 0)
