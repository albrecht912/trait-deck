class_name SpeechBubble
extends CanvasLayer

## ==========================================
## SpeechBubble.gd
## One line of NPC dialogue in a bubble that follows the speaker on screen, above their head.
## Spoken quietly (Voice.murmur). Closes after a reading-time delay or once the line is spoken,
## or sooner on E / Space / Enter / click. Usage: SpeechBubble.say(node, speaker, text), then await its finished signal if you need to.
## ==========================================

signal finished

const SECS_BASE := 1.6
const SECS_PER_CHAR := 0.05
const HEAD_ROOM := 0.3   # metres between the top of the speaker's model and the tail tip
const TAIL := 14.0       # tail height in pixels
const MAX_W := 420.0

var target: Node3D
var speaker := ""
var text := ""

var _left := 0.0
var _closing := false
var _box := PanelContainer.new()
var _label := Label.new()
var _tail := Polygon2D.new()

static func say(over: Node3D, who: String, what: String) -> SpeechBubble:
	var bubble := SpeechBubble.new()
	bubble.target = over
	bubble.speaker = who
	bubble.text = what
	bubble.finished.connect(bubble.queue_free, CONNECT_ONE_SHOT)
	over.get_tree().root.add_child(bubble)
	return bubble

func _ready() -> void:
	layer = 40  # under cutscenes (50) and pause (100)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = load("res://game_theme.tres")
	add_child(root)

	var style := StyleBoxFlat.new()
	style.bg_color = Palette.CREAM
	style.border_color = Palette.CARAMEL
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_box)
	_label.text = text
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = minf(MAX_W, 60.0 + text.length() * 11.0)
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Palette.COCOA)
	_box.add_child(_label)
	_tail.polygon = PackedVector2Array([Vector2(-10, -TAIL - 2), Vector2(10, -TAIL - 2), Vector2(0, 0)])
	_tail.color = Palette.CREAM
	root.add_child(_tail)

	_left = maxf(SECS_BASE + text.length() * SECS_PER_CHAR, Voice.murmur(speaker, text) + 0.3)
	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.2)
	_follow()

func _process(delta: float) -> void:
	_follow()
	_left -= delta
	if _left <= 0.0:
		close()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	if _closing:
		return
	_closing = true
	Voice.stop_murmur()
	var t := create_tween()
	t.tween_property(get_child(0), "modulate:a", 0.0, 0.15)
	t.finished.connect(finished.emit)

## Keeps the tail tip just above the speaker's head, and the bubble on screen.
func _follow() -> void:
	var cam := get_viewport().get_camera_3d()
	var head := head_of(target) if is_instance_valid(target) else Vector3.ZERO
	var on_screen := cam != null and is_instance_valid(target) and not cam.is_position_behind(head)
	_box.visible = on_screen
	_tail.visible = on_screen
	if not on_screen:
		return
	var tip := cam.unproject_position(head)
	var screen := get_viewport().get_visible_rect().size
	_box.reset_size()
	var pos := tip - Vector2(_box.size.x / 2.0, _box.size.y + TAIL)
	_box.position = pos.clamp(Vector2(8, 8), screen - _box.size - Vector2(8, 8))
	_tail.position = tip

## World point just above the top of the node's visible models (its origin + 1.8 m if it has none).
static func head_of(node: Node3D) -> Vector3:
	var top := -INF
	for v: VisualInstance3D in node.find_children("*", "VisualInstance3D", true, false):
		if v.is_visible_in_tree() and not v is Label3D:
			top = maxf(top, (v.global_transform * v.get_aabb()).end.y)
	if node is VisualInstance3D:
		top = maxf(top, (node.global_transform * node.get_aabb()).end.y)
	if top == -INF:
		top = node.global_position.y + 1.8
	return Vector3(node.global_position.x, top + HEAD_ROOM, node.global_position.z)
