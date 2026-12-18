extends CanvasLayer
## Black-screen multiple choice (Kahoot-style 2x2 coloured tiles) for story steps with "quiz": true.
## Only covers the screen, so the room's ambience (e.g. the rain) keeps playing underneath.

signal picked(card_id: int)

const TILES := [  # colour, shape
	[Color("#e21b3c"), "▲"], [Color("#1368ce"), "◆"], [Color("#d89e00"), "●"], [Color("#26890c"), "■"]]

func setup(question: String, rows: Array) -> void:
	layer = 50
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate.a = 0.0
	bg.theme = load("res://game_theme.tres")
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 120; box.offset_right = -120; box.offset_top = 90; box.offset_bottom = -90
	box.add_theme_constant_override("separation", 60)
	bg.add_child(box)
	var q := Label.new()
	q.text = question
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", 40)
	q.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(q)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	box.add_child(grid)
	for i in rows.size():
		var b := Button.new()
		b.name = "Answer%d" % (i + 1)
		b.text = "%s   %s" % [TILES[i % 4][1], rows[i]["dialogue_text"]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 30)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, Color.WHITE)
		for state in ["normal", "hover", "pressed", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = TILES[i % 4][0].lightened(0.12 if state == "hover" else 0.0).darkened(0.15 if state == "pressed" else 0.0)
			sb.set_corner_radius_all(10)
			sb.set_content_margin_all(28)
			b.add_theme_stylebox_override(state, sb)
		b.pressed.connect(_choose.bind(int(rows[i]["card_id"])))
		grid.add_child(b)
	create_tween().tween_property(bg, "modulate:a", 1.0, 0.6)

func _choose(card_id: int) -> void:
	picked.emit(card_id)
	queue_free()
