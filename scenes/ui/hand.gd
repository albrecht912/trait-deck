class_name Hand
extends Control

signal card_answer_submitted(card: CardUI)

## ==========================================
## EXPORT PARAMETERS (set in Inspector)
## ==========================================

@export var hand_curve: Curve
@export var rotation_curve: Curve
@export var max_rotation_degrees: float = 5.0
@export var x_separation: float = 10.0
@export var y_min: float = 0.0
@export var y_max: float = -15.0
@onready var swipe: AudioStreamPlayer = $"../../Sounds/swipe"
@onready var swoosh: AudioStreamPlayer = $"../../Sounds/swoosh"

## ==========================================
## CONSTANTS
## ==========================================

const CARD_SCENE: PackedScene = preload("res://scenes/card_ui/card_ui.tscn")

# The screen-space origin of AnswerUI/CardDrawpile (bottom-left corner).
const PILE_POSITION: Vector2 = Vector2(49.0, 778.0)
const PILE_HIDDEN_X: float = -170.0  # just off the left edge

# Fixed card footprint — must match CardUI custom_minimum_size.
const CARD_WIDTH: float  = 150.0
const CARD_HEIGHT: float = 210.0

# Stagger delay between each card leaving the pile.
const DEAL_STAGGER: float = 0.075

# Base delay before the first card starts moving.
const DEAL_BASE_DELAY: float = 0.3

# Duration of each card's flight tween.
const DEAL_DURATION: float = 0.45

# L9: a bag card's item lifts out of the inventory, rises to mid-screen, sparkles, then becomes its card.
const BAG_CARD_TEX: Texture2D = preload("res://assets/ui/card_inventory.svg")
const BAG_CARD_SIZE: Vector2 = Vector2(96, 134)  # GameHUD.CARD_SIZE
const BAG_LIFT: float = 0.18     # small pull up out of the deck
const BAG_RISE: float = 0.45     # glide to the middle of the screen
const BAG_HOLD: float = 0.5      # sparkle at the middle
const BAG_GAP: float = 0.35      # between two bag cards

## ==========================================
## NODE REFERENCES
## ==========================================

@onready var pile: Control = $"../CardDrawpile"

## The card chosen with the keys, if any. Nothing is chosen until the player presses a direction,
## so no card is suggested and pressing Enter through the dialogue can't play one.
var selected: CardUI
var _answered := true
@onready var drop_zone: Area2D = get_parent().get_node_or_null("DropZone") as Area2D

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	update_fan_layout()

## ==========================================
## HAND POPULATION — staggered deal animation
## ==========================================

## `bag_from` maps an item id to where its inventory card sits on screen (GameHUD.lend_items);
## cards that need one of those items arrive from the bag instead of the pile.
func populate_hand_with_choices(cards_data_array: Array, bag_from: Dictionary = {}) -> void:
	selected = null
	_answered = false
	# 1. Flush leftover cards from the previous question.
	for child in get_children():
		child.queue_free()

	var total_cards: int = cards_data_array.size()
	if total_cards == 0:
		print("[TraitDeck] Warning: populate_hand_with_choices called with empty array.")
		return

	# The pile arrives just before the first card leaves it.
	pile.position.x = PILE_HIDDEN_X
	_slide_pile(PILE_POSITION.x, Tween.EASE_OUT)

	# 2. Pre-calculate the fan layout targets for every slot so we can feed
	#    them into the deal tweens without running the layout loop twice.
	var fan_targets: Array = _compute_fan_targets(total_cards)

	# 3. Instantiate, configure, and deal each card with a staggered tween.
	var bag_delay: float = DEAL_BASE_DELAY + total_cards * DEAL_STAGGER + DEAL_DURATION
	for i in range(total_cards):
		var data_packet: Dictionary = cards_data_array[i]

		var card: CardUI = CARD_SCENE.instantiate() as CardUI

		# Bind database fields.
		card.card_db_id   = data_packet["card_id"]
		card.top_trait = data_packet.get("top_trait", 0)
		card.set_dialogue_text(data_packet["dialogue_text"])
		card.drop_zone  = drop_zone
		card.hand_index = i

		# Connect signals before adding to tree.
		card.reparent_requested.connect(_on_card_reparent_requested)
		card.answer_submitted.connect(_on_card_answer_submitted)

		# Add to Hand so it is part of the scene tree.
		add_child(card)
		swoosh.play()

		# --- Initial state: card sits at the pile, invisible (scale zero) ---
		# top_level = true frees it from the Hand container's layout so we can
		# drive global_position directly during the flight animation.
		card.top_level        = true
		card.global_position  = PILE_POSITION
		card.rotation         = 0.0
		card.scale            = Vector2.ZERO
		# Block input until the deal animation finishes.
		card.mouse_filter     = Control.MOUSE_FILTER_IGNORE

		# Retrieve the pre-calculated fan slot for this index.
		var target: Dictionary = fan_targets[i]
		var final_pos: Vector2 = target["position"]      # local position inside Hand
		var rot_rad: float     = target["rotation_rad"]  # target rotation in radians

		# Convert the local fan position to global so we can tween global_position.
		var final_global_pos: Vector2 = global_position + final_pos

		var item = data_packet.get("requires_item")
		if item != null and bag_from.has(item):
			_deal_from_bag(card, item, bag_from[item], bag_delay, final_global_pos, final_pos, rot_rad)
			bag_delay += BAG_LIFT + BAG_RISE + BAG_HOLD + DEAL_DURATION + BAG_GAP
			continue

		# --- Build the parallel deal tween ---
		var deal_tween: Tween = card.create_tween()
		deal_tween.set_parallel(true)
		deal_tween.set_ease(Tween.EASE_IN_OUT)
		deal_tween.set_trans(Tween.TRANS_CUBIC)

		var delay: float = DEAL_BASE_DELAY + (float(i) * DEAL_STAGGER)

		# Fly from pile to fan slot.
		deal_tween.tween_property(card, "global_position", final_global_pos, DEAL_DURATION)\
			.set_delay(delay)
			
		# Rotate from flat to fan angle.
		deal_tween.tween_property(card, "rotation", rot_rad, DEAL_DURATION)\
			.set_delay(delay)

		# Scale up from zero to full size.
		deal_tween.tween_property(card, "scale", Vector2.ONE, DEAL_DURATION)\
			.set_delay(delay)

		# --- Post-animation cleanup (fires after the last property finishes) ---
		# Switch to sequential so the callback runs after all parallel tweens complete.
		deal_tween.set_parallel(false)
		deal_tween.tween_callback(_settle.bind(card, final_pos, rot_rad))

## Sends the pile back off the left edge once an answer is in.
func hide_pile() -> void:
	_slide_pile(PILE_HIDDEN_X, Tween.EASE_IN)

func _slide_pile(x: float, easing: Tween.EaseType) -> void:
	pile.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(easing).tween_property(pile, "position:x", x, DEAL_BASE_DELAY)

## Hands a dealt card back to the fan layout and makes it playable.
func _settle(card: CardUI, final_pos: Vector2, rot_rad: float) -> void:
	# Re-attach to the Hand container layout.
	card.top_level = false
	# Snap local position to the exact fan slot so the layout is pixel-perfect.
	card.position  = final_pos
	card.rotation  = rot_rad
	card.slot          = final_pos
	card.slot_rotation = rot_rad
	card.scale     = Vector2.ONE
	card.pivot_offset = Vector2.ZERO
	# Mark the card as ready for interaction.
	card.drag_state            = CardUI.DragState.IDLE
	card.original_global_position = card.global_position
	card.mouse_filter          = Control.MOUSE_FILTER_STOP
	swipe.play()

## L9: the item's inventory card lifts out of the bag, rises to the middle of the screen and
## sparkles, then the answer card grows out of it and flies to its fan slot.
func _deal_from_bag(card: CardUI, item: String, from: Vector2, delay: float,
		final_global_pos: Vector2, final_pos: Vector2, rot_rad: float) -> void:
	var centre: Vector2 = get_viewport_rect().size * Vector2(0.5, 0.42)
	var ghost := TextureRect.new()
	ghost.name = "BagGhost"
	ghost.texture = BAG_CARD_TEX
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.size = BAG_CARD_SIZE
	ghost.pivot_offset = BAG_CARD_SIZE * 0.5
	var path := "res://assets/ui/icons/%s.svg" % item
	if ResourceLoader.exists(path):
		var icon := TextureRect.new()
		icon.texture = load(path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(12, 31)
		icon.size = Vector2(72, 72)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.add_child(icon)
	add_child(ghost)
	ghost.top_level = true
	ghost.z_index = 20
	ghost.global_position = from - BAG_CARD_SIZE * 0.5

	var half := Vector2(CARD_WIDTH, CARD_HEIGHT) * 0.5
	card.pivot_offset = half
	card.global_position = centre - half
	card.z_index = 21

	var g := ghost.create_tween()
	g.tween_interval(delay)
	g.tween_callback(swoosh.play)
	g.tween_property(ghost, "global_position:y", ghost.global_position.y - 36.0, BAG_LIFT)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	g.set_parallel(true)
	g.tween_property(ghost, "global_position", centre - BAG_CARD_SIZE * 0.5, BAG_RISE)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(BAG_LIFT)
	g.tween_property(ghost, "scale", Vector2(1.5, 1.5), BAG_RISE).set_delay(BAG_LIFT)
	g.set_parallel(false)
	g.tween_callback(func(): _sparkle(centre))
	g.tween_property(ghost, "rotation", deg_to_rad(6.0), BAG_HOLD * 0.5).set_trans(Tween.TRANS_SINE)
	g.tween_property(ghost, "rotation", 0.0, BAG_HOLD * 0.5).set_trans(Tween.TRANS_SINE)
	g.set_parallel(true)
	g.tween_property(ghost, "scale", Vector2(0.2, 0.2), 0.18)
	g.tween_property(ghost, "modulate:a", 0.0, 0.18)
	g.set_parallel(false)
	g.tween_callback(ghost.queue_free)

	var t := card.create_tween()
	t.tween_interval(delay + BAG_LIFT + BAG_RISE + BAG_HOLD)
	t.tween_property(card, "scale", Vector2(1.15, 1.15), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.set_parallel(true)
	t.tween_property(card, "global_position", final_global_pos, DEAL_DURATION)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT).set_delay(0.16)
	t.tween_property(card, "rotation", rot_rad, DEAL_DURATION).set_delay(0.16)
	t.tween_property(card, "scale", Vector2.ONE, DEAL_DURATION).set_delay(0.16)
	t.set_parallel(false)
	t.tween_callback(func():
		card.z_index = 0
		_settle(card, final_pos, rot_rad))

## A one-shot burst of soft gold sparks plus a few twinkling stars at `at` (screen space).
func _sparkle(at: Vector2) -> void:
	var dot := GradientTexture2D.new()
	dot.width = 16
	dot.height = 16
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.gradient = Gradient.new()
	dot.gradient.set_color(0, Color(1, 1, 1, 1))
	dot.gradient.set_color(1, Color(1, 1, 1, 0))
	var p := CPUParticles2D.new()
	p.name = "Sparkle"
	p.texture = dot
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 36
	p.lifetime = 0.8
	p.spread = 180.0
	p.gravity = Vector2(0, 160)
	p.initial_velocity_min = 140.0
	p.initial_velocity_max = 320.0
	p.damping_min = 120.0
	p.damping_max = 200.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	p.color = Color(1.0, 0.86, 0.45)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	add_child(p)
	p.top_level = true
	p.z_index = 22
	p.global_position = at
	p.emitting = true
	for k in 5:
		var star := Label.new()
		star.text = "✦"
		star.add_theme_font_size_override("font_size", 30 + k % 2 * 14)
		star.add_theme_color_override("font_color", Color(1.0, 0.93, 0.6))
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(star)
		star.top_level = true
		star.z_index = 22
		var ang := TAU * k / 5.0 + 0.4
		star.global_position = at + Vector2(cos(ang), sin(ang)) * 95.0 - Vector2(12, 22)
		star.pivot_offset = Vector2(12, 22)
		star.scale = Vector2.ZERO
		var st := star.create_tween()
		st.tween_interval(k * 0.05)
		st.tween_property(star, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		st.tween_property(star, "scale", Vector2.ZERO, 0.3).set_delay(0.12)
		st.tween_callback(star.queue_free)
	get_tree().create_timer(p.lifetime + 0.2).timeout.connect(p.queue_free)

## ==========================================
## KEYBOARD: directions choose, Enter / Space places then submits, Backspace puts it back
## ==========================================

func _unhandled_input(event: InputEvent) -> void:
	var step := KeyNav.direction(event)  # asked first, so a stick held since before the cards isn't a new push
	if _answered or not is_visible_in_tree():
		return
	var cards: Array = get_children().filter(func(c: Node) -> bool: return c is CardUI and not c.is_queued_for_deletion())
	if cards.is_empty() or cards.any(_is_busy):
		return
	var placed: Array = cards.filter(func(c: CardUI) -> bool: return c.drag_state == CardUI.DragState.PLACED)
	if not placed.is_empty():
		if event.is_action_pressed("ui_accept"):
			placed[0].click.play()
			placed[0]._confirm_answer()
		elif event.is_action_pressed("back"):
			placed[0].click.play()
			selected = placed[0]
			selected.return_by_key()
		elif step == 0:
			return
	elif step != 0:
		var at := cards.find(selected)
		_select(cards[wrapi(at + step, 0, cards.size()) if at >= 0 else (0 if step > 0 else -1)])
		swipe.play()
	elif event.is_action_pressed("ui_accept") and is_instance_valid(selected):
		selected.place_by_key()
		swoosh.play()
	else:
		return
	get_viewport().set_input_as_handled()

## Still being dealt, on its way to the middle, held by the mouse, or dissolving.
func _is_busy(card: CardUI) -> bool:
	return card.mouse_filter == MOUSE_FILTER_IGNORE or card.drag_state in [CardUI.DragState.DRAGGING, CardUI.DragState.RELEASED]

func _input(event: InputEvent) -> void:
	# Reaching for the mouse drops the key selection, so two cards never look chosen.
	if event is InputEventMouseMotion and event.relative.length() > 4.0 and is_instance_valid(selected):
		_select(null)

func _select(card: CardUI) -> void:
	if is_instance_valid(selected) and selected != card:
		selected.set_selected(false)
	selected = card
	if card:
		for other in get_children():
			if other is CardUI and other != card and other.drag_state == CardUI.DragState.IDLE and other.scale != Vector2.ONE:
				other._on_mouse_exited()  # the pointer may be resting on it
		card.set_selected(true)

## ==========================================
## FAN LAYOUT CALCULATION (returns target dicts)
## ==========================================

## Computes the local position and rotation for each card slot in the fan.
## Returns an Array of Dictionaries: [{position: Vector2, rotation_rad: float}, ...]
func _compute_fan_targets(num_cards: int) -> Array:
	var targets: Array = []

	if num_cards == 0:
		return targets

	# Single-card edge case: centre it flat.
	if num_cards == 1:
		targets.append({
			"position":     Vector2((custom_minimum_size.x - CARD_WIDTH) / 2.0, y_min),
			"rotation_rad": 0.0
		})
		return targets

	# Multi-card fan layout.
	var total_width: float = (CARD_WIDTH * float(num_cards)) + (x_separation * float(num_cards - 1))
	var final_x_sep: float = x_separation

	if total_width > custom_minimum_size.x:
		final_x_sep = (custom_minimum_size.x - (CARD_WIDTH * float(num_cards))) / float(num_cards - 1)
		total_width  = custom_minimum_size.x

	var x_offset: float = (custom_minimum_size.x - total_width) / 2.0

	for i in range(num_cards):
		var ratio: float = float(i) / float(num_cards - 1)

		var y_curve_value: float = hand_curve.sample(ratio)
		var r_curve_value: float = rotation_curve.sample(ratio)

		var final_x: float = x_offset + (float(i) * (CARD_WIDTH + final_x_sep))
		var final_y: float = y_min + (y_curve_value * y_max)
		var rot_deg: float = r_curve_value * max_rotation_degrees

		targets.append({
			"position":     Vector2(final_x, final_y),
			"rotation_rad": deg_to_rad(rot_deg)
		})

	return targets

## ==========================================
## SIGNAL HANDLERS
## ==========================================

func _on_card_reparent_requested(child: CardUI) -> void:
	if child.hand_index >= 0 and child.get_parent() == self:
		move_child(child, child.hand_index)

	child.pivot_offset = Vector2.ZERO
	child.rotation     = 0.0

	update_fan_layout()

func _on_card_answer_submitted(card: CardUI) -> void:
	_answered = true
	card_answer_submitted.emit(card)

## ==========================================
## CARD FANNING LAYOUT (live update for IDLE cards)
## ==========================================

func update_fan_layout() -> void:
	var active_cards: Array = []
	for child in get_children():
		if child is CardUI and not child.is_queued_for_deletion():
			var c := child as CardUI
			if c.drag_state == CardUI.DragState.IDLE:
				active_cards.append(c)

	var num_cards: int = active_cards.size()
	if num_cards == 0:
		return

	var fan_targets: Array = _compute_fan_targets(num_cards)
	for i in range(num_cards):
		var card: CardUI = active_cards[i] as CardUI
		if not card:
			continue

		var target: Dictionary = fan_targets[i]
		card.position = target["position"]
		card.rotation = target["rotation_rad"]
