extends CanvasLayer
## Black-screen multiple choice (a question panel over four answer bars) for story steps with "quiz": true.
## Only covers the screen, so the room's ambience (e.g. the rain) keeps playing underneath.

signal picked(card_id: int)

const WIDTH := 1100

func setup(question: String, rows: Array) -> void:
	layer = 50
	var bg := ColorRect.new()
	bg.color = Palette.ESPRESSO  # same as the fades between scenes
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate.a = 0.0
	bg.theme = load("res://game_theme.tres")
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = WIDTH
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CREAM
	sb.set_corner_radius_all(24)
	sb.set_content_margin_all(48)
	panel.add_theme_stylebox_override("panel", sb)
	box.add_child(panel)
	var q := Label.new()
	q.text = question
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", 38)
	q.add_theme_color_override("font_color", Palette.COCOA)
	panel.add_child(q)
	var gap := Control.new()
	gap.custom_minimum_size.y = 16
	box.add_child(gap)
	for i in rows.size():
		var b := Button.new()
		b.name = "Answer%d" % (i + 1)
		b.text = rows[i]["dialogue_text"]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(WIDTH, 88)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(_choose.bind(int(rows[i]["card_id"])))
		box.add_child(b)
	create_tween().tween_property(bg, "modulate:a", 1.0, 1.8)  # "fades slowly to black"

func _unhandled_input(event: InputEvent) -> void:
	KeyNav.enter(event, find_child("Answer1", true, false))

func _choose(card_id: int) -> void:
	get_child(0).get_child(0).hide()
	picked.emit(card_id)
	create_tween().tween_callback(queue_free).set_delay(1.5)  # stays black until the next fade has covered the room
