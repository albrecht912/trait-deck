class_name PauseScreen
extends CanvasLayer

## ==========================================
## PauseScreen.gd
## Attached to the root Control node of pause_screen.tscn.
##
## IMPORTANT — Inspector setup required:
##   Set this node's Process Mode to "When Paused"
##   (Node > Process Mode > When Paused / PROCESS_MODE_WHEN_PAUSED)
##   so the UI remains interactive while get_tree().paused = true.
## ==========================================

## ==========================================
## NODE REFERENCES
## ==========================================

@onready var resume_button: Button = %ResumeButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button   = %QuitButton
@onready var click: AudioStreamPlayer = $Sounds/click

## ==========================================
## LIFECYCLE
## ==========================================

var _focus_before: Control

func _ready() -> void:
	_focus_before = get_viewport().gui_get_focus_owner()
	# Pause the engine the moment this overlay appears.
	get_tree().paused = true
	Voice.set_paused(true)

	# --- Wire button signals with double-connection guards ---
	if not resume_button.pressed.is_connected(_on_resume_button_pressed):
		resume_button.pressed.connect(_on_resume_button_pressed)

	settings_button.pressed.connect(_on_settings_button_pressed)
	if not quit_button.pressed.is_connected(_on_quit_button_pressed):
		quit_button.pressed.connect(_on_quit_button_pressed)

	# Give the Resume button immediate keyboard/gamepad focus so the player
	# can navigate the menu without needing to click first.
	resume_button.grab_focus()

## ==========================================
## KEYBOARD / GAMEPAD SHORTCUT
## ==========================================

## Listens for the "pause" input action (or Escape) while the overlay is active.
## Because this node's process_mode is WHEN_PAUSED, _unhandled_input still fires
## even though the rest of the scene tree is frozen.
func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("back") or event.is_action_pressed("pause")):  # Esc or Backspace
		_on_resume_button_pressed()

## ==========================================
## BUTTON HANDLERS
## ==========================================

## Unpauses the engine and removes this overlay from the scene tree.
func _on_resume_button_pressed() -> void:
	click.play()
	get_tree().paused = false
	Voice.set_paused(false)
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	queue_free()

## Opens the settings overlay on top; Esc or Back returns here.
func _on_settings_button_pressed() -> void:
	click.play()
	await SettingsMenu.open(self)
	settings_button.grab_focus()

## Exits the application immediately.
func _on_quit_button_pressed() -> void:
	# Unpause first so the engine shuts down cleanly without hanging.
	click.play()
	get_tree().paused = false
	get_tree().quit()
