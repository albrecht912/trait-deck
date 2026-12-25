class_name CardUI
extends Control

## ==========================================
## SIGNALS
## ==========================================

signal answer_submitted(which_card_ui: CardUI)
# Still emitted so Hand.gd can restore the card's slot on cancel.
signal reparent_requested(which_card_ui: CardUI)

## ==========================================
## DRAG STATE ENUM
## ==========================================

enum DragState { IDLE, DRAGGING, RELEASED, PLACED }

## ==========================================
## BFI-2 DATABASE TRACKING PROPERTIES
## ==========================================

var card_db_id: int = -1

# Original sibling index in Hand — used to restore slot order on cancel.
var hand_index: int = -1

# domain_id of this card's strongest trait: picks its corner colour.
var top_trait: int = 0

## ==========================================
## DRAG TRACKING
## ==========================================

var drag_state: DragState = DragState.IDLE

# World-space position of the card when the player first clicks it.
var original_global_position: Vector2 = Vector2.ZERO

# Resting place and angle in the fan, set by Hand.gd once the card is dealt.
var slot: Vector2 = Vector2.ZERO
var slot_rotation: float = 0.0

# Offset between the card's global_position and the cursor at the moment of click.
var _drag_offset: Vector2 = Vector2.ZERO

# Reference to the DropZone Area2D inside AnswerUI — set by Hand.gd after spawn.
var drop_zone: Area2D = null

## ==========================================
## TILT SHADER PARAMETERS
## ==========================================

var angle_x_max: float = deg_to_rad(15.0)
var angle_y_max: float = deg_to_rad(15.0)
var _tilt := Vector2.ZERO  # current x_rot, y_rot

## ==========================================
## SHADOW PARAMETERS
## ==========================================

var max_offset_shadow: float    = 20.0
var base_shadow_y_offset: float = 10.0

## ==========================================
## HOVER / ROTATION TWEEN HANDLES
## ==========================================

var tween_hover: Tween
var tween_lift: Tween
var tween_rot: Tween

## ==========================================
## NODE REFERENCES
## ==========================================

@onready var card_texture: TextureRect  = $CardBackground
@onready var card_shadow: TextureRect   = $Shadow

# The frame and the text are drawn together in Face, and CardBackground shows that picture,
# so the text tilts and dissolves with the card.
@onready var face: SubViewport          = $Face
@onready var click: AudioStreamPlayer = $Sounds/click
@onready var fizz: AudioStreamPlayer = $Sounds/fizz

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	# --- Isolate shader resources: each card gets its own material instance ---
	if card_texture.material:
		card_texture.material = card_texture.material.duplicate()
	if card_shadow.material:
		card_shadow.material = card_shadow.material.duplicate()


	$Face/Frame.texture = TraitFrame.card(top_trait)
	card_texture.texture = face.get_texture()
	drag_state = DragState.IDLE

## ==========================================
## PROCESS (shadow update every frame)
## ==========================================

func _process(delta: float) -> void:
	handle_shadow(delta)

## ==========================================
## SHADOW HANDLER
## ==========================================

## Dynamically repositions the Shadow TextureRect based on the card's screen
## position and current hover scale, simulating a perspective elevation effect.
func handle_shadow(_delta: float) -> void:
	var center: Vector2 = get_viewport_rect().size / 2.0
	var distance: float = global_position.x - center.x

	# Horizontal: shadow shifts away from the screen center proportionally.
	card_shadow.position.x = lerp(
		0.0,
		-sign(distance) * max_offset_shadow,
		abs(distance / center.x)
	)

	# Vertical: shadow drops further when the card is scaled up (hover/drag),
	# simulating the card lifting off the surface.
	var height_factor: float = (scale.x - 1.0) * 50.0
	card_shadow.position.y = base_shadow_y_offset + height_factor

## ==========================================
## INPUT HANDLING
## ==========================================

func _gui_input(event: InputEvent) -> void:
	# --- Handle click/drag/cancel inputs ---
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton

		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if drag_state == DragState.IDLE:
				_begin_drag()
			elif drag_state == DragState.PLACED:
				_confirm_answer()

		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			if drag_state == DragState.DRAGGING:
				_end_drag()

		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if drag_state == DragState.DRAGGING or drag_state == DragState.PLACED:
				_cancel_drag()
		
		click.play()

	# --- Tilt shader: skip when dragging or placed ---
	if drag_state == DragState.DRAGGING or drag_state == DragState.PLACED:
		return
	if not event is InputEventMouseMotion:
		return

	# --- Compute perspective tilt from local mouse position ---
	var mouse_pos: Vector2 = event.position  # already local to the card

	var lerp_val_x: float = remap(mouse_pos.x, 0.0, size.x, 0.0, 1.0)
	var lerp_val_y: float = remap(mouse_pos.y, 0.0, size.y, 0.0, 1.0)

	var rot_x: float = rad_to_deg(lerp_angle(-angle_x_max, angle_x_max, lerp_val_x))
	var rot_y: float = rad_to_deg(lerp_angle(angle_y_max, -angle_y_max, lerp_val_y))

	_set_tilt(rot_y, rot_x)

func _input(event: InputEvent) -> void:
	# Track mouse movement globally while dragging.
	if drag_state == DragState.DRAGGING and event is InputEventMouseMotion:
		global_position = get_global_mouse_position() + _drag_offset

		# Juice B: Velocity-driven wobble — card leans in the direction of mouse movement.
		var mouse_velocity: Vector2 = event.relative
		var target_wobble: float = clampf(mouse_velocity.x * 0.15, -25.0, 25.0)
		DampedOscillator.animate(self, "rotation_degrees", 200.0, 10.0, target_wobble, 1.0)

## ==========================================
## HOVER ANIMATIONS
## ==========================================

func _on_mouse_entered() -> void:
	if drag_state == DragState.DRAGGING or drag_state == DragState.PLACED:
		return

	if tween_hover and tween_hover.is_running():
		tween_hover.kill()

	z_index = 1  # in front of its neighbours in the fan
	tween_hover = create_tween()
	tween_hover.set_ease(Tween.EASE_OUT)
	tween_hover.set_trans(Tween.TRANS_ELASTIC)
	tween_hover.tween_property(self, "scale", Vector2(1.2, 1.2), 0.5)

func _on_mouse_exited() -> void:
	if drag_state == DragState.IDLE:
		z_index = 0
	_kill_hover_tweens()

	# --- Tilt back to flat, card and shadow together ---
	tween_rot = create_tween()
	tween_rot.set_ease(Tween.EASE_OUT)
	tween_rot.set_trans(Tween.TRANS_BACK)
	tween_rot.tween_method(func(t: Vector2): _set_tilt(t.x, t.y), _tilt, Vector2.ZERO, 0.5)

	# --- Reset card scale ---
	tween_hover = create_tween()
	tween_hover.set_ease(Tween.EASE_OUT)
	tween_hover.set_trans(Tween.TRANS_ELASTIC)
	tween_hover.tween_property(self, "scale", Vector2.ONE, 0.55)

## ==========================================
## KEYBOARD SELECTION (driven by Hand.gd)
## ==========================================

const LIFT := Vector2(-15, -76)  # up out of the fan, and left so the 1.2x card grows from its middle
const GLOW_MARGIN := 30.0
const GLOW_SHADER := preload("res://shaders/card_glow.gdshader")

var _glow: ColorRect

## Selected with the keys: the card rises out of the fan inside a glowing outline.
## The glow is the same on every card, so it says nothing about what the card scores.
func set_selected(on: bool) -> void:
	if on and _glow == null:
		_glow = ColorRect.new()
		_glow.name = "Glow"
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glow.position = -Vector2.ONE * GLOW_MARGIN
		_glow.size = size + Vector2.ONE * GLOW_MARGIN * 2.0
		_glow.material = ShaderMaterial.new()
		_glow.material.shader = GLOW_SHADER
		_glow.material.set_shader_parameter("card", size)
		_glow.material.set_shader_parameter("margin", GLOW_MARGIN)
		add_child(_glow)
	if _glow:
		_glow.visible = on
	if drag_state != DragState.IDLE:
		return
	if on:
		_on_mouse_entered()
	else:
		_on_mouse_exited()
	_kill_lift()
	tween_lift = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween_lift.tween_property(self, "position", slot + (LIFT if on else Vector2.ZERO), 0.18)
	tween_lift.tween_property(self, "rotation", 0.0 if on else slot_rotation, 0.18)

## Enter on a selected card: it glides to the middle, where the mouse would have dropped it.
func place_by_key() -> void:
	drag_state = DragState.RELEASED
	_kill_hover_tweens()
	_kill_lift()
	var from := global_position
	original_global_position = (get_parent() as Control).global_position + slot
	top_level = true
	global_position = from
	z_index = 1
	var zone: Vector2 = drop_zone.global_position if drop_zone else get_viewport_rect().size / 2.0
	tween_lift = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween_lift.tween_property(self, "global_position", zone - size / 2.0, 0.28)
	tween_lift.tween_property(self, "scale", Vector2.ONE, 0.28)
	tween_lift.tween_property(self, "rotation", 0.0, 0.28)
	tween_lift.chain().tween_callback(_place_card)

## Backspace on a placed card: it glides back into the fan, still selected (no bounce, it would fight the lift).
func return_by_key() -> void:
	var from := global_position
	_cancel_drag(false)
	global_position = from
	set_selected(true)

## ==========================================
## DRAG LIFECYCLE METHODS
## ==========================================

func _begin_drag() -> void:
	z_index = 1
	original_global_position = global_position
	_drag_offset = global_position - get_global_mouse_position()
	top_level = true
	global_position = get_global_mouse_position() + _drag_offset
	drag_state = DragState.DRAGGING
	_kill_hover_tweens()
	_kill_lift()
	scale = Vector2.ONE
	_set_tilt(0.0, 0.0)

	# Juice A: Squash-and-stretch pickup spring — card elastically pops up on lift.
	DampedOscillator.animate(self, "scale", 250.0, 12.0, 18.0, 1.15)

func _end_drag() -> void:
	drag_state = DragState.RELEASED
	if _is_over_drop_zone():
		_place_card()
	else:
		_cancel_drag()

func _place_card() -> void:
	drag_state = DragState.PLACED
	top_level = false

	if drop_zone:
		var zone_center: Vector2 = drop_zone.global_position
		global_position = zone_center - size / 2.0
	else:
		global_position = (get_viewport_rect().size / 2.0) - (size / 2.0)

	rotation = 0.0
	scale = Vector2.ONE
	_set_tilt(0.0, 0.0)

func _cancel_drag(bounce := true) -> void:
	z_index = 0
	top_level = false
	global_position = original_global_position
	drag_state = DragState.IDLE
	scale = Vector2.ONE

	# Juice C: Snap-back bounce — card settles into its slot with a rubber-band spring.
	if bounce:
		DampedOscillator.animate(self, "scale", 300.0, 8.0, 20.0, 1.0)
		DampedOscillator.animate(self, "rotation_degrees", 250.0, 9.0, 15.0, 0.0)

	reparent_requested.emit(self)

func _confirm_answer() -> void:
	# Dissolve plays FIRST — answer_submitted is emitted only at the very end
	# of the tween so SessionManager advances the level only after the card
	# has become completely invisible.
	animate_dissolve_and_free()
	fizz.play()

## ==========================================
## ASYNC DISSOLVE DESTRUCTION
## ==========================================

## Plays a shader dissolve animation, then emits answer_submitted and frees the node.
## The signal is deferred to the final tween callback so the level never advances
## before the burn-away completes visually.
func animate_dissolve_and_free() -> void:
	# Prevent any further mouse interaction during the dissolve.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Save screen coordinates BEFORE escaping the container layout so the card
	# stays exactly where it was placed when top_level recalculates its transform.
	var current_global_pos: Vector2 = global_position
	top_level = true
	global_position = current_global_pos

	# Guard: if the material doesn't support dissolve_value, emit and free immediately.
	if not (card_texture and card_texture.material):
		answer_submitted.emit(self)
		queue_free()
		return

	# Tween dissolve_value from 1.0 (fully visible) → 0.0 (fully dissolved).
	var tween_dissolve: Tween = create_tween()
	tween_dissolve.set_ease(Tween.EASE_IN)
	tween_dissolve.set_trans(Tween.TRANS_QUAD)
	tween_dissolve.tween_property(
		card_texture.material,
		"shader_parameter/dissolve_value",
		0.0,
		0.6
	)
	# Emit the answer signal and free the node only after the dissolve finishes.
	tween_dissolve.tween_callback(func() -> void:
		answer_submitted.emit(self)
		queue_free()
	)

## ==========================================
## DROP ZONE DETECTION
## ==========================================

func _is_over_drop_zone() -> bool:
	if drop_zone == null:
		return false

	var card_rect: Rect2 = Rect2(global_position, size)

	var shape_node: CollisionShape2D = drop_zone.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null:
		return false

	var zone_shape := shape_node.shape as RectangleShape2D
	if zone_shape == null:
		return false

	var zone_half: Vector2 = zone_shape.size / 2.0
	var zone_rect: Rect2   = Rect2(shape_node.global_position - zone_half, zone_shape.size)

	return card_rect.intersects(zone_rect)

## ==========================================
## TILT SHADER HELPERS
## ==========================================

func _set_tilt(x_rot: float, y_rot: float) -> void:
	_tilt = Vector2(x_rot, y_rot)
	if card_texture and card_texture.material:
		card_texture.material.set_shader_parameter("x_rot", x_rot)
		card_texture.material.set_shader_parameter("y_rot", y_rot)
	if card_shadow and card_shadow.material:
		card_shadow.material.set_shader_parameter("x_rot", x_rot)
		card_shadow.material.set_shader_parameter("y_rot", y_rot)

## ==========================================
## TWEEN CLEANUP HELPER
## ==========================================

func _kill_hover_tweens() -> void:
	if tween_hover and tween_hover.is_running():
		tween_hover.kill()
	if tween_rot and tween_rot.is_running():
		tween_rot.kill()

func _kill_lift() -> void:
	if tween_lift and tween_lift.is_running():
		tween_lift.kill()

## ==========================================
## DATABASE HELPER
## ==========================================

func set_dialogue_text(new_text: String) -> void:
	var label: Label = $Face/Frame/AnswerLabel
	label.text = new_text
	fit_text.call_deferred(label)

## Shrinks the font until long card text, and its longest word, fits the card face (the label clips otherwise).
static func fit_text(label: Label, largest: int = 0) -> void:
	if label.size.x <= 0.0:
		return
	label.remove_theme_font_size_override("font_size")
	var fs := largest if largest > 0 else label.get_theme_font_size("font_size")
	label.add_theme_font_size_override("font_size", fs)
	while fs > 11 and (label.get_line_count() > label.get_visible_line_count() or _longest_word(label, fs) > label.size.x):
		fs -= 1
		label.add_theme_font_size_override("font_size", fs)

static func _longest_word(label: Label, font_size: int) -> float:
	var widest := 0.0
	for word in label.text.split(" "):
		widest = maxf(widest, label.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest
