extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_collision.gd
# Every story room: props block the player (their centre is off the navmesh), while the
# waypoint and every interactable stay reachable from the spawn point.

const INTERACT_RANGE := 1.6
var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _initialize() -> void:
	await process_frame
	var rooms := {}
	for st in load("res://scenes/story.gd").STEPS:  # true: a "talk" step, the waypoint marks an NPC to talk to
		rooms[st["room"]] = rooms.get(st["room"], false) or st.has("talk")
	var map := root.get_world_3d().navigation_map
	for path: String in rooms:
		var tag := path.get_file().get_basename()
		var t0 := Time.get_ticks_msec()
		var room: Node3D = load(path).instantiate()
		root.add_child(room)
		var ms := Time.get_ticks_msec() - t0
		print("   %s loaded+baked in %d ms" % [tag, ms])

		var spawn: Vector3 = room.get_node("SpawnPoint").global_position
		# The map syncs in the background; wait until it serves this room's navmesh.
		for i in 60:
			await physics_frame
			if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point_owner(map, spawn).is_valid():
				break
		var y := spawn.y
		var start := NavigationServer3D.map_get_closest_point(map, spawn)
		check(tag + ": spawn is walkable", flat(start, spawn) < 0.75)

		var reach := func(target: Vector3, within: float) -> bool:
			var goal := NavigationServer3D.map_get_closest_point(map, Vector3(target.x, y, target.z))
			if flat(goal, target) > within:
				return false
			var route := NavigationServer3D.map_get_path(map, start, goal, true)
			return not route.is_empty() and route[route.size() - 1].distance_to(goal) < 0.3
		var wp: Vector3 = room.get_node("ActiveWaypoint/Area3D").global_position  # its trigger: in the rain corridor the arrow is a decoy further on
		# Someone ringed in by others or behind a counter leaves a walkable island under them:
		# reaching any side of them within talking range counts.
		var beside := func(at: Vector3) -> bool:
			return [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK].any(func(d: Vector3) -> bool:
				return reach.call(at + d * 1.3, 0.3))
		var wp_ok: bool = reach.call(wp, 1.0)
		if rooms[path]:  # a group stands there
			wp_ok = beside.call(wp)
		check(tag + ": waypoint reachable", wp_ok)
		var unreachable: Array = []
		for n: Node3D in get_nodes_in_group("interactable"):
			if room.is_ancestor_of(n) and not reach.call(n.global_position, INTERACT_RANGE) \
					and not beside.call(n.global_position):
				unreachable.append(n.name)
		check(tag + ": interactables reachable " + str(unreachable), unreachable.is_empty())

		if not room.bake_navmesh:
			print("   %s: hand-drawn walkable area, prop check skipped (see FEATURES L2)" % tag)
			room.free()
			await physics_frame
			continue
		var b: AABB = room.walk_bounds.grow(0.05)
		var nav: NavigationMesh = room.get_node("NavigationRegion3D").navigation_mesh
		check(tag + ": can't walk out of the room", Array(nav.get_vertices()).all(func(v: Vector3) -> bool:
			return v.x >= b.position.x and v.x <= b.end.x and v.z >= b.position.z and v.z <= b.end.z))
		var walk_through: Array = []
		for child in room.get_children():
			if child is NavigationRegion3D or child.name == &"ActiveWaypoint" or child.is_in_group("collectible") \
					or (child is Node3D and not child.visible):  # props a story step shows later (the bake skips them too)
				continue
			# Each solid piece standing on the player's floor (not wall signs or overhead decor);
			# per piece, since a crowd's middle is a gap you can walk through.
			for m: MeshInstance3D in child.find_children("*", "MeshInstance3D", true, false):
				var box: AABB = m.global_transform * m.get_aabb()
				if box.position.y > y + 0.3 or box.end.y < y + 0.3 or box.size.x < 0.2 or box.size.z < 0.2:
					continue
				var c := box.get_center()
				if flat(NavigationServer3D.map_get_closest_point(map, Vector3(c.x, y, c.z)), c) < 0.05:
					walk_through.append("%s/%s" % [child.name, m.name])
		check(tag + ": props block the player " + str(walk_through), walk_through.is_empty())
		room.free()
		await physics_frame

	quit(1 if failed else 0)
