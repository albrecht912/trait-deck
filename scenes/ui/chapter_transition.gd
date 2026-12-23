extends CanvasLayer
class_name ChapterTransition

## Fade to black, show the chapter title, then fade back once the next room is ready.

@onready var _black: ColorRect = $Black
@onready var _title: Label = $Black/Title

func _ready() -> void:
	visible = false

## Fades to black and shows the title; returns once the screen is fully covered and the title has held.
func cover(title: String, hold := 1.5, colour := Palette.ESPRESSO) -> void:
	_title.text = title
	_black.color = Color(colour, 0.0)
	_title.modulate.a = 0.0
	visible = true
	var t := create_tween()
	t.tween_property(_black, "color:a", 1.0, 0.6)
	t.tween_property(_title, "modulate:a", 1.0, 0.5)
	t.tween_interval(hold if title != "" else 0.3)  # no title: just a short blink to black
	await t.finished

func reveal() -> void:
	var t := create_tween()
	t.tween_property(_title, "modulate:a", 0.0, 0.4)
	t.tween_property(_black, "color:a", 0.0, 0.6)
	await t.finished
	visible = false
