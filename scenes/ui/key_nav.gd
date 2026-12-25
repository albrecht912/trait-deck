class_name KeyNav

## Small helpers for playing with the keyboard alone. Focus itself moves with ui_up/down/left/right
## (arrow keys and WASD, see the Input Map); "back" is Backspace or Esc. Backspace is not in ui_cancel
## because text fields read ui_cancel first and would stop editing instead of deleting a letter.

const DIRECTIONS := ["ui_left", "ui_up", "ui_right", "ui_down"]

static var _pushed := [false, false, false, false]  # where the stick is, per direction
static var _last_event: InputEvent
static var _last_step := 0

## -1 for left / up, 1 for right / down, 0 for anything else. A stick sends events all the time it is
## held, so it counts once per push. Several screens may ask about the same event and get the same answer.
static func direction(event: InputEvent) -> int:
	if event == _last_event:
		return _last_step
	_last_event = event
	_last_step = 0
	for i in 4:
		if not event.is_action(DIRECTIONS[i]):
			continue
		var pressed := event.is_action_pressed(DIRECTIONS[i])
		if pressed and not (event is InputEventJoypadMotion and _pushed[i]):
			_last_step = -1 if i < 2 else 1
		if event is InputEventJoypadMotion:
			_pushed[i] = pressed
	return _last_step

## Screens that must not suggest an answer start with nothing focused; the first arrow press lands on `first`.
static func enter(event: InputEvent, first: Control) -> void:
	if first.is_visible_in_tree() and direction(event) != 0 and first.get_viewport().gui_get_focus_owner() == null:
		first.get_viewport().set_input_as_handled()
		first.grab_focus()

## Lets Backspace close an open dropdown list, as Esc does.
static func close_list_on_back(option: OptionButton) -> void:
	option.get_popup().window_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("back"):
			option.get_popup().hide())
