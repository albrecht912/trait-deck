class_name CardTutorial
extends Control

## Shows how to play a card, over the first hand of a playthrough. It follows what the player does:
## choose, place, then submit or cancel, in the words of the keyboard, mouse or controller, whichever was used last. It never blocks a click, and it never points at one
## particular card, which could sway a participant's first answer.

enum Step { HIDDEN, DRAG, DROP, SUBMIT }

const CARD_SIZE := Vector2(Hand.CARD_WIDTH, Hand.CARD_HEIGHT)
const CENTRE := Vector2(960, 540)  # AnswerUI/DropZone
const FROM := Vector2(960, 813)    # just above the fan, between the cards
const LOOP := 2.2                  # seconds for one pass of the ghost card
const YELLOW := Color("FFE14D")
const PULSE := 2.4                 # seconds for one slow pulse
const DIM := Color(0, 0, 0, 0.5)
const BACK: Texture2D = preload("res://assets/CardBack.svg")

var hand: Hand
var step := Step.HIDDEN

var _time := 0.0
var _pulse := 0.0
var _dim := ColorRect.new()  # behind the question and the cards, so those stay bright
var _hold := _tip("", Vector2(FROM.x - 50, 730), GROW_DIRECTION_BEGIN)
var _drag := _tip("", Vector2(CENTRE.x + 110, CENTRE.y), GROW_DIRECTION_END)
var _drop := _tip("Let go to place it", Vector2(CENTRE.x + 110, CENTRE.y), GROW_DIRECTION_END)
var _submit := _tip("", Vector2(CENTRE.x + 110, CENTRE.y), GROW_DIRECTION_END)

func _ready() -> void:
	name = "CardTutorial"
	theme = preload("res://game_theme.tres")
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	_dim.color = DIM
	_dim.modulate.a = 0.0
	_dim.mouse_filter = MOUSE_FILTER_IGNORE
	_dim.set_anchors_preset(PRESET_FULL_RECT)
	get_parent().add_child.call_deferred(_dim)
	get_parent().move_child.call_deferred(_dim, 0)
	tree_exiting.connect(_dim.queue_free)
	hand.card_answer_submitted.connect(func(_card: CardUI) -> void: queue_free())
	InputDevice.changed.connect(_show_step)
	_show_step()

func _process(delta: float) -> void:
	_time += delta
	_pulse += delta
	modulate.a = 0.775 + 0.225 * cos(_pulse * TAU / PULSE)  # 0.55 to 1: always readable
	_dim.modulate.a = move_toward(_dim.modulate.a, 0.0 if step == Step.HIDDEN else 1.0, delta * 2.5)
	var now := _read_step()
	if now != step:
		step = now
		_time = 0.0
		_show_step()
	queue_redraw()

func _read_step() -> Step:
	var now := Step.HIDDEN
	for card in hand.get_children():
		if not card is CardUI or card.is_queued_for_deletion():
			continue
		if card.mouse_filter == MOUSE_FILTER_IGNORE:  # still being dealt, or dissolving
			return Step.HIDDEN
		if card.drag_state == CardUI.DragState.PLACED:
			now = Step.SUBMIT
		elif card.drag_state == CardUI.DragState.DRAGGING:
			now = maxi(now, Step.DROP) as Step
		else:
			now = maxi(now, Step.DRAG) as Step
	return now

func _show_step() -> void:
	if InputDevice.current == InputDevice.MOUSE:
		_hold.text = "Click and hold any card"
		_drag.text = "Drag it here"
		_submit.text = "Left click the card to submit\nRight click to cancel"
	else:
		var with := "the left stick or D-pad" if InputDevice.current == InputDevice.PAD else "WASD or the arrow keys"
		_hold.text = "Choose a card with\n" + with
		_drag.text = "Press %s to place it here" % InputDevice.accept_name()
		_submit.text = "Press %s to submit\n%s to cancel" % [InputDevice.accept_name(), InputDevice.back_name()]
	_hold.visible = step == Step.DRAG
	_drag.visible = step == Step.DRAG
	_drop.visible = step == Step.DROP
	_submit.visible = step == Step.SUBMIT

func _draw() -> void:
	if step != Step.DRAG and step != Step.DROP:
		return
	var box := Rect2(CENTRE - CARD_SIZE * 0.5, CARD_SIZE).grow(10)
	draw_rect(box, Color(YELLOW, 0.25 if step == Step.DROP else 0.1))
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for i in 4:
		_dashes(corners[i], corners[(i + 1) % 4])
	if step == Step.DROP:
		return
	var tip := Vector2(CENTRE.x, box.end.y + 18)
	_dashes(FROM, tip + Vector2(0, 14))
	for side: float in [-1.0, 1.0]:
		for line: Array in [[Palette.ESPRESSO, 12.0], [YELLOW, 6.0]]:
			draw_line(tip, tip + Vector2(20 * side, 24), line[0], line[1], true)
	# A face-down card glides from the hand to the box, over and over.
	var t := fmod(_time, LOOP) / LOOP
	var at := (FROM + Vector2(0, 60)).lerp(CENTRE, smoothstep(0.1, 0.65, t))
	draw_texture_rect(BACK, Rect2(at - CARD_SIZE * 0.5, CARD_SIZE), false,
		Color(1, 1, 1, 0.75 * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.8, 1.0, t))))

## Yellow dashes with a dark edge.
func _dashes(a: Vector2, b: Vector2) -> void:
	draw_dashed_line(a, b, Palette.ESPRESSO, 9.0, 18.0)
	draw_dashed_line(a, b, YELLOW, 5.0, 18.0)

## A yellow label whose near edge sits at `at`, growing away from it.
func _tip(text: String, at: Vector2, grow: GrowDirection) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", YELLOW)
	label.add_theme_color_override("font_outline_color", Palette.ESPRESSO)
	label.add_theme_constant_override("outline_size", 12)
	label.position = at
	label.grow_horizontal = grow
	label.grow_vertical = GROW_DIRECTION_BOTH
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if grow == GROW_DIRECTION_BEGIN:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(label)
	return label
