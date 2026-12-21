class_name CharacterAnimator
extends RefCounted

## Builds "idle", "walk", "sit", "clap", "lean", "reach", "sit_reach" and "sit_phone" clips for a character model on its own AnimationPlayer and starts idle.
##   idle (4.8 s): breathing, weight shift, slow head turn; kitten ear twitch + tail swish.
##   walk (0.5 s, two steps): legs swing from HipPivot*, arms counter-swing from ShoulderPivot*,
##        body bobs at each passing step and squashes slightly on each footfall.
##   sit, clap: idle with the legs swung forward onto a seat / the arms clapping every CLAP_BEAT.
##   reach, sit_reach, sit_phone: right hand held out (standing / seated); seated head-down over a phone.
##   lean: panting, body tipped to its -X side with that hand propped out (Haris at the tree).
## Pivot empties come from art/src/build_characters.py. Keys are offsets from each node's rest pose,
## so crowd students pre-rotated to face each other keep their facing. Both clips key the same
## body/head/limb properties, so blending between them always settles back to the rest pose.

const IDLE_LENGTH := 4.8
const WALK_LENGTH := 0.5
const BLEND := 0.15
const CLAP_BEAT := 0.4  # seconds per clap
const CLAP_HIT := 0.12  # into each beat, when the hands meet

static func attach(model: Node3D) -> AnimationPlayer:
	var heads := model.find_children("HeadPivot*", "Node3D", true, false)
	if heads.is_empty():
		return null
	var idle := _clip(IDLE_LENGTH)
	var walk := _clip(WALK_LENGTH)
	var hips := {}  # sit clip: hip pivot -> legs swung straight forward
	var arms := {}  # clap clip: shoulder pivot -> [hands apart, hands together]
	var it := [0.0, 1.2, 2.4, 3.6, 4.8]
	var wt := [0.0, 0.125, 0.25, 0.375, 0.5]  # contact, passing, contact, passing, contact
	for hp: Node3D in heads:
		var body := hp.get_parent() as Node3D
		var s := body.scale
		var r := body.rotation
		var p := body.position
		var h := hp.rotation
		var breathe := s * Vector3(1.015, 1.03, 1.015)
		var sway := Vector3(0, 0, deg_to_rad(2.0))
		_track(idle, model, body, "scale", it, [s, breathe, s, breathe, s])
		_track(idle, model, body, "rotation", it, [r, r + sway, r, r - sway, r])
		_track(idle, model, body, "position", [0.0, IDLE_LENGTH], [p, p])
		_track(idle, model, hp, "rotation", [0.0, 1.0, 2.0, 2.8, 3.8, 4.8],
			[h, h + Vector3(0.05, deg_to_rad(14), 0), h + Vector3(0.05, deg_to_rad(14), 0), h, h + Vector3(-0.03, deg_to_rad(-9), 0), h])
		var squash := s * Vector3(1.04, 0.95, 1.04)
		var roll := Vector3(0, 0, deg_to_rad(3.0))
		var up := p + Vector3(0, 0.06, 0)
		var nod := h + Vector3(0.06, 0, 0)
		_track(walk, model, body, "scale", wt, [squash, s, squash, s, squash])
		_track(walk, model, body, "rotation", wt, [r + roll, r, r - roll, r, r + roll])
		_track(walk, model, body, "position", wt, [p, up, p, up, p])
		_track(walk, model, hp, "rotation", wt, [h, nod, h, nod, h])
		for limb: Node3D in body.get_children().filter(func(n): return n is Node3D and (n.name.begins_with("HipPivot") or n.name.begins_with("ShoulderPivot"))):
			var rest := limb.rotation
			var left := limb.name.contains("PivotL")
			var amp := deg_to_rad(28.0) if limb.name.begins_with("Hip") else deg_to_rad(-22.0)  # arms swing opposite the legs
			var fwd := rest - Vector3(amp if left else -amp, 0, 0)  # rotating -X swings a limb toward +Z (forward)
			var back := rest + Vector3(amp if left else -amp, 0, 0)
			_track(walk, model, limb, "rotation", wt, [fwd, rest, back, rest, fwd])
			_track(idle, model, limb, "rotation", [0.0, IDLE_LENGTH], [rest, rest])
			if limb.name.begins_with("Hip"):
				hips[limb] = rest - Vector3(PI / 2, 0, 0)  # -X swings both legs forward
			else:  # clap: arms raised forward, swung in to meet in front of the chest and back out
				var side := 1.0 if left else -1.0  # +Y turns the left arm (on -X) inward
				arms[limb] = [rest + Vector3(-deg_to_rad(80), side * deg_to_rad(25), 0), rest + Vector3(-deg_to_rad(80), side * deg_to_rad(58), 0)]
	for ear: Node3D in model.find_children("EarPivot*", "Node3D", true, false):
		var e := ear.rotation
		var at := 3.0 if ear.name.begins_with("EarPivotL") else 1.5
		_track(idle, model, ear, "rotation", [0.0, at, at + 0.08, at + 0.2, IDLE_LENGTH],
			[e, e, e + Vector3(deg_to_rad(-25), 0, 0), e, e])
	for tail: Node3D in model.find_children("TailPivot*", "Node3D", true, false):
		var t := tail.rotation
		var keys: Array = []
		for i in 9:
			keys.append(t + Vector3(0, 0, deg_to_rad(18) * (1 if i % 2 else -1) * (0 if i in [0, 8] else 1)))
		_track(idle, model, tail, "rotation", [0.0, 0.6, 1.2, 1.8, 2.4, 3.0, 3.6, 4.2, 4.8], keys)
	var sit: Animation = idle.duplicate(true)  # idle breathing, legs forward onto a stool
	for limb: Node3D in hips:
		var i := sit.find_track(NodePath(str(model.get_path_to(limb)) + ":rotation"), Animation.TYPE_VALUE)
		for k in sit.track_get_key_count(i):
			sit.track_set_key_value(i, k, hips[limb])
	var clap: Animation = idle.duplicate(true)  # idle breathing, a clap every CLAP_BEAT
	for limb: Node3D in arms:
		var i := clap.find_track(NodePath(str(model.get_path_to(limb)) + ":rotation"), Animation.TYPE_VALUE)
		while clap.track_get_key_count(i) > 0:
			clap.track_remove_key(i, 0)
		var beat := 0.0
		while beat < IDLE_LENGTH:
			clap.track_insert_key(i, beat, arms[limb][0])
			clap.track_insert_key(i, beat + CLAP_HIT, arms[limb][1])
			beat += CLAP_BEAT
		clap.track_insert_key(i, IDLE_LENGTH, arms[limb][0])
	var lean_clip: Animation = idle.duplicate(true)  # out of breath, leaning on something at the model's -X side
	for hp: Node3D in heads:
		var body := hp.get_parent() as Node3D
		var pant: Array = []
		var times: Array = []
		for k in 9:  # a heavy breath every 1.2 s
			times.append(k * IDLE_LENGTH / 8.0)
			pant.append(body.scale * (Vector3(1.04, 1.08, 1.04) if k % 2 else Vector3.ONE))
		_rekey(lean_clip, model, body, "scale", times, pant)
		var tilt := body.rotation + Vector3(0, 0, deg_to_rad(12))  # +Z tips the body toward -X
		_rekey(lean_clip, model, body, "rotation", [0.0, IDLE_LENGTH], [tilt, tilt])
		var hung := hp.rotation + Vector3(0.3, 0, 0)
		_rekey(lean_clip, model, hp, "rotation", [0.0, IDLE_LENGTH], [hung, hung])
		for arm: Node3D in body.get_children().filter(func(n): return n is Node3D and n.name.begins_with("ShoulderPivotL")):
			var brace := arm.rotation + Vector3(0, 0, -deg_to_rad(60))  # hand out to the -X side, propped
			_rekey(lean_clip, model, arm, "rotation", [0.0, IDLE_LENGTH], [brace, brace])
	var reach: Animation = idle.duplicate(true)  # right hand held out (taking or handing something)
	var sit_reach: Animation = sit.duplicate(true)
	var sit_phone: Animation = sit.duplicate(true)  # head down, both hands low in front
	for limb: Node3D in arms:
		var rest := limb.rotation
		var side := 1.0 if limb.name.contains("PivotL") else -1.0
		if side < 0:
			var out := rest + Vector3(-deg_to_rad(100), 0, 0)
			_rekey(reach, model, limb, "rotation", [0.0, IDLE_LENGTH], [out, out])
			_rekey(sit_reach, model, limb, "rotation", [0.0, IDLE_LENGTH], [out, out])
		var low := rest + Vector3(-deg_to_rad(55), side * deg_to_rad(30), 0)
		_rekey(sit_phone, model, limb, "rotation", [0.0, IDLE_LENGTH], [low, low])
	for hp: Node3D in heads:
		var down := hp.rotation + Vector3(0.45, 0, 0)
		_rekey(sit_phone, model, hp, "rotation", [0.0, IDLE_LENGTH], [down, down])
	var lib := AnimationLibrary.new()
	lib.add_animation(&"reach", reach)
	lib.add_animation(&"sit_reach", sit_reach)
	lib.add_animation(&"sit_phone", sit_phone)
	lib.add_animation(&"lean", lean_clip)
	lib.add_animation(&"idle", idle)
	lib.add_animation(&"sit", sit)
	lib.add_animation(&"clap", clap)
	lib.add_animation(&"walk", walk)
	var player := AnimationPlayer.new()
	player.name = "CharacterAnimation"
	model.add_child(player)  # root_node defaults to "..", i.e. the model
	player.add_animation_library(&"", lib)
	player.speed_scale = randf_range(0.85, 1.15)  # so a crowd does not breathe in sync
	player.play(&"idle")
	player.seek(randf() * IDLE_LENGTH, true)
	return player

## Switch between idle and walk with a short blend; repeated calls with the same state do nothing.
static func set_walking(player: AnimationPlayer, walking: bool) -> void:
	if player:
		player.play(&"walk" if walking else &"idle", BLEND)

## Replaces the keys of an existing track (clips duplicated from idle).
static func _rekey(anim: Animation, model: Node3D, node: Node3D, prop: String, times: Array, values: Array) -> void:
	var i := anim.find_track(NodePath(str(model.get_path_to(node)) + ":" + prop), Animation.TYPE_VALUE)
	while anim.track_get_key_count(i) > 0:
		anim.track_remove_key(i, 0)
	for k in times.size():
		anim.track_insert_key(i, times[k], values[k])

static func _clip(length: float) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	return a

static func _track(anim: Animation, model: Node3D, node: Node3D, prop: String, times: Array, values: Array) -> void:
	var i := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(i, NodePath(str(model.get_path_to(node)) + ":" + prop))
	anim.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
	for k in times.size():
		anim.track_insert_key(i, times[k], values[k])

## Sitting pose (legs forward). The caller lifts the model onto the seat; set_walking leaves it.
static func sit(player: AnimationPlayer) -> void:
	if player:
		player.play(&"sit", BLEND)

## Clapping in time (speed reset so a whole circle claps in sync). set_walking(false) stops it.
static func clap(player: AnimationPlayer) -> void:
	if player:
		player.speed_scale = 1.0
		player.play(&"clap", BLEND)

## Out of breath, leaning on something at the model's -X side. set_walking stops it.
static func lean(player: AnimationPlayer) -> void:
	if player:
		player.play(&"lean", BLEND)

## Any clip by name (the poses above); set_walking ends it.
static func pose(player: AnimationPlayer, clip: StringName) -> void:
	if player:
		player.play(clip, BLEND)
