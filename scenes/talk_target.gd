extends Node3D

## Story "talk" (see Story): added under a room node so pressing E on it ("Talk") starts the
## step's cards, instead of walking into the waypoint.

signal talked

func _ready() -> void:
	add_to_group("interactable")

func can_interact() -> bool:
	return true

func interact_label() -> String:
	return "Talk"

func set_focused(_on: bool) -> void:
	pass

func interact(_player) -> void:
	talked.emit()
