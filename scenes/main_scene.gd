extends Node3D

# 1. Preload the pause screen scene asset so it is cached and ready to instantiate
const PAUSE_SCREEN_SCENE: PackedScene = preload("res://scenes/pause_screen.tscn")

# Keep track of the active instance so we don't open duplicate pause menus
var _active_pause_screen: Node = null

func _ready() -> void:
	# A controller that drops out mid-game pauses it, so nothing runs on without the player.
	Input.joy_connection_changed.connect(func(_pad: int, connected: bool) -> void:
		if not connected and InputDevice.current == InputDevice.PAD and not get_tree().paused:
			_open_pause_menu())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):  # Esc
		# Ensure the game isn't already paused and an overlay doesn't already exist
		if not is_instance_valid(_active_pause_screen):
			_open_pause_menu()


func _open_pause_menu() -> void:
	print("[TraitDeck] MainScene: Instantiating Pause Screen.")
	
	# 3. Create a fresh runtime copy of the pause screen scene
	_active_pause_screen = PAUSE_SCREEN_SCENE.instantiate()
	
	# 4. Add it to the top UI layer of your main scene tree
	add_child(_active_pause_screen)
