extends Node3D
## Also seats the Kulliyyah hall (chairs: `lift` up, brothers on the right).
## Rows of freshmen (brothers left of the aisle, sisters right) sitting on the carpet facing the qibla (-Z), with an empty saf between
## each filled one and a clear centre aisle. Story "rows" fills a share of the seats.

const BOYS := ["crowd_student_a", "crowd_student_c"]  # left of the aisle
const GIRLS := ["crowd_student_b"]  # right of the aisle: brothers and sisters never sit side by side

@export var rows: PackedFloat32Array = [-4.1, -2.1, -0.1, 1.9, 3.9]  # z of each filled row
@export var first_x := 1.2  # nearest seat to the aisle, either side
@export var spacing := 0.85
@export var last_x := 8.0
@export var lift := -0.27  # feet above the floor: SessionManager.FLOOR_SIT on the carpet
@export var boys_on_right := false
## Spots kept clear: pillars, shelves (x, z, radius).
@export var keep_out: Array[Vector3] = []

## fill: share of seats taken (0-1, same pick every load). empty: Vector2(x, z) seats left free.
## stand: CharacterAnimator clip they hold on their feet instead of sitting.
func fill(share: float, empty: Array, stand := "") -> void:
	var seated: Array[Node3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 304
	var k := 0
	for z in rows:
		var x := first_x
		while x <= last_x:
			for sx: float in [-x, x]:
				var spot := Vector2(sx, z)
				var roll := rng.randf()  # rolled for every seat so a share keeps the same people
				if roll >= share or empty.any(func(e): return e.distance_to(spot) < 0.3) \
						or keep_out.any(func(o): return Vector2(o.x, o.y).distance_to(spot) < o.z):
					continue
				var models: Array = BOYS if (sx > 0) == boys_on_right else GIRLS
				var who := (load("res://assets/characters/%s.glb" % models[k / 2 % models.size()]) as PackedScene).instantiate() as Node3D
				k += 1
				add_child(who)
				who.position = Vector3(sx, 0, z)
				who.rotation.y = PI
				seated.append(who)
				who.set_meta("anim", CharacterAnimator.attach(who))
				if stand == "":
					CharacterAnimator.sit(who.get_meta("anim"))
				else:
					CharacterAnimator.pose(who.get_meta("anim"), StringName(stand))
			x += spacing
	# dressed by the caller now; the carpet height needs the room's collision (one physics frame)
	await get_tree().physics_frame
	var from := global_position + Vector3(0, 3, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0)
	for body: CollisionObject3D in get_tree().root.find_children("*", "CharacterBody3D", true, false):
		query.exclude += [body.get_rid()]  # the player may not have been moved to their start yet
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var floor_y: float = hit.position.y if hit else global_position.y
	for who in seated:
		who.global_position.y = floor_y + (lift if stand == "" else 0.0)

## Everyone in the rows does the same thing at once.
func pose(clip: String) -> void:
	for who in get_children():
		CharacterAnimator.pose(who.get_meta("anim"), StringName(clip))
