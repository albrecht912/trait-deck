extends Area3D

## Optional point of interest or NPC: press E near it to show a line and log the first visit.

@export_enum("poi", "npc") var kind: String = "poi"
@export var interact_id: String
@export_multiline var line: String
## Optional model: res://assets/characters/<character>.glb replaces the placeholder capsule.
@export var character: String

@export_group("Choice")
## Leave choice_yes empty for a plain look/talk. Otherwise E opens a two-button prompt
## (title + prompt) once; the answer logs its trait effects and its line stays from then on.
@export var title: String
@export_multiline var prompt: String
@export var choice_yes: String
@export var choice_no: String
@export_multiline var yes_line: String
@export_multiline var no_line: String
## Trait letter -> 1-5 value, e.g. {"A": 5, "C": 5}. Logged as `poi_choice` events.
@export var yes_effects: Dictionary
@export var no_effects: Dictionary
## The prompt only opens while this item is held; until then E shows `line`.
@export var requires_item: String
## Use up requires_item when the player picks choice_yes.
@export var consume_item := false

var _said := 0

func _ready() -> void:
	assert(interact_id != "", "OptionalInteractable needs an interact_id")
	add_to_group("optional_" + kind)
	add_to_group("interactable")
	$MeshInstance3D.visible = kind == "npc" and not find_child("Seat*", false, false)  # a table of seated students needs no capsule
	var path := "res://assets/characters/%s.glb" % character
	if character != "" and ResourceLoader.exists(path):
		$MeshInstance3D.hide()
		var model := (load(path) as PackedScene).instantiate() as Node3D
		add_child(model)
		FloorSnap.snap(self, model)
		set_meta("anim", CharacterAnimator.attach(model))  # story "moves" can walk and pose it
	$Label3D.text = line.get_slice("|", 0)

## "line" may hold several lines split by "|" (filler chatter): each Talk shows the next one.
func _next_line() -> String:
	var lines := line.split("|")
	_said += 1
	return lines[(_said - 1) % lines.size()]

func can_interact() -> bool:
	return true

func interact_label() -> String:
	return "Talk" if kind == "npc" else "Look"

func set_focused(_on: bool) -> void:
	pass

func interact(player) -> void:
	TelemetryTracker.mark_interacted(kind, interact_id)
	var answered: String = TelemetryTracker.poi_choices.get(interact_id, "")
	if choice_yes != "" and answered == "" and (requires_item == "" or InventoryManager.has(requires_item)):
		player.input_enabled = false
		var yes: bool = await ItemPopup.choice(get_tree(), title, prompt, choice_yes, choice_no)
		player.input_enabled = true
		var shown := yes_line if yes else no_line
		# Declining to hand over an item isn't final: the prompt opens again on the next E.
		if yes or requires_item == "":
			TelemetryTracker.poi_choices[interact_id] = shown
			DatabaseManager.log_effects(yes_effects if yes else no_effects, "poi_choice",
				{"id": interact_id, "choice": choice_yes if yes else choice_no})
		if yes and consume_item:
			InventoryManager.consume(requires_item)
		answered = shown
	$Label3D.text = answered if answered != "" else _next_line()
	$Label3D.visible = true
	await get_tree().create_timer(4.0).timeout
	$Label3D.visible = false
