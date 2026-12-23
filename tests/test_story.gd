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

	var card_ids: Array = seed["CARD_OPTION"].map(func(c): return int(c["card_id"]))
	var lines_ok := true
	for st in steps:
		for key in ["intro", "pre", "post"]:
			for l in st.get(key, []):
				lines_ok = lines_ok and (l.size() == 2 or (l.size() == 3 and _cond_ok(l[2], bag, st, card_ids)))
		for scene in st.get("during", []):
			for l in scene:
				lines_ok = lines_ok and l.size() == 2
		for o in st.get("offers", []):
			for l in o.get("yes_lines", []) + o.get("no_lines", []):
				lines_ok = lines_ok and l.size() == 2
	check("cutscene lines well formed", lines_ok)

	# Offers and gates point at real items, cards of their own step, and POIs in their room.
	var data_ok := true
	for st in steps:
		var room: Node = load(st["room"]).instantiate()
		var own: Array = card_ids.filter(func(c): return c / 10 == st.get("item", -1))
		for o in st.get("offers", []):
			data_ok = data_ok and bag.has(o["item"]) and o["at"] in ["intro", "card"] \
				and o.get("cards", []).all(func(c): return own.has(c))
		var g: Dictionary = st.get("gate", {})
		if not g.is_empty():
			data_ok = data_ok and g["at"] in ["qte", "card"] and g.get("cards", []).all(func(c): return own.has(c)) \
				and (g.get("need", "") == "" or (bag.has(g["need"]) and _has_pickup(room, g["need"]))) \
				and (g.get("poi", "") == "" or room.find_children("*", "Area3D", true, false).any(func(n): return n.get("interact_id") == g["poi"])) \
				and (g.get("skip_if", "") == "" or bag.has(g["skip_if"]))
		if st.has("line"):  # everyone in the line stands in the room, is cast, or is the player
			data_ok = data_ok and st["line"]["who"].all(func(w): return w == "Player" or st.get("cast", {}).has(w) or room.find_child(w, true, false) != null)
		if st.has("midway"):
			data_ok = data_ok and room.find_child(st["midway"]["trigger"], true, false) is Area3D
		for who in st.get("cast", {}):
			data_ok = data_ok and ResourceLoader.exists("res://assets/characters/%s.glb" % st["cast"][who][0])
		room.free()
	check("offers, gates and cast point at real items, cards, POIs and models", data_ok)
	var story = load("res://scenes/story.gd")
	check("dev picker: chapter and act carry on from the steps before", steps.size() > 10 and story.chapter_at(9).begins_with("Act II: ")
		and story.act_before(10).begins_with("Act II") and story.act_before(7) == "" and story.act_before(0) == "")
	check("cutscene-only steps have something to play", steps.all(func(st): return st.get("item", 0) != 0 or not st.get("post", []).is_empty() or st.has("midway") or not st.get("during", []).is_empty()))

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

## "has:/not:<item>" names a bag item; "card:<id>,..." names cards dealt in that same step.
func _cond_ok(cond: String, bag: Dictionary, st: Dictionary, card_ids: Array) -> bool:
	var arg := cond.get_slice(":", 1)
	if cond.begins_with("card:"):
		return Array(arg.split(",")).all(func(c): return card_ids.has(int(c)) and int(c) / 10 == st.get("item", -1))
	return (cond.begins_with("has:") or cond.begins_with("not:")) and bag.has(arg)

func _has_pickup(room: Node, item: String) -> bool:
	return room.find_children("*", "Area3D", true, false).any(func(n): return n.get("item_id") == item)
