extends Node
## Story "follow": added under a cast character so it walks beside the player, a little behind
## on their left, kept on the walkable area. Set `paused` to script it (a cutscene) instead.

const SIDE := Vector3(0.75, 0, -0.35)  # player space: +X is the left of a model facing +Z
const SPEED := 5.5  # a touch faster than the player, so it catches up after a turn

var player: Node3D
var paused := false
var _anim: AnimationPlayer

func _ready() -> void:
	_anim = get_parent().get_meta("anim")

func _physics_process(delta: float) -> void:
	var me := get_parent() as Node3D
	if paused or player == null:
		return
	var want := player.global_position + player.global_basis * SIDE
	want = NavigationServer3D.map_get_closest_point(me.get_world_3d().navigation_map, want)
	var off := Vector3(want.x - me.global_position.x, 0, want.z - me.global_position.z)
	if off.length() > 3.0:  # spawned or left far behind: just be there
		me.global_position = Vector3(want.x, me.global_position.y, want.z)
		off = Vector3.ZERO
	var walking := off.length() > 0.08
	if walking:
		me.global_position += off.normalized() * minf(off.length(), SPEED * delta)
		me.rotation.y = lerp_angle(me.rotation.y, atan2(off.x, off.z), clampf(12.0 * delta, 0.0, 1.0))
	else:
		me.rotation.y = lerp_angle(me.rotation.y, player.rotation.y, clampf(6.0 * delta, 0.0, 1.0))
	CharacterAnimator.set_walking(_anim, walking)
