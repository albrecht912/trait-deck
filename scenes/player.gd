class_name Player
extends CharacterBody3D

## ==========================================
## Player.gd
## WASD CharacterBody3D controller, camera-relative and clamped to the room's
## baked navmesh. E interacts with the nearest node in group "interactable".
## ==========================================

## ==========================================
## EXPORT PROPERTIES
## ==========================================

## Movement speed in metres per second.
@export var speed: float = 5.0

## Set to false by SessionManager (and popups) so the player can't move or interact.
var input_enabled := true

## The inventory is open (GameHUD): stand still. Separate from input_enabled, which the story switches.
var browsing := false

## How quickly velocity eases toward the input direction.
const ACCEL := 12.0

## Horizontal reach for interacting, in metres.
const INTERACT_RANGE := 1.6

## Idle/walk clips on the protagonist model (see CharacterAnimator).
var _anim: AnimationPlayer

## How fast the body turns to face its walking direction (higher = snappier).
const TURN_SPEED := 12.0

## Metres walked between footstep sounds.
const STEP_M := 1.8  # slower than the leg cycle on purpose: matching it (1.25) sounded hurried
var _step_dist := 0.0
var _step_sfx := AudioStreamPlayer.new()

var _focus: Node
var _toast_left := 0.0
var _toast_text := ""
var _prompt := Label.new()

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	_anim = CharacterAnimator.attach(self)
	_step_sfx.stream = load("res://sounds/sfx/footstep.wav")
	_step_sfx.volume_db = -16.0
	add_child(_step_sfx)
	var layer := CanvasLayer.new()
	layer.layer = 5
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -110.0
	_prompt.offset_bottom = -110.0
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.add_theme_font_size_override("font_size", 28)
	_prompt.add_theme_color_override("font_color", Palette.CREAM)
	_prompt.add_theme_color_override("font_outline_color", Palette.COCOA)
	_prompt.add_theme_constant_override("outline_size", 10)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.hide()
	layer.add_child(_prompt)
	add_child(layer)

## ==========================================
## PUBLIC API
## ==========================================

## Instantly relocates the player to a world-space position without any
## movement lag or residual velocity artifacts.
## Called by SessionManager after each room loads to snap the player to SpawnPoint.
func teleport_to_position(target_global_pos: Vector3) -> void:
	# Override position cleanly.
	global_position = target_global_pos

	# Halt all momentum so the player doesn't slide on arrival, and face the camera again.
	velocity = Vector3.ZERO
	rotation.y = 0.0
	CharacterAnimator.set_walking(_anim, false)

## Shows a short message in the prompt label (e.g. "Picked up X").
func show_toast(text: String) -> void:
	_toast_text = text
	_toast_left = 1.5

## ==========================================
## PHYSICS LOOP
## ==========================================

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward") if input_enabled and not browsing else Vector2.ZERO
	var dir := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var right := Vector3(cam.global_basis.x.x, 0.0, cam.global_basis.x.z).normalized()
		var fwd := Vector3(-cam.global_basis.z.x, 0.0, -cam.global_basis.z.z).normalized()
		dir = right * input.x - fwd * input.y
	velocity = velocity.lerp(dir * speed, clampf(ACCEL * delta, 0.0, 1.0))

	var old_pos := global_position
	var candidate := old_pos + velocity * delta
	var map := get_world_3d().navigation_map
	# Skip while input is locked (room swaps): the map then briefly holds the old room or nothing,
	# and an empty map returns the origin, which dropped the ICC player behind the seats.
	if input_enabled and NavigationServer3D.map_get_closest_point_owner(map, candidate).is_valid():
		# shortcut: closest-point clamping can snap between closely overlapping floors; upgrade to real colliders if rooms get multiple levels.
		# Props block because tools/bake_navmeshes.gd carves them out of each room's navmesh.
		candidate = NavigationServer3D.map_get_closest_point(map, candidate)
	global_position = Vector3(candidate.x, old_pos.y, candidate.z)

	# Horizontal velocity actually achieved; sliding along an edge keeps only what moved.
	var moved := (global_position - old_pos) / delta
	moved.y = 0.0
	velocity = moved

	# Face the walking direction (the model faces +Z) and play the walk cycle.
	var walking := moved.length() > 0.1
	if walking:
		rotation.y = lerp_angle(rotation.y, atan2(moved.x, moved.z), clampf(TURN_SPEED * delta, 0.0, 1.0))
	CharacterAnimator.set_walking(_anim, walking)

	_step_dist += moved.length() * delta
	if _step_dist >= STEP_M:
		_step_dist = 0.0
		_step_sfx.pitch_scale = randf_range(0.9, 1.1)  # vary each step so it doesn't sound looped
		_step_sfx.play()

	_update_focus()
	_toast_left -= delta
	if _toast_left > 0.0:
		_prompt.text = _toast_text
	elif _focus != null:
		_prompt.text = "[%s] " % InputDevice.accept_name() + _focus.interact_label()
	_prompt.visible = _toast_left > 0.0 or _focus != null

## ==========================================
## INTERACTION
## ==========================================

func _update_focus() -> void:
	if _focus != null and not is_instance_valid(_focus):
		_focus = null
	var best: Node = null
	if input_enabled and not browsing:
		var best_d := INTERACT_RANGE
		for n: Node3D in get_tree().get_nodes_in_group("interactable"):
			var off := n.global_position - global_position
			var d := Vector2(off.x, off.z).length()
			if d <= best_d and n.can_interact():
				best_d = d
				best = n
	if best == _focus:
		return
	if is_instance_valid(_focus):
		_focus.set_focused(false)
	_focus = best
	if _focus != null:
		_focus.set_focused(true)

func _unhandled_input(event: InputEvent) -> void:
	if input_enabled and is_instance_valid(_focus) and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_focus.interact(self)
