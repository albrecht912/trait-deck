extends Node3D
## A student sitting on a cafe stool. Place the node at seat height (feet 0.17 m above the floor)
## facing the table; Story "moves" can stand it up and walk it off (meta "anim"/"seat_lift").
@export var character := "crowd_student_a"
## false: a background student standing idle instead (plaza groups, foyer queues and booth staff).
@export var seated := true
## CharacterAnimator clip to hold instead of plain sitting / idling, e.g. "sit_phone".
@export var pose := ""

func _ready() -> void:
	var model := (load("res://assets/characters/%s.glb" % character) as PackedScene).instantiate() as Node3D
	add_child(model)
	var anim := CharacterAnimator.attach(model)
	set_meta("anim", anim)
	if seated:
		CharacterAnimator.sit(anim)
		set_meta("seat_lift", 0.17)
	if pose != "":
		CharacterAnimator.pose(anim, StringName(pose))
