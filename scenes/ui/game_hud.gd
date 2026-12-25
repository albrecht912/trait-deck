extends CanvasLayer
class_name GameHUD

## Cozy HUD: clock/chapter/objective card (top-left), typed monologue bubble beside a
## pixelated live portrait of the player (top-right), and the held-item deck
## (bottom-right) that fans upward on hover, or with the inventory button, with a name/description bubble.

const INK := Palette.COCOA
const CREAM := Palette.CREAM
const ACCENT := Palette.COCOA  ## day pill and item-count badge
const SHADOW := Color(Palette.ESPRESSO, 0.2)
const CARD_TEX := preload("res://assets/ui/card_inventory.svg")
const CARD_SIZE := Vector2(96, 134)
const TYPE_CPS := 45.0      ## monologue characters revealed per second
const HEAD_HEIGHT := 1.05   ## metres above the player's origin the portrait aims at (head centre)
const FAN_TOP := 220.0      ## the fan stops below the portrait (screen y)

@onready var _clock_card: PanelContainer = %ClockCard
@onready var _time: Label = %Time
@onready var _day: Label = %Day
@onready var _date: Label = %Date
@onready var _chapter: Label = %Chapter
@onready var _objective: Label = %Objective
@onready var _mono: PanelContainer = %Monologue
@onready var _mono_text: Label = %MonologueText
@onready var _portrait_cam: Camera3D = %PortraitCam
@onready var _deck: Control = %Deck
@onready var _count: PanelContainer = %Count
@onready var _bubble: PanelContainer = %Bubble
@onready var _bubble_name: Label = %BubbleName
@onready var _bubble_desc: Label = %BubbleDesc

## Render layer only the player's meshes join, so the portrait shows nothing else.
const PORTRAIT_LAYER := 20

## Set by SessionManager; the portrait camera follows this node's head.
var player: Node3D:
	set(p):
		player = p
		for v in p.find_children("*", "VisualInstance3D", true, false):
			v.set_layer_mask_value(PORTRAIT_LAYER, true)

## Set by SessionManager; holds the answer cards while the player is choosing.
var hand: Node

var _cards: Array[Control] = []
var _ids: Array[String] = []
## Items whose card is out in the answer hand (L9); hidden from the deck until it comes back.
var _lent: Array = []
var _expanded := false
var _hovered := -1
var _by_key := false  ## opened with the inventory button, not by hovering
var _use_mouse := true  ## false after the button was used, so a parked pointer doesn't reopen the fan
var _key_badge := PanelContainer.new()
var _key_label := Label.new()
var _mono_tween: Tween
var _fan_tween: Tween
var _mono_tail := Polygon2D.new()
var _bubble_tail := Polygon2D.new()

static func _box(color: Color, radius: int, margin: Vector2, shadow := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin.x
	sb.content_margin_right = margin.x
	sb.content_margin_top = margin.y
	sb.content_margin_bottom = margin.y
	sb.anti_aliasing = true
	if shadow:
		sb.shadow_color = SHADOW
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 5)
	return sb

func _ready() -> void:
	_clock_card.add_theme_stylebox_override("panel", _box(CREAM, 30, Vector2(28, 20)))
	%DayPill.add_theme_stylebox_override("panel", _box(ACCENT, 20, Vector2(14, 2), false))
	_mono.add_theme_stylebox_override("panel", _box(CREAM, 34, Vector2(24, 20)))
	var frame := _box(CREAM, 32, Vector2(10, 10))
	%Portrait.add_theme_stylebox_override("panel", frame)
	_bubble.add_theme_stylebox_override("panel", _box(CREAM, 26, Vector2(20, 16)))
	_count.add_theme_stylebox_override("panel", _box(ACCENT, 19, Vector2(6, 2), false))
	# Speech tails: the monologue points right at the portrait, the item bubble right at its card.
	for tail: Polygon2D in [_mono_tail, _bubble_tail]:
		tail.polygon = PackedVector2Array([Vector2(-2, -14), Vector2(22, 0), Vector2(-2, 14)])
		tail.color = CREAM
	_mono.add_child(_mono_tail)
	_bubble.add_child(_bubble_tail)
	_key_badge.add_theme_stylebox_override("panel", _box(ACCENT, 16, Vector2(12, 1), false))
	_key_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_badge.z_index = 20
	_key_label.add_theme_color_override("font_color", CREAM)
	_key_label.add_theme_font_size_override("font_size", 18)
	_key_badge.add_child(_key_label)
	_deck.add_child(_key_badge)
	InputDevice.changed.connect(_name_button)
	_name_button()
	InventoryManager.items_changed.connect(_rebuild_deck)
	InventoryManager.item_added.connect(func(id): say("Found: %s." % InventoryManager.ITEMS[id]))
	_rebuild_deck()

## Updates the top-left card. Empty strings leave that line unchanged.
func set_status(time: String, day: String, date: String, chapter: String, objective: String) -> void:
	for pair in [[_time, time], [_day, day], [_date, date], [_chapter, chapter], [_objective, objective]]:
		if pair[1] != "":
			pair[0].text = pair[1]

## Types `text` into the monologue bubble, holds it, then fades it out.
func say(text: String, hold := 3.5) -> void:
	if _mono_tween:
		_mono_tween.kill()
	_mono_text.text = text
	_mono_text.visible_characters = 0
	_mono.modulate.a = 1.0
	_mono.show()
	_mono_tween = create_tween()
	_mono_tween.tween_property(_mono_text, "visible_characters", text.length(), text.length() / TYPE_CPS)
	_mono_tween.tween_interval(hold)
	_mono_tween.tween_property(_mono, "modulate:a", 0.0, 0.4)
	_mono_tween.tween_callback(_mono.hide)

## The button that opens the inventory, on a small tag at the foot of the deck.
func _name_button() -> void:
	_key_label.text = InputDevice.inventory_name()
	_key_badge.reset_size()
	_key_badge.position = Vector2((CARD_SIZE.x - _key_badge.size.x) * 0.5, CARD_SIZE.y - 14.0)

func _input(event: InputEvent) -> void:
	var step := KeyNav.direction(event)  # asked first, so a stick held from walking isn't a new push
	if event is InputEventMouseMotion:
		_use_mouse = _use_mouse or event.relative.length() > 4.0
		if _use_mouse and _by_key:
			_open_by_key(false)
	elif event.is_action_pressed("inventory"):
		if _by_key:
			_open_by_key(false)
		elif _can_browse():
			if not _cards.is_empty():
				_open_by_key(true)
			elif player != null and player.input_enabled:
				player.show_toast("No items yet")
			else:
				return
		else:
			return
		get_viewport().set_input_as_handled()
	elif _by_key:
		# The fan rises from the top of the stack, so up is towards the first card.
		if step != 0:
			_hovered = clampi(_hovered + step, 0, _cards.size() - 1)
			_layout(true)
		elif event.is_action_pressed("back") or event.is_action_pressed("pause") or event.is_action_pressed("interact"):
			_open_by_key(false)
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()  # nothing behind the inventory reacts

## Only while walking or choosing a card, never over a quiz, popup or cutscene.
func _can_browse() -> bool:
	return visible and get_viewport().gui_get_focus_owner() == null \
		and (player == null or player.input_enabled or (hand != null and hand.get_child_count() > 0))

func _open_by_key(on: bool) -> void:
	_by_key = on
	_use_mouse = _use_mouse and not on
	_expanded = on
	_hovered = _cards.size() - 1 if on else -1
	if player != null:
		player.browsing = on
	_layout(true)
	_update_bubble()

func _process(_delta: float) -> void:
	_follow_player()
	_mono_tail.position = Vector2(_mono.size.x - 2, 48)
	if _by_key and not _can_browse():
		_open_by_key(false)
	if _cards.is_empty():
		return
	if not _use_mouse:
		_update_bubble()
		return
	var mouse := _deck.get_global_mouse_position()
	var hovered := -1
	# Front-most first: the hovered card (raised), then from the top of the stack down.
	var order: Array[int] = []
	if _hovered >= 0:
		order.append(_hovered)
	for i in range(_cards.size() - 1, -1, -1):
		if i != _hovered:
			order.append(i)
	var over_deck := Rect2(_deck.global_position, CARD_SIZE).grow(8).has_point(mouse)
	if _expanded or over_deck:
		for i in order:
			if _cards[i].get_global_rect().grow(6).has_point(mouse):
				hovered = i
				break
	var expanded := over_deck or hovered >= 0
	if expanded != _expanded or hovered != _hovered:
		_expanded = expanded
		_hovered = hovered
		_layout(true)
	_update_bubble()

func _follow_player() -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var head := player.global_position + Vector3.UP * HEAD_HEIGHT
	var fwd := player.global_basis.z  # the model faces +Z (see Player rotation)
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
	_portrait_cam.global_position = head + fwd * 2.3 + Vector3.UP * 0.1
	_portrait_cam.look_at(head, Vector3.UP)

func _rebuild_deck() -> void:
	var shown: Array[String] = []
	shown.assign(InventoryManager.items.filter(func(id): return not _lent.has(id)))
	if _ids == shown:
		return
	if _by_key:
		_open_by_key(false)
	_ids = shown
	for c in _cards:
		c.queue_free()
	_cards.clear()
	for id in _ids:
		_cards.append(_make_card(id))
	_hovered = -1
	_bubble.hide()
	_deck.visible = not _cards.is_empty()
	_count.get_child(0).text = str(_cards.size())
	_layout(false)

func _make_card(id: String) -> Control:
	var card := TextureRect.new()
	card.texture = CARD_TEX
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.size = CARD_SIZE
	card.pivot_offset = CARD_SIZE * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	var path := "res://assets/ui/icons/%s.svg" % id
	if ResourceLoader.exists(path):
		icon.texture = load(path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(12, 31)
	icon.size = Vector2(72, 72)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	_deck.add_child(card)
	_deck.move_child(_count, -1)
	_deck.move_child(_key_badge, -1)
	return card

## Takes these items' cards out of the deck (they're flying to the answer hand) and returns where
## each one was on screen: {item_id: global centre}. Call with [] to put everything back.
func lend_items(ids: Array) -> Dictionary:
	var from := {}
	for id in ids:
		var i := _ids.find(id)
		from[id] = _cards[i].get_global_rect().get_center() if i >= 0 and _deck.visible \
			else _deck.global_position + CARD_SIZE * 0.5
	_lent = ids.duplicate()
	_rebuild_deck()
	return from

## Collapsed: a tidy stack. Expanded: an arc rising toward the portrait, top of the stack lowest.
func _layout(animate: bool) -> void:
	var n := _cards.size()
	var step := 0.0
	if n > 1:
		var span := _deck.global_position.y - FAN_TOP
		step = minf(CARD_SIZE.y * 0.92, span / (n - 1))
	if _fan_tween:
		_fan_tween.kill()
	if animate:
		_fan_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in n:
		var card := _cards[i]
		var depth := n - 1 - i  # 0 = top of the stack
		var pos: Vector2
		var rot: float
		var scl := Vector2.ONE
		if _expanded and n > 1:
			var t := float(depth) / (n - 1)
			pos = Vector2(-sin(t * PI) * 34.0, -depth * step)
			rot = deg_to_rad(lerpf(3.0, -5.0, t))
		else:
			var k := mini(depth, 3)
			pos = Vector2(-k * 5.0, -k * 5.0)
			rot = deg_to_rad([0.0, -4.0, 3.0, -2.0][k])
		if i == _hovered:
			pos.x -= 26.0
			rot = 0.0
			scl = Vector2(1.12, 1.12)
		card.z_index = 10 if i == _hovered else 0
		if animate:
			_fan_tween.tween_property(card, "position", pos, 0.22)
			_fan_tween.tween_property(card, "rotation", rot, 0.22)
			_fan_tween.tween_property(card, "scale", scl, 0.18)
		else:
			card.position = pos
			card.rotation = rot
			card.scale = scl
	_count.visible = n > 1 and not _expanded

func _update_bubble() -> void:
	if _hovered < 0:
		_bubble.hide()
		return
	var id := _ids[_hovered]
	if _bubble_name.text != InventoryManager.ITEMS[id] or not _bubble.visible:
		_bubble_name.text = InventoryManager.ITEMS[id]
		_bubble_desc.text = InventoryManager.DESCRIPTIONS.get(id, "")
		_bubble.reset_size()
		_bubble.show()
	var card := _cards[_hovered].get_global_rect()
	var screen := get_viewport().get_visible_rect().size
	var y := clampf(card.get_center().y - _bubble.size.y * 0.5, 16.0, screen.y - _bubble.size.y - 16.0)
	_bubble.position = Vector2(card.position.x - _bubble.size.x - 22.0, y)
	_bubble_tail.position = Vector2(_bubble.size.x - 2, card.get_center().y - y)
