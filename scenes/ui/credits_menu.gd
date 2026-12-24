extends CanvasLayer

## Credits overlay, opened from the title menu. Emits `closed` on Back / Esc.

signal closed

const VOICES := [["Player", "KerizzChika"], ["Haris", "albrecht912"], ["Facilitator & female voices", "meowpurristic"], ["Doctor", "AqilKanon"]]
## Pix's licence asks for the channel to be shared, so the address stays on screen.
const MUSIC := [["Soundtrack", "Pix"], ["YouTube", "youtube.com/@Pixverses"]]
const TRACKS := "A Lonely Cherry Tree · No Destination · No Worries · My Best Friend is a Dog · The Oldest Mage · Something Wrong with my Dog"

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
	panel.custom_minimum_size.x = 900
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

	var title := _label("Credits", 48, Palette.COCOA)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(_label("Voices", 30, Palette.CARAMEL))
	for v: Array in VOICES:
		box.add_child(_row(v[0], v[1]))
	box.add_child(_label("Music", 30, Palette.CARAMEL))
	for m: Array in MUSIC:
		box.add_child(_row(m[0], m[1]))
	var tracks := _label(TRACKS, 22, Palette.UMBER)
	tracks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tracks)

	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	box.add_child(gap)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size.y = 68
	back.add_theme_font_size_override("font_size", 30)
	back.pressed.connect(closed.emit)
	box.add_child(back)
	back.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()

func _label(text: String, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l

func _row(role: String, who: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := _label(role, 26, Palette.UMBER)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(_label(who, 26, Palette.COCOA))
	return row
