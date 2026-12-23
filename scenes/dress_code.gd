class_name DressCode
## Story "dress": "formal" puts every character in the room (and the player) in a white
## long-sleeve shirt, black trousers or skirt and a black tie. Other steps take it off the player.

const WHITE := Color(0.95, 0.95, 0.93)
const BLACK := Color(0.09, 0.09, 0.11)
const PARTS := {"Torso": WHITE, "Sleeve": WHITE, "Arm": WHITE, "Leg": BLACK, "Skirt": BLACK}  # Arm: bare forearm -> long sleeve

static func apply(root: Node, formal: bool) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var part := m.name.rstrip("-_.0123456789")  # Arm-1_007, Leg1, Torso_001 -> Arm, Leg, Torso
		if not PARTS.has(part):
			continue
		if formal and m.find_parent("BoothRep*"):
			continue  # club stalls: they weren't at the ceremony
		var tie := m.get_node_or_null("Tie")
		if not formal:
			m.material_override = null
			if tie:  # not free(): its own meshes are still ahead in this loop
				m.remove_child(tie)
				tie.queue_free()
			continue
		var mat := m.get_active_material(0).duplicate() as StandardMaterial3D
		mat.albedo_texture = null
		mat.albedo_color = PARTS[part]
		m.material_override = mat
		if part == "Torso" and tie == null:
			m.add_child(_tie())

## Knot and blade on the shirt front (torso mesh: 0.44 m tall, front face at z 0.16).
static func _tie() -> Node3D:
	var tie := Node3D.new()
	tie.name = "Tie"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = BLACK
	for piece: Array in [[Vector3(0.08, 0.05, 0.03), Vector3(0, 0.41, 0.165)], [Vector3(0.065, 0.3, 0.02), Vector3(0, 0.24, 0.165)]]:
		var box := BoxMesh.new()
		box.size = piece[0]
		box.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position = piece[1]
		tie.add_child(mi)
	return tie
