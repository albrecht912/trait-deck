class_name CutsceneUI
extends CanvasLayer

## ==========================================
## CutsceneUI.gd
## Scripted story beats: letterbox bars fade in, then each line is typed into a
## dialogue box. E / Space / Enter / click finishes the line, then advances.
## Usage: await CutsceneUI.play(get_tree(), [["HARIS", "Hi!"], ["", "Narration."]])
## ==========================================

signal finished

const BAR_H := 110.0
const CHARS_PER_SEC := 55.0

var _lines: Array = []
var _index := -1
var _typing: Tween
var _top := ColorRect.new()
var _bottom := ColorRect.new()
var _box := PanelContainer.new()
var _speaker := Label.new()
var _text := RichTextLabel.new()
var _hint := Label.new()

## Plays the lines and returns when the last one is dismissed. No lines: returns at once.
static func play(tree: SceneTree, lines: Array) -> void:
	if lines.is_empty():
		return
	var ui := CutsceneUI.new()
	ui._lines = lines
	tree.root.add_child(ui)
	await ui.finished
	ui.queue_free()

func _ready() -> void:
	layer = 50
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP  # the world underneath can't be clicked mid-scene
	root.theme = load("res://game_theme.tres")
	add_child(root)

	for bar: ColorRect in [_top, _bottom]:
		bar.color = Palette.ESPRESSO
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bar)
	_top.anchor_right = 1.0
	_top.offset_bottom = BAR_H
	_bottom.anchor_top = 1.0
	_bottom.anchor_right = 1.0
	_bottom.anchor_bottom = 1.0
	_bottom.offset_top = -BAR_H
	_top.modulate.a = 0.0
	_bottom.modulate.a = 0.0

	_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_box.custom_minimum_size = Vector2(1100, 0)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.position.y -= BAR_H + 30.0
	_box.modulate.a = 0.0
	root.add_child(_box)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 28 if side in ["left", "right"] else 20)
	_box.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)
	_speaker.add_theme_color_override("font_color", Palette.CARAMEL)
	_speaker.add_theme_font_size_override("font_size", 26)
	col.add_child(_speaker)
	_text.fit_content = true
	_text.bbcode_enabled = false
	_text.scroll_active = false
	_text.add_theme_font_size_override("normal_font_size", 30)
	_text.add_theme_color_override("default_color", Palette.COCOA)
	col.add_child(_text)
	_hint.text = "E / Space / Click"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_color_override("font_color", Palette.UMBER)
	col.add_child(_hint)

	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for n: CanvasItem in [_top, _bottom, _box]:
		t.tween_property(n, "modulate:a", 1.0, 0.35)
	await t.finished
	advance()

func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if pressed and _index >= 0:
		get_viewport().set_input_as_handled()
		advance()

func _input(event: InputEvent) -> void:
	# Mouse clicks land on the full-rect Control first; route them here too.
	if event is InputEventMouseButton:
		_unhandled_input(event)

## Finishes the line being typed, or shows the next one, or closes after the last.
func advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		return
	_index += 1
	if _index >= _lines.size():
		_index = -1
		Voice.stop()
		var t := create_tween().set_parallel()
		for n: CanvasItem in [_top, _bottom, _box]:
			t.tween_property(n, "modulate:a", 0.0, 0.3)
		await t.finished
		finished.emit()
		return
	var line: Array = _lines[_index]
	var who: String = line[0]
	_speaker.text = "You" if who == "YOU" else who.capitalize()
	_speaker.visible = who != ""
	_text.text = line[1]
	_text.add_theme_color_override("default_color", Palette.UMBER if who == "" else Palette.COCOA)
	_text.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, line[1].length() / CHARS_PER_SEC)
	Voice.speak(who, line[1])  # pressing on cuts the line short
