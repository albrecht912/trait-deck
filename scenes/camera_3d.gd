extends Camera3D

## ==========================================
## Camera3D.gd
## Attached to the Camera3D node in MainScene.
## Receives room-specific camera configuration from SessionManager.
##   "Static":   sits at the room's configured position and rotation.
##   "Interior": Animal Crossing-style: high, narrow and tilted down, it follows the
##               player but keeps its view inside the room's floor bounds.
##   "Follow":   the room's rotation and height, custom_camera_position.z behind the player as they
##               walk up or down a long outdoor room.
## ==========================================

@export var smooth_speed: float = 5.0

## Interior view: degrees looking down, vertical field of view, distance from the player.
@export var interior_pitch: float = 52.0
@export var interior_fov: float = 32.0
## Distance range from the player; wider rooms use more of it so the side walls stay in view.
@export var interior_distance_min: float = 14.0
@export var interior_distance_max: float = 30.0

var active_mode: String = "Static"

# The world-space position this camera should converge toward.
var target_base_position: Vector3 = Vector3.ZERO

var _static_fov := fov
var _bounds := AABB()
var _wall_h := 3.0
var _dist := 14.0
var _behind := 0.0  # "Follow": metres behind the player
var _before_shot: Array = []
var _glide: Tween
@onready var _player: Node3D = get_node_or_null("../Player")

## Called by SessionManager immediately after a new room is loaded.
## Snaps the camera to the room's view so there's no visible slide-in.
## tight: frame just the bounds (a story step's "view"), allowing a closer camera than the room minimum.
func setup_camera_for_room(mode: String, room_pos: Vector3, room_rot: Vector3, bounds := AABB(), wall_h := 3.0, tight := false) -> void:
	active_mode = "Interior" if mode == "Interior" and bounds.has_volume() else "Follow" if mode == "Follow" else "Static"
	_bounds = bounds
	_wall_h = wall_h if wall_h > 0.0 else 3.0
	if active_mode == "Interior":
		_dist = clampf((bounds.size.x / 2.0 + 2.0) / tan(_half_hfov()), 0.0 if tight else interior_distance_min, interior_distance_max)
		fov = interior_fov
		rotation_degrees = Vector3(-interior_pitch, 0.0, 0.0)
		target_base_position = _interior_target()
	else:
		fov = _static_fov
		rotation_degrees = room_rot
		target_base_position = room_pos
		if active_mode == "Follow":
			_behind = room_pos.z
			target_base_position.z = _player.global_position.z + _behind
	global_position = target_base_position

## Hard cut to a close-up (also a step that opens in one, before the screen fades in). `roll` tilts the horizon.
func start_shot(pos: Vector3, look: Vector3, shot_fov := 45.0, roll := 0.0) -> void:
	_enter_shot(pos)
	global_position = pos
	quaternion = _facing(pos, look, roll)
	fov = shot_fov

func _enter_shot(pos: Vector3) -> void:
	if active_mode != "Shot":  # cutting from one close-up to another still returns to the room view
		_before_shot = [active_mode, target_base_position, quaternion, fov]
	active_mode = "Shot"  # holds target_base_position (only "Interior" recomputes it)
	target_base_position = pos
	if _glide:
		_glide.kill()

static func _facing(pos: Vector3, look: Vector3, roll: float) -> Quaternion:
	return (Basis.looking_at(look - pos) * Basis(Vector3.BACK, deg_to_rad(roll))).get_rotation_quaternion()

## A jolt, e.g. someone hitting the ground.
func shake(size := 0.06) -> void:
	var t := create_tween()
	for k in 8:
		var amp := size * (1.0 - k / 7.0)
		t.tween_property(self, "h_offset", amp * [1, -1][k % 2], 0.045)
		t.parallel().tween_property(self, "v_offset", amp * [0.6, -0.8, -0.3, 0.9][k % 4], 0.045)

## Cutscene close-up: glide to `pos` looking at `look`, narrower lens; release() goes back.
func shot(pos: Vector3, look: Vector3, shot_fov := 45.0, roll := 0.0) -> void:
	_enter_shot(pos)
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_glide.tween_property(self, "quaternion", _facing(pos, look, roll), 0.8)
	_glide.tween_property(self, "fov", shot_fov, 0.8)

## A slow drift from where the close-up is now, e.g. across two faces.
func pan(pos: Vector3, look: Vector3, seconds: float) -> void:
	if _glide:
		_glide.kill()
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_glide.tween_property(self, "target_base_position", pos, seconds)
	_glide.tween_property(self, "quaternion", _facing(pos, look, 0.0), seconds)

func release(cut := false) -> void:
	if active_mode != "Shot":
		return
	active_mode = _before_shot[0]
	target_base_position = _before_shot[1]
	if _glide:
		_glide.kill()
	if cut:
		global_position = target_base_position
		quaternion = _before_shot[2]
		fov = _before_shot[3]
		return
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_glide.tween_property(self, "quaternion", _before_shot[2], 0.8)
	_glide.tween_property(self, "fov", _before_shot[3], 0.8)

func _physics_process(delta: float) -> void:
	if active_mode == "Interior":
		target_base_position = _interior_target()
	elif active_mode == "Follow":
		target_base_position.z = _player.global_position.z + _behind
	global_position = global_position.lerp(target_base_position, smooth_speed * delta)

## Camera spot for the current player position. The look-at point is clamped so the frame
## stays on the room: sides on the side walls, top on the back wall, bottom at the front edge.
func _interior_target() -> Vector3:
	var focus := _bounds.get_center()
	if _player:
		focus = _player.global_position
	var p := deg_to_rad(interior_pitch)
	var half_v := deg_to_rad(interior_fov) / 2.0
	var up := _dist * sin(p)  # camera height above the focus
	var back := _dist * cos(p)  # camera distance behind the focus
	var half_w := _dist * tan(_half_hfov())
	focus.x = _clamp_or_centre(focus.x, _bounds.position.x + half_w, _bounds.end.x - half_w)
	var z_lo := _bounds.position.z - back + (up - _wall_h) / tan(p - half_v)
	var z_hi := _bounds.end.z - back + up / tan(p + half_v) + 1.5  # a strip of floor edge below the player
	focus.z = _clamp_or_centre(focus.z, z_lo, z_hi)
	return focus + Vector3(0.0, up, back)

func _half_hfov() -> float:
	return atan(tan(deg_to_rad(interior_fov) / 2.0) * _aspect())

func _aspect() -> float:
	var s := get_viewport().get_visible_rect().size
	return s.x / maxf(s.y, 1.0)

static func _clamp_or_centre(v: float, lo: float, hi: float) -> float:
	return (lo + hi) / 2.0 if lo > hi else clampf(v, lo, hi)
