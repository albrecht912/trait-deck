class_name TitleScreen
extends Control

## Title menu: a "press any key" screen, then a side menu with a sliding highlight bar.
## Begin leads into the onboarding flow (study info, consent, demographics, contact).

const ONBOARDING_PATH: String = "res://scenes/ui/onboarding.tscn"
const MAIN_SCENE_PATH: String = "res://scenes/main_scene.tscn"
const DEV_CHAPTERS := preload("res://scenes/ui/dev_chapters.gd")
const CREDITS := preload("res://scenes/ui/credits_menu.gd")
const LOGO_MENU_Y := 110.0
const DEV_CODE := "riko"

@onready var start_button: Button = $Menu/Items/StartButton
@onready var settings_button: Button = $Menu/Items/SettingsButton
@onready var credits_button: Button = $Menu/Items/CreditsButton
@onready var quit_button: Button = $Menu/Items/QuitButton
## Hidden until DEV_CODE is typed here: pick a chapter, skipping consent/demographics; session saved as "DEV".
@onready var dev_button: Button = $Menu/Items/DevButton
@onready var click: AudioStreamPlayer = $Sounds/click
@onready var _logo: TextureRect = $TitleLogo
@onready var _band: Control = $PressBand
@onready var _menu: Control = $Menu
@onready var _items: Control = $Menu/Items
@onready var _highlight: Control = $Menu/Highlight
@onready var _marker: Control = $Menu/Marker

var menu_open := false
var _typed := ""
var _blink: Tween

func _ready() -> void:
	Music.play("title")
	start_button.pressed.connect(_on_start_button_pressed)
	settings_button.pressed.connect(_on_settings_button_pressed)
	credits_button.pressed.connect(_on_credits_button_pressed)
	quit_button.pressed.connect(_on_quit_button_pressed)
	dev_button.hide()
	dev_button.pressed.connect(_on_dev_button_pressed)
	$Menu/Rail.size.y = 446.0
	for b: Button in [start_button, settings_button, credits_button, quit_button, dev_button]:
		b.focus_entered.connect(_move_highlight.bind(b))
		b.mouse_entered.connect(b.grab_focus)
	_blink = create_tween().set_loops()
	_blink.tween_property($PressBand/PressLabel, "modulate:a", 0.35, 0.9)
	_blink.tween_property($PressBand/PressLabel, "modulate:a", 1.0, 0.9)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.unicode:
		_typed = (_typed + char(event.unicode).to_lower()).right(DEV_CODE.length())
		if _typed == DEV_CODE and not dev_button.visible:
			dev_button.show()
			$TitleCard/DevPeek.show()
			$Menu/Rail.size.y += 92.0
			click.play()
	if menu_open or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		open_menu()

func open_menu() -> void:
	if menu_open:
		return
	menu_open = true
	click.play()
	_blink.kill()
	_menu.modulate.a = 0.0
	_menu.show()
	var t := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(_band, "modulate:a", 0.0, 0.25)
	t.tween_property(_logo, "position:y", LOGO_MENU_Y, 0.45)
	t.tween_property(_menu, "modulate:a", 1.0, 0.4).set_delay(0.15)
	start_button.grab_focus()
	await t.finished
	_band.hide()

func _move_highlight(b: Button) -> void:
	# Wait a frame on first focus so the container has laid the buttons out.
	if b.size.y == 0.0:
		await get_tree().process_frame
	var y := _items.position.y + b.position.y + (b.size.y - _highlight.size.y) / 2.0
	var t := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(_highlight, "position:y", y, 0.18)
	t.tween_property(_marker, "position:y", y + (_highlight.size.y - _marker.size.y) / 2.0, 0.18)

func _on_start_button_pressed() -> void:
	click.play()
	get_tree().change_scene_to_file(ONBOARDING_PATH)

func _on_dev_button_pressed() -> void:
	click.play()
	var picker := DEV_CHAPTERS.new()
	add_child(picker)
	var step: int = await picker.picked
	picker.queue_free()
	click.play()
	if step < 0:
		dev_button.grab_focus()
		return
	DatabaseManager.dev_session = true
	DatabaseManager.dev_start_step = step
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)

func _on_settings_button_pressed() -> void:
	click.play()
	await SettingsMenu.open(self)
	settings_button.grab_focus()

func _on_credits_button_pressed() -> void:
	click.play()
	var credits := CREDITS.new()
	add_child(credits)
	await credits.closed
	credits.queue_free()
	credits_button.grab_focus()

func _on_quit_button_pressed() -> void:
	click.play()
	get_tree().quit()
