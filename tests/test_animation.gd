extends SceneTree
# Run: godot --headless --path <project> -s res://tests/test_animation.gd
# Character clips: idle and walk are built from a model's pivots, loop, keep a pre-rotated body's facing,
# swing legs and arms in opposition, and settle back to rest when switching to idle.
# Wind: foliage meshes get the shared sway material and set_strength reaches it.

const CharacterAnimator := preload("res://scenes/character_animator.gd")
const WindSway := preload("res://scenes/wind_sway.gd")

var failed := false

func check(name: String, ok: bool) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", name])
	if not ok:
		failed = true

func pivot(parent: Node, name: String) -> Node3D:
	var n := Node3D.new(); n.name = name; parent.add_child(n); return n

func _initialize() -> void:
	await process_frame
	var model := Node3D.new()
	var body := pivot(model, "Student0"); body.rotation = Vector3(0, 0, 1.2)  # crowd student facing inward
	var head := pivot(body, "HeadPivot_003")
	var hip_l := pivot(body, "HipPivotL"); var hip_r := pivot(body, "HipPivotR")
	var arm_l := pivot(body, "ShoulderPivotL")
	var tail := pivot(model, "TailPivot")
	root.add_child(model)
	var p := CharacterAnimator.attach(model)
	check("player created and playing idle", p != null and p.is_playing() and p.current_animation == "idle")
	check("idle and walk loop", p.get_animation(&"idle").loop_mode == Animation.LOOP_LINEAR and p.get_animation(&"walk").loop_mode == Animation.LOOP_LINEAR)
	p.speed_scale = 1.0
	p.seek(0.0, true)
	check("body keeps its facing at t=0", is_equal_approx(body.rotation.z, 1.2))
	p.seek(1.0, true)
	check("head turns", absf(head.rotation.y) > deg_to_rad(5))
	p.seek(1.2, true)
	check("body breathes", body.scale.y > 1.01)
	check("tail swishes", absf(tail.rotation.z) > deg_to_rad(5))
	check("limbs at rest while idle", absf(hip_l.rotation.x) < 0.001 and absf(arm_l.rotation.x) < 0.001)

	p.play(&"walk")  # no blend, so seek() shows the clip itself
	p.seek(0.0, true)
	check("left leg forward, right leg back", hip_l.rotation.x < -0.3 and hip_r.rotation.x > 0.3)
	check("left arm swings opposite the left leg", arm_l.rotation.x > 0.2)
	check("walk keeps the body's facing", absf(body.rotation.z - 1.2) < deg_to_rad(4))
	p.seek(0.125, true)
	check("body bobs up at the passing step", body.position.y > 0.04)
	p.seek(0.25, true)
	check("legs swap at the next contact", hip_l.rotation.x > 0.3 and hip_r.rotation.x < -0.3)
	p.seek(0.125, true)  # mid-step: body up, limbs passing
	CharacterAnimator.set_walking(p, true)  # already walking: must not restart or blend
	check("set_walking(true) while walking keeps the clip running", p.current_animation == "walk" and is_equal_approx(p.current_animation_position, 0.125))
	p.seek(0.25, true)
	CharacterAnimator.set_walking(p, false)
	await create_timer(0.4).timeout  # let real frames run past the 0.15 s blend
	check("back to idle", p.current_animation == "idle")
	check("limbs settle to rest after walking", absf(hip_l.rotation.x) < 0.01 and absf(arm_l.rotation.x) < 0.01)
	check("squash released after walking", body.scale.y > 0.99)

	# Phone clips put a phone in the hand; dozing shuts the eyes and sitting up opens them again.
	var hero := (load("res://assets/characters/protagonist.glb") as PackedScene).instantiate() as Node3D
	root.add_child(hero)
	var hp := CharacterAnimator.attach(hero)
	hp.speed_scale = 1.0
	CharacterAnimator.pose(hp, &"sit_type")
	var phone := hero.find_child("Phone", true, false) as Node3D
	check("typing holds a phone", phone != null and phone.visible)
	CharacterAnimator.pose(hp, &"sit_doze")
	check("phone put away afterwards", not phone.visible)
	var eye := hero.find_child("Eye1*", true, false) as Node3D
	hp.play(&"sit_doze", 0.0)
	hp.seek(1.2, true)
	check("eyes shut while dozing", eye.scale.y < 0.2)
	hp.play(&"sit", 0.0)
	hp.seek(0.1, true)
	check("eyes open again", eye.scale.y > 0.9)
	var hero_body := hero.find_child("HeadPivot*", true, false).get_parent() as Node3D
	hp.play(&"kneel", 0.0)
	hp.seek(0.0, true)
	check("kneeling lowers the body", hero_body.position.y < -0.2)
	for clip: StringName in CharacterAnimator.ACTING:
		CharacterAnimator.pose(hp, clip)
	check("every acting clip builds", CharacterAnimator.ACTING.keys().all(func(c): return hp.has_animation(c)))
	CharacterAnimator.pose(hp, &"sit_drink")
	check("only the bottle is in hand while drinking", hp.get_meta("bottle").visible and not hp.get_meta("sachet").visible and not hp.get_meta("pen").visible)
	CharacterAnimator.pose(hp, &"sit")
	check("hands empty again when sitting back", not hp.get_meta("bottle").visible)
	var shiver := hp.get_animation(&"sit_pen")
	var arm := range(shiver.get_track_count()).filter(func(i): return String(shiver.track_get_path(i)).contains("ShoulderPivotL"))[0] as int
	check("his pen hand trembles", absf(shiver.track_get_key_value(arm, 1).x - shiver.track_get_key_value(arm, 4).x) > 0.1)
	CharacterAnimator.pose(hp, &"stand_pocket")
	var strip: bool = hp.get_meta("blister").visible
	CharacterAnimator.pose(hp, &"idle")
	check("Haris holds the empty strip, then it is put away", strip and not hp.get_meta("blister").visible)
	hp.set_meta("gait", "_weak")
	CharacterAnimator.set_walking(hp, true)
	check("a gait swaps in its own walk", hp.current_animation == "walk_weak" and hp.get_meta("backpack").visible)
	hp.remove_meta("gait")
	CharacterAnimator.set_walking(hp, false)
	check("without it, the plain idle is back", hp.current_animation == "idle" and not hp.get_meta("backpack").visible)
	var poses := {}
	var named := RegEx.create_from_string("pose:(\\w+)")
	for m in named.search_all(str(load("res://scenes/story.gd").STEPS)):
		poses[m.get_string(1)] = true
	check("every pose the story names exists", poses.size() > 20 and poses.keys().all(func(p):
		return CharacterAnimator.ACTING.has(StringName(p)) or hp.has_animation(p) or p == "eat"))  # the kitten's
	check("people have no eating clip", not hp.has_animation(&"eat"))
	var kitten := (load("res://assets/characters/stray_kitten.glb") as PackedScene).instantiate() as Node3D
	root.add_child(kitten)
	var kp := CharacterAnimator.attach(kitten)
	kp.play(&"eat", 0.0)
	kp.seek(0.0, true)
	check("kitten puts its head down to eat", (kitten.find_child("HeadPivot*", true, false) as Node3D).rotation.x > 0.9)

	var bare := Node3D.new()
	check("no pivots -> no player", CharacterAnimator.attach(bare) == null)
	CharacterAnimator.set_walking(null, true)  # must not crash for models without pivots
	bare.free()
	model.free()

	var room := Node3D.new()
	var leaf := MeshInstance3D.new(); leaf.name = "Tree0Leaf2"; leaf.mesh = SphereMesh.new()
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.36, 0.68, 0.29)
	leaf.mesh.surface_set_material(0, mat)
	var wall := MeshInstance3D.new(); wall.name = "WallBack"; wall.mesh = BoxMesh.new()
	room.add_child(leaf); room.add_child(wall)
	WindSway.apply(room)
	var sway := leaf.material_override as ShaderMaterial
	check("foliage gets the sway material", sway != null and sway.shader.resource_path.ends_with("foliage_sway.gdshader"))
	check("other meshes untouched", wall.material_override == null)
	check("albedo carried over", sway != null and sway.get_shader_parameter("albedo") == Color(0.36, 0.68, 0.29))
	WindSway.set_strength(3.0)
	check("storm strength reaches material", sway != null and sway.get_shader_parameter("wind_strength") == 3.0)
	WindSway.set_strength(1.0)
	sway.shader.get_shader_uniform_list()  # forces the compile; a SHADER ERROR would print here
	var kid := (load("res://assets/characters/protagonist.glb") as PackedScene).instantiate()
	root.add_child(kid)
	DressCode.apply(kid, true)
	var torso := kid.find_children("Torso*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var legs := kid.find_children("Leg*", "MeshInstance3D", true, false)
	check("formal: white shirt with a tie, black trousers", torso.material_override.albedo_color == DressCode.WHITE \
		and torso.has_node("Tie") and legs.size() == 2 and legs.all(func(l): return l.material_override.albedo_color == DressCode.BLACK))
	check("formal: hands stay skin", kid.find_children("Hand*", "MeshInstance3D", true, false).all(func(h): return h.material_override == null))
	DressCode.apply(kid, false)
	check("dress comes off", torso.material_override == null and not torso.has_node("Tie"))
	kid.free()
	var rows := Node3D.new()
	rows.set_script(load("res://scenes/prayer_rows.gd"))
	root.add_child(rows)
	rows.fill(1.0, [Vector2(-1.2, -0.1)])
	var kids := rows.get_children()
	check("prayer rows: boys left of the aisle, girls right", kids.size() > 20 and kids.all(func(k):
		return (k.scene_file_path.ends_with("crowd_student_b.glb")) == (k.position.x > 0)))
	check("prayer rows: kept seat stays free", not kids.any(func(k): return Vector2(k.position.x, k.position.z).distance_to(Vector2(-1.2, -0.1)) < 0.3))
	check("prayer rows: both boy models used", rows.BOYS.all(func(b): return kids.any(func(k): return k.scene_file_path.ends_with(b + ".glb"))))
	rows.pose("pledge")
	check("prayer rows: everyone takes the pledge together", kids.all(func(k): return k.get_meta("anim").current_animation == "pledge"))
	rows.free()
	room.free()
	quit(1 if failed else 0)
