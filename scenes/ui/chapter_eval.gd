class_name ChapterEval
extends CanvasLayer

## End-of-act reflection: a few 1-5 questions about how the player felt.
## Answers feed Negative Emotionality (higher = more negative feeling). Use ChapterEval.open(tree, act_title).

signal _done

# DRAFT questions: [question, label for 1, label for 5]. Keep 5 = more worried/upset/uneasy.
const QUESTIONS := [
	["How did you feel about the events in this chapter?", "Calm and at ease", "Tense and worried"],
	["How did you feel about the choices you made?", "Comfortable with them", "Uneasy, second-guessing"],
	["How much did this chapter stir up your emotions?", "Barely at all", "A lot"],
]

const INK := Palette.COCOA
const PEACH := Palette.WHEAT
const CREAM := Palette.CREAM

## question index -> chosen value 1-5
var answers := {}
var _groups: Array[ButtonGroup] = []

@onready var _title: Label = %Title
@onready var _rows: VBoxContainer = %Rows
@onready var _continue: Button = %Continue

func _ready() -> void:
	_continue.pressed.connect(func(): _done.emit())
	for qi in QUESTIONS.size():
		_rows.add_child(_build_row(qi))
	_refresh()

func _build_row(qi: int) -> Control:
	var q: Array = QUESTIONS[qi]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = q[0]
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 26)
	box.add_child(label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.add_child(_anchor(q[1], HORIZONTAL_ALIGNMENT_RIGHT))
	var group := ButtonGroup.new()
	_groups.append(group)
	for v in range(1, 6):
		var b := Button.new()
		b.name = "Q%dV%d" % [qi, v]
		b.text = str(v)
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(64, 64)
		b.add_theme_font_size_override("font_size", 26)
		for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(s, INK)
		b.add_theme_stylebox_override("normal", _box(Palette.PAPER, Palette.SAND))
		b.add_theme_stylebox_override("hover", _box(Palette.SAND, PEACH))
		var ring := _box(Color(0, 0, 0, 0), INK)
		ring.set_expand_margin_all(6)  # outside the button, so it shows on a chosen number too
		b.add_theme_stylebox_override("focus", ring)
		b.add_theme_stylebox_override("pressed", _box(Palette.CARAMEL, INK))
		b.add_theme_stylebox_override("hover_pressed", _box(Palette.CARAMEL, INK))
		b.pressed.connect(choose.bind(qi, v))
		row.add_child(b)
	row.add_child(_anchor(q[2], HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(row)
	return box

func _anchor(text: String, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(230, 0)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Palette.UMBER)
	l.add_theme_font_size_override("font_size", 20)
	return l

func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(32)
	return s

func _unhandled_input(event: InputEvent) -> void:
	KeyNav.enter(event, _rows.find_child("Q0V3", true, false))  # the middle, so it leans neither way

func choose(qi: int, value: int) -> void:
	answers[qi] = value
	_refresh()

func _refresh() -> void:
	_continue.disabled = answers.size() < QUESTIONS.size()

func ask(act_title: String) -> Dictionary:
	_title.text = "Looking back on " + act_title.replace("\n", ": ")
	show()
	await _done
	return answers

## Shows the reflection, logs each answer to Negative Emotionality, and returns {question index: value}.
static func open(tree: SceneTree, act_title: String, weight: float = 1.0) -> Dictionary:
	var eval = load("res://scenes/ui/chapter_eval.tscn").instantiate()
	tree.root.add_child(eval)
	var result: Dictionary = await eval.ask(act_title)
	for qi in result:
		DatabaseManager.log_event("Negative Emotionality", "chapter_eval", float(result[qi]), weight,
			{"act": act_title.get_slice("\n", 0), "question": qi})
	eval.queue_free()
	return result
