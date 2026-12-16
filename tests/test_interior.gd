extends SceneTree

## Interior rooms: outside geometry hidden, front wall cut away, camera kept inside the room.

var _fails := 0

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _initialize() -> void:
	await process_frame
	var room: Node3D = load("res://scenes/musolla.tscn").instantiate()
	root.add_child(room)
	await process_frame
	var b: AABB = room.room_bounds
	_check(b.has_volume() and b.size.x > 15.0, "musolla floor bounds found")
	_check(room.wall_height >= 4.0, "wall height measured")

	var grass_hidden := true
	var front_tris := 0
	var wall_tris := 0
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name).to_lower()
		if n.begins_with("grass") and m.visible:
			grass_hidden = false
		if "wall" in n and m.visible:
			var arr := m.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				wall_tris += 1
				var c: Vector3 = m.global_transform * ((v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0)
				if c.z > b.end.z - 1.0:
					front_tris += 1
	_check(grass_hidden, "grass outside the room is hidden")
	_check(wall_tris > 0 and front_tris == 0, "front wall cut, other walls kept (%d tris left)" % wall_tris)

	var cam: Camera3D = load("res://scenes/camera_3d.gd").new()
	root.add_child(cam)
	cam.setup_camera_for_room("Interior", Vector3.ZERO, Vector3.ZERO, b, room.wall_height)
	_check(cam.fov < 40.0 and cam.rotation_degrees.x < -40.0, "interior camera is narrow and tilted down")
	_check(cam.global_position.z > b.position.z and cam.global_position.y > room.wall_height, "camera sits above the walls")
	cam.setup_camera_for_room("Static", Vector3(0, 3, 6), Vector3(-15, 0, 0))
	_check(is_equal_approx(cam.fov, 90.0) or cam.fov > 60.0, "static rooms get the wide camera back")

	quit(1 if _fails else 0)
