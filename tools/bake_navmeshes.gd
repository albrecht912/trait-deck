extends SceneTree
# Re-bakes every story room's walkable area from the whole room (props, NPCs, crowds, decor) and
# writes it into the room's .tscn. Run after moving anything in a room (editor closed):
#   godot --headless --path <project> -s res://tools/bake_navmeshes.gd
# Use this, not the editor's "Bake NavigationMesh" button: that only sees the room model under
# NavigationRegion3D, so props placed beside it can be walked through.

func _initialize() -> void:
	await process_frame
	var rooms := {}
	for st in load("res://scenes/story.gd").STEPS:
		rooms[st["room"]] = true
	for path: String in rooms:
		var room: BaseRoom = load(path).instantiate()
		if not room.bake_navmesh:
			print("%s: hand-drawn walkable area, skipped" % path.get_file())
			room.free()
			continue
		room.camera_mode = ""  # skip the interior cut-away so the front wall still blocks
		root.add_child(room)   # in the tree: pickups join their "collectible" group in _ready
		var nav := room.bake_walkable_area()
		room.free()
		if nav == null:
			push_error("%s has no NavigationRegion3D navmesh" % path)
			continue
		_write(path, nav)
		print("%s: %d polygons" % [path.get_file(), nav.get_polygon_count()])
	quit()

## Swaps the vertices/polygons lines of the scene's NavigationMesh sub-resource.
func _write(path: String, nav: NavigationMesh) -> void:
	var polys: Array = []
	for i in nav.get_polygon_count():
		polys.append(nav.get_polygon(i))
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var out: PackedStringArray = []
	var inside := false
	for line in lines:
		if line.begins_with("[sub_resource type=\"NavigationMesh\""):
			inside = true
			out.append(line)
			out.append("cell_size = %s" % snappedf(nav.cell_size, 0.001))
			out.append("agent_radius = %s" % snappedf(nav.agent_radius, 0.001))
			out.append("vertices = " + var_to_str(nav.get_vertices()))
			out.append("polygons = " + var_to_str(polys))
			continue
		if inside and line.begins_with("["):
			inside = false
		if inside and line.get_slice(" = ", 0) in ["vertices", "polygons", "cell_size", "agent_radius"]:
			continue
		out.append(line)
	FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(out))
