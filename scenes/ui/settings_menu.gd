class_name SettingsMenu
extends CanvasLayer

## Settings overlay (audio + display), opened from the title menu and the pause screen.
## Usage: await SettingsMenu.open(self)   — returns when the player presses Back or Esc.
## Every change applies at once; the file is saved on close.

signal closed

var _back := Button.new()
var _resolution: OptionButton

static func open(parent: Node) -> void:
	var menu := SettingsMenu.new()
	parent.add_child(menu)
	await menu.closed
	menu.queue_free()

func _ready() -> void:
	layer = 110  # above the pause screen, cutscenes and every popup
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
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
	panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(panel)
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 56)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 40)
	panel.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	pad.add_child(box)

	var title := _label("Settings", 48, Palette.COCOA)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	box.add_child(_heading("Audio"))
	box.add_child(_slider_row("Master volume", "master", 0.0, 1.0, true))
	box.add_child(_slider_row("Dialogue & narration", "voice", 0.0, 1.0, true))
	box.add_child(_slider_row("Music", "music", 0.0, 1.0, true))
	box.add_child(_slider_row("Ambient sounds", "ambience", 0.0, 1.0, true))

	box.add_child(_heading("Display"))
	box.add_child(_option_row("Window mode", "window_mode", Settings.WINDOW_MODES))
	var res_labels: Array = Settings.RESOLUTIONS.map(func(r: Vector2i) -> String: return "%d × %d" % [r.x, r.y])
	var res_row := _option_row("Resolution", "resolution", res_labels)
	_resolution = res_row.get_child(1)
	box.add_child(res_row)
	box.add_child(_option_row("Anti-aliasing", "anti_aliasing", Settings.AA_MODES.map(func(m: Array) -> String: return m[0])))
	box.add_child(_toggle_row("Post-processing (glow, corner shading)", "post_processing"))
	box.add_child(_slider_row("Brightness", "brightness", 0.5, 1.5, false))
	_sync_resolution()

	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	box.add_child(gap)
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(0, 68)
	_back.add_theme_font_size_override("font_size", 30)
	_back.pressed.connect(_close)
	box.add_child(_back)
	_back.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("back"):
		get_viewport().set_input_as_handled()  # Esc closes this, not the pause screen behind
		_close()

func _close() -> void:
	Settings.save_settings()
	closed.emit()

## Resolution only means something in a window; fullscreen uses the monitor's.
func _sync_resolution() -> void:
	_resolution.disabled = Settings.get_value("window_mode") != 0

func _label(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

func _heading(text: String) -> Label:
	return _label(text, 30, Palette.CARAMEL)

func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var l := _label(text, 24, Palette.COCOA)
	l.custom_minimum_size.x = 330
	row.add_child(l)
	return row

func _slider_row(text: String, key: String, lo: float, hi: float, percent: bool) -> HBoxContainer:
	var row := _row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = Settings.get_value(key)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 32
	for style in [["slider", Palette.SAND], ["grabber_area", Palette.CARAMEL], ["grabber_area_highlight", Palette.COCOA]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = style[1]
		sb.set_corner_radius_all(4)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		s.add_theme_stylebox_override(style[0], sb)
	row.add_child(s)
	var readout := _label("", 24, Palette.UMBER)
	readout.custom_minimum_size.x = 80
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(readout)
	var show := func(v: float) -> void:
		readout.text = "%d%%" % roundi(v * 100.0) if percent else "%.2f" % v
	show.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		show.call(v)
		Settings.set_value(key, v))
	return row

func _option_row(text: String, key: String, labels: Array) -> HBoxContainer:
	var row := _row(text)
	var o := OptionButton.new()
	for l in labels:
		o.add_item(l)
	o.select(Settings.get_value(key))
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.custom_minimum_size.y = 48
	o.add_theme_font_size_override("font_size", 22)
	o.get_popup().add_theme_font_size_override("font_size", 22)
	o.item_selected.connect(func(i: int) -> void:
		Settings.set_value(key, i)
		if key == "window_mode":
			_sync_resolution())
	KeyNav.close_list_on_back(o)
	row.add_child(o)
	return row

func _toggle_row(text: String, key: String) -> HBoxContainer:
	var row := _row(text)
	var c := CheckButton.new()
	c.button_pressed = Settings.get_value(key)
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	row.add_child(c)
	return row
