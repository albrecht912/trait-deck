extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_interact.gd

var failed := false

class FakePlayer extends Node3D:
	var input_enabled := true
	var toast := ""
	func show_toast(text: String) -> void:
		toast = text

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

# Untyped on purpose: naming ItemPopup here compiles inventory_manager.gd before autoloads exist.
func _popup() -> Node:
	for c in root.get_children():
		if c.get_script() != null and c.get_script().resource_path == "res://scenes/ui/item_popup.gd":
			return c
	return null

func _make_collectible(room: Node3D) -> Area3D:
	var c: Area3D = load("res://scenes/unmarked_collectible.tscn").instantiate()
	c.item_id = "cat_treats"
	room.add_child(c)
	return c

func _make_player(room: Node3D) -> CharacterBody3D:
	var p := CharacterBody3D.new()
	p.name = "Player"
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	p.add_child(shape)
	room.add_child(p)
	return p

func _initialize() -> void:
	await process_frame
	var dm = root.get_node("DatabaseManager")
	var tt = root.get_node("TelemetryTracker")
	var inv = root.get_node("InventoryManager")
	for a in ["move_forward", "move_backward", "move_left", "move_right", "interact"]:
		check("input action %s exists" % a, InputMap.has_action(a))
	dm.db.query("INSERT INTO SESSION (student_name) VALUES ('test_interact');")
	dm.active_session_id = dm.db.get_last_insert_rowid()

	var room := Node3D.new()
	root.add_child(room)
	var coll := _make_collectible(room)
	_make_player(room)
	await _frames(3)
	check("walking onto a collectible does not collect it", not inv.has("cat_treats"))

	var fake := FakePlayer.new()
	root.add_child(fake)
	coll.interact(fake)
	await process_frame
	var popup := _popup()
	check("interact opens the popup and locks input", popup != null and not fake.input_enabled)
	popup.choose(false)
	await _frames(2)
	check("Leave It keeps the item", not inv.has("cat_treats") and is_instance_valid(coll) and coll.is_inside_tree() and fake.input_enabled)

	coll.interact(fake)
	await process_frame
	_popup().choose(true)
	await _frames(2)
	dm.db.query_with_bindings("SELECT COUNT(*) AS n FROM TELEMETRY_LOG WHERE event_type = 'collectible_found' AND session_id = ?;", [dm.active_session_id])
	check("Pick Up collects and logs", inv.has("cat_treats") and int(dm.db.query_result[0]["n"]) == 1
		and not is_instance_valid(coll) and fake.input_enabled and fake.toast.begins_with("Picked up"))

	var again := _make_collectible(room)
	await _frames(2)
	check("picked item does not respawn", not is_instance_valid(again) or again.is_queued_for_deletion())

	var tidy: Area3D = load("res://scenes/tidy_task.tscn").instantiate()
	tidy.task_id = "t_interact"
	room.add_child(tidy)
	_make_player(room)
	await _frames(3)
	check("tidy needs E", not tt.tidied.has("t_interact"))
	tidy.interact(fake)
	check("tidy after interact", tt.tidied.has("t_interact"))

	var npc: Area3D = load("res://scenes/optional_interactable.tscn").instantiate()
	npc.kind = "npc"
	npc.interact_id = "npc_interact"
	room.add_child(npc)
	_make_player(room)
	await _frames(3)
	check("NPC needs E", tt.mark_interacted("npc", "npc_interact"))

	inv.clear()
	tt.reset()
	quit(1 if failed else 0)
