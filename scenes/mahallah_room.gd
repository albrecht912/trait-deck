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

## Floor footprint of an "Interior" room (world space); the camera keeps its view inside it.
var room_bounds := AABB()
## Height of the tallest wall above the floor; the camera keeps the back wall's top out of frame.
var wall_height := 0.0

func _ready() -> void:
	WindSway.apply(self)  # trees and bushes in the room glb sway in the wind
	if camera_mode == "Interior":
		_make_interior()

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
				or a.size.x > keep.size.x or a.size.z > keep.size.z:
			m.visible = false
		elif "wall" in String(m.name).to_lower():
			wall_height = maxf(wall_height, a.end.y - room_bounds.position.y)
			_cut_front(m, room_bounds.end.z - 1.0)

## Drops the triangles of a wall mesh that lie past z_cut (the camera side).
static func _cut_front(m: MeshInstance3D, z_cut: float) -> void:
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
	m.mesh = out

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
