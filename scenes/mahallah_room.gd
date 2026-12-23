extends Node3D
class_name BaseRoom

## ==========================================
## BaseRoom.gd
## Shared template script for all environment scenes in TraitDeck.
## Attach this script (or a script that extends it) to the root node
## of every room scene (mahallah_room.tscn, mo_office.tscn, etc.).
##
## SessionManager reads the three exported variables below to:
##   1. Configure the Camera3D position and rotation for this room.
##   2. Teleport the player to the SpawnPoint Marker3D child node.
##
## The ActiveWaypoint/Area3D body_entered signal should be connected
## to _on_area_3d_body_entered() in the Godot editor for each room scene.
## ==========================================

## Camera mode string — reserved for future use ("Static", "Follow", etc.)
@export var camera_mode: String = "Static"

## World-space position the Camera3D should snap to when this room loads.
@export var custom_camera_position: Vector3 = Vector3(0.0, 3.0, 6.0)

## Euler rotation in degrees the Camera3D should adopt when this room loads.
@export var custom_camera_rotation: Vector3 = Vector3(-15.0, 0.0, 0.0)

## Navmesh baking: keep the player this far from props. Chibi bodies are narrower than their
## heads, and 0.5 closes the gaps between beds and wardrobes. Cells must be fine enough to
## represent it (radius rounds up to whole cells); project.godot's map cell size matches.
const NAV_AGENT_RADIUS := 0.3
const NAV_CELL_SIZE := 0.1

## Walkable area for tools/bake_navmeshes.gd (x/z only). The room models include ground far
## outside the walls; without this the bake lets the player walk out of the room.
@export var walk_bounds := AABB()
## false = the walkable area was drawn by hand (icc_inside's balcony aisle); tools/bake_navmeshes.gd leaves it alone.
@export var bake_navmesh := true

## Open-air "Interior" room (cafe): keep the sky and the ground around the floor.
@export var outdoor := false

## Floor footprint of an "Interior" room (world space); the camera keeps its view inside it.
var room_bounds := AABB()
## Height of the tallest wall above the floor; the camera keeps the back wall's top out of frame.
var wall_height := 0.0
var _front: Array = []  # walls with a cut-away part: [mesh node, whole mesh, cut mesh]
var _front_shown := false

func _ready() -> void:
	WindSway.apply(self)  # trees and bushes in the room glb sway in the wind
	if camera_mode == "Interior":
		_make_interior()

## The player is clamped to the navmesh (player.gd), so anything not carved out of it can be
## walked through. Bakes from the whole room (props, NPCs, crowds, decor), not just the room
## model under NavigationRegion3D; waypoints and pickups are left out so they never block.
## Run offline by tools/bake_navmeshes.gd (runtime baking reads meshes back from the GPU).
func bake_walkable_area() -> NavigationMesh:
	var region := get_node_or_null("NavigationRegion3D") as NavigationRegion3D
	if region == null or region.navigation_mesh == null:
		return null
	var nav: NavigationMesh = region.navigation_mesh.duplicate()
	nav.cell_size = NAV_CELL_SIZE
	nav.agent_radius = NAV_AGENT_RADIUS
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = &"nav_bake"
	if walk_bounds.has_volume():
		nav.filter_baking_aabb = AABB(Vector3(walk_bounds.position.x, -50.0, walk_bounds.position.z),
			Vector3(walk_bounds.size.x, 100.0, walk_bounds.size.z))
	for child in get_children():
		if child.name != &"ActiveWaypoint" and not child.is_in_group("collectible") \
				and not (child is Node3D and not child.visible):  # props a story step shows later
			child.add_to_group(&"nav_bake")
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, self)
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	_keep_floor_level(nav)
	region.navigation_mesh = nav
	return nav

## The bake also makes walkable patches on bed/table/roof tops. The player never changes
## height, so the clamp could snap onto one and walk over the furniture: keep only the
## polygons at the spawn point's floor level.
func _keep_floor_level(nav: NavigationMesh) -> void:
	var verts := nav.get_vertices()
	var spawn := get_node_or_null("SpawnPoint") as Node3D
	if verts.is_empty() or spawn == null:
		return
	var floor_y := verts[0].y
	for v in verts:
		if absf(v.y - spawn.global_position.y) < absf(floor_y - spawn.global_position.y):
			floor_y = v.y
	var keep: Array[PackedInt32Array] = []
	for i in nav.get_polygon_count():
		var poly := nav.get_polygon(i)
		if Array(poly).all(func(vi: int) -> bool: return absf(verts[vi].y - floor_y) <= nav.agent_max_climb + 0.01):
			keep.append(poly)
	nav.clear_polygons()
	for poly in keep:
		nav.add_polygon(poly)

## Animal Crossing-style room: nothing outside the walls is drawn (the camera sees a dark
## backdrop there) and the wall nearest the camera is cut away. Collision is untouched.
func _make_interior() -> void:
	var meshes: Array[Node] = find_children("*", "MeshInstance3D", true, false)
	var best := 0.0
	for m: MeshInstance3D in meshes:
		if String(m.name).to_lower().begins_with("floor"):
			var a: AABB = m.global_transform * m.get_aabb()
			if a.size.x * a.size.z > best:
				best = a.size.x * a.size.z
				room_bounds = a
	if best == 0.0:
		push_warning("[TraitDeck] Interior room '%s' has no Floor mesh." % name)
		return
	var keep := room_bounds.grow(0.8)
	for m: MeshInstance3D in meshes:
		var a: AABB = m.global_transform * m.get_aabb()
		var c := a.get_center()
		# Outside the floor (hedges, skyline) or far bigger than it (grass): not part of the room.
		if c.x < keep.position.x or c.x > keep.end.x or c.z < keep.position.z or c.z > keep.end.z \
				or (not outdoor and (a.size.x > keep.size.x or a.size.z > keep.size.z)):
			m.visible = false
		elif "wall" in String(m.name).to_lower():
			wall_height = maxf(wall_height, a.end.y - room_bounds.position.y)
			_cut_front(m, room_bounds.end.z - 1.0)

## In close-ups inside the room the cut-away wall is back, so faces don't have the dark backdrop behind them.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var whole: bool = cam != null and cam.get("active_mode") == "Shot" and cam.global_position.z < room_bounds.end.z - 0.5
	if whole == _front_shown:
		return
	_front_shown = whole
	for wall: Array in _front:
		var m: MeshInstance3D = wall[0]
		m.mesh = wall[1] if whole else wall[2]
		m.visible = m.mesh.get_surface_count() > 0

## Drops the triangles of a wall mesh that lie past z_cut (the camera side).
func _cut_front(m: MeshInstance3D, z_cut: float) -> void:
	var src := m.mesh
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			idx = PackedInt32Array(range(v.size()))
		var kept := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var c: Vector3 = m.global_transform * ((v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0)
			if c.z < z_cut:
				kept.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if kept.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
	_front.append([m, src, out])
	m.mesh = out
	m.visible = out.get_surface_count() > 0  # none left: the whole wall was on the camera side (rooms that model the front wall separately)

## ==========================================
## ACTIVE WAYPOINT TRIGGER
## ==========================================

## Connected to ActiveWaypoint/Area3D body_entered signal in the editor.
## Fires when any CharacterBody3D enters the waypoint collision volume.
## Relays the event to SessionManager to trigger the assessment phase.
func _on_area_3d_body_entered(body: Node3D) -> void:
	# Only react to the Player character — ignore other physics bodies.
	if not (body is CharacterBody3D and body.name == "Player"):
		return

	print("[TraitDeck] Player reached waypoint inside: ", name)

	# Reach up to SessionManager and trigger the assessment phase.
	var session_mgr: Node = get_node_or_null("/root/MainScene/SessionManager")
	if session_mgr and session_mgr.has_method("_on_player_reached_waypoint"):
		session_mgr._on_player_reached_waypoint()
	else:
		push_warning("[TraitDeck] Could not find SessionManager or _on_player_reached_waypoint method.")
