extends Node3D
## A student sitting on a cafe stool. Place the node at seat height (feet 0.17 m above the floor)
## facing the table; Story "moves" can stand it up and walk it off (meta "anim"/"seated").
@export var character := "crowd_student_a"

func _ready() -> void:
	var model := (load("res://assets/characters/%s.glb" % character) as PackedScene).instantiate() as Node3D
	add_child(model)
	var anim := CharacterAnimator.attach(model)
	CharacterAnimator.sit(anim)
	set_meta("anim", anim)
	set_meta("seated", true)
