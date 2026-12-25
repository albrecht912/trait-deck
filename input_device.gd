extends Node

## Autoload "InputDevice": which device the player used last, so on-screen hints name the right button.

signal changed

enum { KEYS, MOUSE, PAD }

const SONY := 1356  # USB vendor id 0x054C

var current := KEYS
var _pad := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().window_input.connect(_on_input)  # sees every event, even ones a screen then swallows

func _on_input(event: InputEvent) -> void:
	var now := current
	if event is InputEventKey:
		now = KEYS
	elif event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 4.0):
		now = MOUSE
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		now = PAD
		_pad = event.device
	if now == current:
		return
	current = now
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if now == PAD else Input.MOUSE_MODE_VISIBLE
	changed.emit()

func is_playstation() -> bool:
	var pad_name := Input.get_joy_name(_pad)
	return int(Input.get_joy_info(_pad).get("vendor_id", 0)) == SONY or pad_name.contains("PS") or pad_name.contains("Dual")

## The button that confirms / goes back, as printed on the device in use.
func accept_name() -> String:
	if current != PAD:
		return "Enter"
	return "Cross" if is_playstation() else "A"

func back_name() -> String:
	if current != PAD:
		return "Backspace"
	return "Circle" if is_playstation() else "B"

func inventory_name() -> String:
	if current != PAD:
		return "I"
	return "Triangle" if is_playstation() else "Y"
