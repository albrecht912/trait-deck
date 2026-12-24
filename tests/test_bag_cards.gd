extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_bag_cards.gd
# L9: a card that needs a held item lifts out of the bag, sparkles at mid-screen and joins the hand.

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

const IDLE := 0  # CardUI.DragState.IDLE; the class name isn't usable before the main scene loads

func _is_card(n: Node) -> bool:
	return n.get_script() != null and n.get_script().resource_path.ends_with("card_ui.gd")

func _initialize() -> void:
	await process_frame
	root.get_node("DatabaseManager").dev_session = true
	var inv := root.get_node("InventoryManager")
	var main = load("res://scenes/main_scene.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.5).timeout
	var hud = main.get_node("GameHUD")
	var hand = main.get_node("AnswerUI/Hand")
	check("the card pile hides with the answers", not main.get_node("AnswerUI/CardDrawpile").is_visible_in_tree())
	main.get_node("AnswerUI").visible = true
	for it in inv.items.duplicate():
		inv.consume(it)
	inv.add("wet_wipes")
	inv.add("cat_treats")
	await process_frame
	check("both items start in the bag", hud._ids.size() == 2)

	var rows := [
		{"card_id": 1, "dialogue_text": "Plain A", "requires_item": null},
		{"card_id": 2, "dialogue_text": "Use the cat food", "requires_item": "cat_treats"},
		{"card_id": 3, "dialogue_text": "Plain B", "requires_item": null},
	]
	var from: Dictionary = hud.lend_items(["cat_treats"])
	check("lent item leaves the bag, the other stays", Array(hud._ids) == ["wet_wipes"] and from.has("cat_treats"))
	hand.populate_hand_with_choices(rows, from)
	check("the pile starts off the left edge", hand.pile.position.x + hand.pile.size.x < 0.0)
	var bag_card
	for c in hand.get_children():
		if _is_card(c) and c.card_db_id == 2:
			bag_card = c
	var ghost = hand.get_node_or_null("BagGhost")
	check("an inventory card copy appears at the bag", ghost != null
		and ghost.global_position.distance_to(from["cat_treats"] - ghost.size * 0.5) < 1.0)
	var mid: Vector2 = hand.get_viewport_rect().size * Vector2(0.5, 0.42)
	var at_mid := false
	var sparkled := false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 4500:
		await process_frame
		if is_instance_valid(ghost) and (ghost.global_position + ghost.size * 0.5).distance_to(mid) < 4.0:
			at_mid = true
		if hand.get_node_or_null("Sparkle") != null:
			sparkled = true
	await create_timer(0.5).timeout
	check("it rises to the middle of the screen", at_mid)
	check("it sparkles there", sparkled)
	check("the copy is gone afterwards", not is_instance_valid(ghost))
	check("the bag card ends up playable in the hand", bag_card.drag_state == IDLE
		and bag_card.mouse_filter == Control.MOUSE_FILTER_STOP and not bag_card.top_level)
	var settled: Array = hand.get_children().filter(func(c): return _is_card(c) and c.drag_state == IDLE)
	check("all three cards are in the fan", settled.size() == 3)
	bag_card._on_mouse_entered()
	check("a hovered card comes to the front", bag_card.z_index > 0)
	bag_card._set_tilt(10.0, -8.0)
	bag_card._on_mouse_exited()
	await create_timer(0.7).timeout
	check("and drops back when the mouse leaves", bag_card.z_index == 0)
	check("card and shadow tilt back together", [bag_card.card_texture, bag_card.card_shadow].all(func(t):
		return is_zero_approx(t.material.get_shader_parameter("x_rot")) and is_zero_approx(t.material.get_shader_parameter("y_rot"))))
	for id in inv.ITEMS:
		if not ResourceLoader.exists("res://assets/ui/icons/%s.svg" % id):
			check("%s has an icon" % id, false)
	var sm = main.get_node("SessionManager")
	var tops := {}
	for item in [101, 112]:
		sm._fetch_cards(item)
		for row in sm._current_card_rows:
			tops[row["card_id"]] = row["top_trait"]
	check("a card shows its highest trait", tops[1011] == 5 and tops[1013] == 1)
	check("a tie goes to the trait listed first", tops[1124] == 2)
	check("the pile has slid into place", is_equal_approx(hand.pile.position.x, hand.PILE_POSITION.x))
	hand.hide_pile()
	await create_timer(0.5).timeout
	check("and slides back out", hand.pile.position.x + hand.pile.size.x < 0.0)
	hud.lend_items([])
	check("after the choice the item is back in the bag", hud._ids.size() == 2)
	quit(1 if failed else 0)
