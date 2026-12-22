extends Node3D
## Act III-1: unseen ambulance. Hidden until the story shows it; then a red and a blue beam sweep
## the corridor and the siren (fades in and out inside the clip) plays once.

const TURN := 3.2  # radians per second

func _ready() -> void:
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			$Siren.play())

func _process(delta: float) -> void:
	if visible:
		$Beams.rotate_y(TURN * delta)
