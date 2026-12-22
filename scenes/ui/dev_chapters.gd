extends CanvasLayer

## Dev mode chapter picker (title menu, debug builds only): one button per step of scenes/story.gd,
## in play order. Emits the step to start from, or -1 on Back / Esc.

signal picked(step: int)

func _ready() -> void:
	layer = 110
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = load("res://game_theme.tres")
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Palette.DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1100, 780)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for i in Story.STEPS.size():
		list.add_child(_button(label(i), i))
	box.add_child(_button("Back", -1))
	list.get_child(0).grab_focus()

## "11. The Queue Cutter · Choice 10 · shas_foyer"; an untitled step carries on the chapter before it.
static func label(step: int) -> String:
	var st: Dictionary = Story.STEPS[step]
	var item: int = st.get("item", 0)
	return "%d. %s · %s · %s" % [step + 1, Story.chapter_at(step),
		"Choice %d" % (item - 100) if item else "Cutscene", st["room"].get_file().get_basename()]

func _button(text: String, step: int) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT if step >= 0 else HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 56
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(picked.emit.bind(step))
	return b

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		picked.emit(-1)
