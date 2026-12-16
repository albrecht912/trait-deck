extends Area3D

## Optional point of interest or NPC: press E near it to show a line and log the first visit.

@export_enum("poi", "npc") var kind: String = "poi"
@export var interact_id: String
@export_multiline var line: String
## Optional model: res://assets/characters/<character>.glb replaces the placeholder capsule.
@export var character: String

func _ready() -> void:
	assert(interact_id != "", "OptionalInteractable needs an interact_id")
	add_to_group("optional_" + kind)
	add_to_group("interactable")
	$MeshInstance3D.visible = kind == "npc"
	var path := "res://assets/characters/%s.glb" % character
	if character != "" and ResourceLoader.exists(path):
		$MeshInstance3D.hide()
		var model := (load(path) as PackedScene).instantiate() as Node3D
		add_child(model)
		FloorSnap.snap(self, model)
		CharacterAnimator.attach(model)
	$Label3D.text = line

func can_interact() -> bool:
	return true

func interact_label() -> String:
	return "Talk" if kind == "npc" else "Look"

func set_focused(_on: bool) -> void:
	pass

func interact(_player) -> void:
	$Label3D.visible = true
	TelemetryTracker.mark_interacted(kind, interact_id)
	await get_tree().create_timer(4.0).timeout
	$Label3D.visible = false
