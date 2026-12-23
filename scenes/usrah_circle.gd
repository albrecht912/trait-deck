extends Node3D
## One of the other usrah circles filling the musolla: a facilitator and brothers sat on the carpet, facing in.

const BOYS := ["crowd_student_a", "crowd_student_c"]
const LIFT := -0.27  # SessionManager.FLOOR_SIT

@export var people := 8
@export var radius := 1.6

func _ready() -> void:
	for i in people:
		var model: String = "facilitator_m" if i == 0 else BOYS[i % BOYS.size()]
		var who := (load("res://assets/characters/%s.glb" % model) as PackedScene).instantiate() as Node3D
		add_child(who)
		var angle := TAU * i / people
		who.position = Vector3(sin(angle) * radius, LIFT, cos(angle) * radius)
		who.rotation.y = angle + PI
		var anim := CharacterAnimator.attach(who)
		if i % 3 == 0:  # a few are talking, the rest listen
			CharacterAnimator.pose(anim, &"sit_chat")
		else:
			CharacterAnimator.sit(anim)
