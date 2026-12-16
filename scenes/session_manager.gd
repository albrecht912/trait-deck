extends Node

## ==========================================
## SessionManager.gd
## Core game loop orchestrator — no player/navigation code.
##
## Two-phase loop per question:
##   EXPLORE PHASE  → AnswerUI hidden, player walks freely to ActiveWaypoint
##   ASSESS PHASE   → Player frozen, AnswerUI slides in, player answers a card
##
## Flow: _load_scenario() → [player walks] → _on_player_reached_waypoint()
##       → [player answers] → _on_card_answer_submitted() → _advance_to_next_scenario()
##       → _load_scenario() (next item)
## ==========================================

## ==========================================
## STATE VARIABLES
## ==========================================

var active_session_id: int = -1
var current_item_id: int   = 1
var current_step: int      = 0
const QTE_SCENE: PackedScene = preload("res://scenes/ui/qte_ui.tscn")

## Chapter title shown on a black fade when this ITEM's room loads (DRAFT titles from the storyline doc).
## Items not listed continue the current chapter without a transition.
const CHAPTER_TITLES := {
	1: "Act I\nArrival in Solitude",
	3: "Room 304",
	4: "Act II\nSea of White at SHAS Mosque",
	5: "First Dinner at the Mahallah Cafe",
	13: "The Queue Cutter",
	14: "The Starving Kitten",
	7: "Morning at the Sports Complex",
	8: "My Mahallah, My Second Home",
	15: "The Lost Student",
	16: "Act III\nRainstorm on the Unfamiliar Path",
	12: "Standing Together at the Bai'ah",
}
## HUD clock card + arrival monologue per ITEM: [time, weekday, date, objective, monologue].
## DRAFT schedule and lines — author to rewrite.
const STORY_BEATS := {
	1: ["09:15", "Sun", "3 Oct", "Check in at the Mahallah Office", "So this is it. Everyone here seems to know where they're going."],
	2: ["09:40", "Sun", "3 Oct", "Collect your room key", "Just the key now. Then I can breathe."],
	3: ["11:00", "Sun", "3 Oct", "Settle into Room 304", "Room 304. Someone's bag is already on the other bed."],
	4: ["13:05", "Sun", "3 Oct", "Find your way to SHAS Mosque", "A sea of white. I hope I don't lose Haris in this crowd."],
	5: ["18:50", "Sun", "3 Oct", "Grab dinner at the Mahallah Cafe", "The cafe smells amazing. Where do I even sit?"],
	6: ["14:30", "Mon", "4 Oct", "Attend the orientation briefing", "Two hours of briefing. Better find a seat with a view."],
	13: ["12:50", "Tue", "5 Oct", "Queue at the bank counter", "This queue hasn't moved in ten minutes."],
	14: ["18:40", "Tue", "5 Oct", "Head to the mosque for Maghrib", "Was that a meow?"],
	7: ["07:00", "Wed", "6 Oct", "Join the morning session at the Sports Complex", "Too early for this. Way too early."],
	8: ["21:00", "Wed", "6 Oct", "Join the mahallah gathering at the musolla", "Everyone's gathering. Should I join in?"],
	9: ["21:20", "Wed", "6 Oct", "Join the mahallah gathering at the musolla", ""],
	10: ["21:45", "Wed", "6 Oct", "Join the mahallah gathering at the musolla", ""],
	11: ["23:00", "Wed", "6 Oct", "Wind down in Room 304", "Long day. Haris is already half asleep."],
	15: ["10:20", "Thu", "7 Oct", "Find your Kulliyyah", "That student looks as lost as I was on Sunday."],
	16: ["17:45", "Thu", "7 Oct", "Get Haris back through the rain", "The sky just opened up. Haris doesn't look good."],
	12: ["09:00", "Sat", "9 Oct", "Take your place at the Bai'ah", "One week. It already feels like longer."],
}
@onready var chapter_transition: ChapterTransition = preload("res://scenes/ui/chapter_transition.tscn").instantiate()
var ambience := Ambience.new()

## Active player name — resolved from the database on _ready().
var current_student_name: String = ""

## Cached question text for the current item — populated in _load_scenario()
## and consumed in _on_player_reached_waypoint().
var _current_question_text: String = ""
var _current_card_rows: Array      = []

## ==========================================
## PROGRESSION TIMELINE MAP
## ==========================================

var session_timeline: Array = [
	[1, "res://scenes/mo_office.tscn"],
	[2, "res://scenes/mo_office.tscn"],
	[3, "res://scenes/mahallah_room.tscn"],
	[4, "res://scenes/icc_outside.tscn"],
	[5, "res://scenes/cafe.tscn"],
	[6, "res://scenes/icc_inside.tscn"],
	[13, "res://scenes/shas_foyer.tscn"],
	[14, "res://scenes/mosque_walkway.tscn"],
	[7, "res://scenes/sports_centre.tscn"],
	[8, "res://scenes/musolla.tscn"],
	[9, "res://scenes/musolla.tscn"],
	[10, "res://scenes/musolla.tscn"],
	[11, "res://scenes/mahallah_room.tscn"],
	[15, "res://scenes/kulliyyah_courtyard.tscn"],
	[16, "res://scenes/rain_corridor.tscn", "rain_collapse"],  # optional 3rd entry: QTEUI sequence played before the cards
	[12, "res://scenes/icc_inside.tscn"],
]

## ==========================================
## NODE REFERENCES
## ==========================================

@onready var current_room_slot: Node3D        = $"../CurrentRoom"
@onready var camera_3d: Camera3D              = $"../Camera3D"
@onready var player: Player                   = $"../Player"
@onready var answer_ui: CanvasLayer           = $"../AnswerUI"
@onready var question_card: QuestionCard      = $"../AnswerUI/QuestionCard"
@onready var hand: Hand                       = $"../AnswerUI/Hand"
@onready var results_ui: Control              = $"../ResultsUI"
@onready var world_environment: WorldEnvironment   = $"../WorldEnvironment"
@onready var directional_light: DirectionalLight3D = $"../DirectionalLight3D"
@onready var success: AudioStreamPlayer = $"../Sounds/success"
@onready var hud: GameHUD = $"../GameHUD"

## Title of the chapter the current item belongs to, for the HUD.
var _chapter_name := ""
## Act being played (a CHAPTER_TITLES entry starting "Act"); reflected on when the next act starts or the game ends.
var _act_title := ""
## Weight of each end-of-act reflection answer against in-game Negative Emotionality evidence (DRAFT).
const CHAPTER_EVAL_WEIGHT := 1.0

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	add_child(chapter_transition)
	add_child(ambience)
	hud.player = player
	results_ui.visible = false
	results_ui.restart_requested.connect(_on_restart_requested)

	# Onboarding sets the participant; running main_scene straight from the editor falls back to Guest.
	if DatabaseManager.dev_session:
		current_student_name = "DEV"
	else:
		current_student_name = DatabaseManager.participant_code if DatabaseManager.participant_id != -1 else "Guest"

	_start_new_playthrough(current_student_name)

	hand.card_answer_submitted.connect(_on_card_answer_submitted)

	current_step = 0
	_load_scenario(current_step)

## ==========================================
## 1. SESSION INITIALISATION
## ==========================================

func _start_new_playthrough(student_name: String) -> void:
	DatabaseManager.db.query_with_bindings(
		"INSERT INTO SESSION (student_name, current_scene, participant_id) VALUES (?, 1, ?);",
		[student_name, DatabaseManager.participant_id if DatabaseManager.participant_id != -1 else null])
	active_session_id = DatabaseManager.db.get_last_insert_rowid()
	DatabaseManager.active_session_id = active_session_id
	print("[TraitDeck] Session started. active_session_id = %d" % active_session_id)

## ==========================================
## 2. SCENARIO LOADING — EXPLORE PHASE
## Loads the room, teleports the player, hides the UI, and enables movement.
## The assessment phase begins only when the player reaches the ActiveWaypoint.
## This function is async to allow physics-frame deferral after teleport.
## ==========================================

func _load_scenario(step: int) -> void:
	# --- Guard: assessment complete ---
	if step >= session_timeline.size():
		push_warning("[TraitDeck] No room mapped for step=%d. Triggering completion." % step)
		success.play()
		await _reflect_on_act()
		_on_assessment_completed()
		return

	# --- Step A: Resolve scene path ---
	var item_id: int = session_timeline[step][0]
	current_item_id = item_id
	var target_scene_path: String = session_timeline[step][1]

	# --- Step B: Lock player input and freeze movement immediately ---
	# Prevents the player from moving during the transition frame.
	if player:
		player.input_enabled = false
	if player:
		player.velocity = Vector3.ZERO

	# --- Step C: Chapter transition — fade to black over the old room before swapping ---
	var chapter_title: String = CHAPTER_TITLES.get(item_id, "")
	if chapter_title.begins_with("Act"):
		await _reflect_on_act()
		_act_title = chapter_title
	if chapter_title != "":
		await chapter_transition.cover(chapter_title)

	# --- Hard-purge old room — always, even for identical scene paths.
	# remove_child + queue_free forces the PhysicsServer to flush the previous
	# room's overlap cache tables, preventing stale collision hits on reload.
	for old_child in current_room_slot.get_children():
		current_room_slot.remove_child(old_child)
		old_child.queue_free()

	# --- Step D: Load and instance new room ---
	var packed: PackedScene = load(target_scene_path) as PackedScene
	if packed == null:
		push_error("[TraitDeck] Failed to load scene: %s" % target_scene_path)
		return

	var new_room: Node = packed.instantiate()

	if not (new_room is BaseRoom):
		push_error("[TraitDeck] Scene root is not a BaseRoom: %s" % target_scene_path)
		new_room.queue_free()
		return

	current_room_slot.add_child(new_room)
	print("[TraitDeck] Loaded room: %s" % target_scene_path)

	# --- Step E: Disable the ActiveWaypoint Area3D BEFORE teleporting ---
	# This prevents the physics server from firing body_entered while the player
	# is being repositioned on top of or near the waypoint volume.
	var waypoint_area: Area3D = null
	var waypoint_node: Node = new_room.find_child("ActiveWaypoint", true, false)
	if waypoint_node:
		waypoint_area = waypoint_node.get_node_or_null("Area3D") as Area3D
	if waypoint_area:
		waypoint_area.monitoring = false
		print("[TraitDeck] ActiveWaypoint monitoring disabled for safe teleport.")

	# --- Step F: Teleport player to SpawnPoint and flush nav agent cache ---
	var spawn_node: Node3D = new_room.find_child("SpawnPoint", true, false) as Node3D
	if spawn_node:
		if player and player.has_method("teleport_to_position"):
			player.teleport_to_position(spawn_node.global_position)
			print("[TraitDeck] Player snapped to SpawnPoint: %s" % spawn_node.global_position)
	else:
		push_warning("[TraitDeck] Room '%s' is missing a 'SpawnPoint' node!" % new_room.name)

	# --- Step G: Sync camera ---
	camera_3d.setup_camera_for_room(
		new_room.camera_mode,
		new_room.custom_camera_position,
		new_room.custom_camera_rotation,
		new_room.room_bounds,
		new_room.wall_height
	)
	_set_indoor_backdrop(new_room.camera_mode == "Interior")

	# --- Step H: Await two physics frames so the PhysicsServer fully updates
	# the world matrix and clears any lingering collision overlap flags from
	# the previous room or the teleport repositioning.
	await get_tree().process_frame
	await get_tree().process_frame

	# --- Step I: Re-enable the waypoint Area3D now that the player is anchored ---
	if waypoint_area:
		waypoint_area.monitoring = true
		print("[TraitDeck] ActiveWaypoint monitoring re-enabled.")

	# --- Step J: Pre-fetch and cache question data for this item ---
	# Fetched after the physics settle so DB work doesn't block the frame deferral.
	var item_sql: String = "SELECT item_id, context_text FROM ITEM WHERE item_id = %d;" % item_id
	DatabaseManager.db.query(item_sql)

	if DatabaseManager.db.query_result.is_empty():
		push_warning("[TraitDeck] No ITEM found for item_id=%d." % item_id)
		if chapter_title != "":
			chapter_transition.reveal()
		_on_assessment_completed()
		return

	_current_question_text = DatabaseManager.db.query_result[0]["context_text"]

	var cards_sql: String = (
		"SELECT card_id, item_id, likert_value, dialogue_text, requires_item "
		+ "FROM CARD_OPTION "
		+ "WHERE item_id = %d " % item_id
		+ "ORDER BY likert_value ASC;"
	)
	DatabaseManager.db.query(cards_sql)
	_current_card_rows = DatabaseManager.db.query_result.filter(
		func(r): return r["requires_item"] == null or InventoryManager.has(r["requires_item"]))
	print("[TraitDeck] Cached %d card options for item_id=%d." % [_current_card_rows.size(), item_id])

	# --- Step K: EXPLORE PHASE — hide UI, unlock player movement ---
	answer_ui.visible = false
	if player:
		player.input_enabled = true
	TelemetryTracker.begin_room(new_room, player)

	# --- Step L: Update global lighting ---
	_process_environmental_updates()
	ambience.set_room(target_scene_path, ITEM_MOODS.get(item_id, ""))

	_update_hud(item_id, chapter_title)
	if chapter_title != "":
		chapter_transition.reveal()

func _update_hud(item_id: int, chapter_title: String) -> void:
	if chapter_title != "":
		_chapter_name = chapter_title.replace("\n", ": ")
	var beat: Array = STORY_BEATS.get(item_id, ["", "", "", "", ""])
	hud.set_status(beat[0], beat[1], beat[2], _chapter_name, beat[3])
	if beat[4] != "":
		# After the chapter card fades so the first line isn't typed behind it.
		get_tree().create_timer(1.2 if chapter_title != "" else 0.4).timeout.connect(hud.say.bind(beat[4]))

## ==========================================
## 3. ASSESS PHASE — triggered by ActiveWaypoint Area3D
## Called by BaseRoom._on_area_3d_body_entered() when the player reaches the waypoint.
## ==========================================

func _on_player_reached_waypoint() -> void:
	print("[TraitDeck] Waypoint reached — entering assessment phase for item_id=%d." % current_item_id)

	TelemetryTracker.end_room()

	# --- Lock player movement ---
	if player:
		player.input_enabled = false

	# Stop any residual navigation momentum.
	if player:
		player.velocity = Vector3.ZERO

	# --- Crisis QTEs (e.g. Haris's collapse) run before the reflection cards ---
	var entry: Array = session_timeline[current_step]
	if entry.size() > 2:
		var qte: QTEUI = QTE_SCENE.instantiate()
		add_child(qte)
		await qte.run_sequence(entry[2])
		qte.queue_free()

	# --- Show the AnswerUI ---
	answer_ui.visible = true

	# --- Slide the QuestionCard in with cached question data ---
	if question_card:
		var haris: String = TraitProfile.haris_line(current_item_id, _scores())
		question_card.slide_in_from_right(_current_question_text + ("\n\n" + haris if haris != "" else ""), current_step + 1)

	# --- Populate the card hand with cached answer options ---
	hand.populate_hand_with_choices(_current_card_rows)

## ==========================================
## 4. ANSWER SUBMISSION HANDLER
## ==========================================

func _on_card_answer_submitted(card: CardUI) -> void:
	print("[TraitDeck] Card submitted → card_db_id=%d | item_id=%d | likert_value=%d"
		% [card.card_db_id, current_item_id, card.likert_value])

	_save_response(card.card_db_id)
	_advance_to_next_scenario()

## Async advance: slide the QuestionCard out, then load the next scenario.
func _advance_to_next_scenario() -> void:
	if question_card:
		question_card.slide_out_to_left()
		await question_card.slide_out_finished

	current_step += 1
	_load_scenario(current_step)

## ==========================================
## 5. DATABASE WRITE
## ==========================================

func _save_response(played_card_id: int) -> void:
	if active_session_id == -1:
		push_error("[TraitDeck] Cannot save response: no active session.")
		return

	var sql: String = (
		"INSERT INTO PLAYER_RESPONSE (session_id, card_id) VALUES (%d, %d);"
		% [active_session_id, played_card_id]
	)
	DatabaseManager.db.query(sql)
	print("[TraitDeck] Saved response → session_id=%d, card_id=%d" % [active_session_id, played_card_id])

	# --- Telemetry (query_result is overwritten by each query, so copy it) ---
	var db = DatabaseManager.db
	var meta := {"card_id": played_card_id, "item_id": current_item_id}
	db.query_with_bindings("SELECT d.name AS name, e.value AS value FROM CARD_EFFECT e JOIN DOMAIN d ON e.domain_id = d.domain_id WHERE e.card_id = ?;", [played_card_id])
	var effects: Array = db.query_result.duplicate()
	for e in effects:
		DatabaseManager.log_event(e["name"], "card_choice", float(e["value"]), 1.0, meta)
	db.query_with_bindings("SELECT d.name AS name, i.is_reverse AS is_reverse, c.likert_value AS likert, c.requires_item AS req FROM CARD_OPTION c JOIN ITEM i ON c.item_id = i.item_id JOIN DOMAIN d ON i.domain_id = d.domain_id WHERE c.card_id = ?;", [played_card_id])
	if not db.query_result.is_empty():
		var r: Dictionary = db.query_result[0]
		if effects.is_empty():
			var likert: int = int(r["likert"])
			DatabaseManager.log_event(r["name"], "card_choice", float(6 - likert if int(r["is_reverse"]) == 1 else likert), 1.0, meta)
		if r["req"] != null:
			InventoryManager.consume(r["req"])

	_process_environmental_updates()

## End-of-act reflection (post-chapter evaluation) for the act that just finished.
func _reflect_on_act() -> void:
	if _act_title == "":
		return
	var finished := _act_title
	_act_title = ""
	await ChapterEval.open(get_tree(), finished, CHAPTER_EVAL_WEIGHT)

## ==========================================
## 6. ASSESSMENT COMPLETION
## ==========================================

func _on_assessment_completed() -> void:
	print("[TraitDeck] *** Assessment complete! All %d items answered. ***" % session_timeline.size())

	TelemetryTracker.finish()

	var extraversion: float      = _get_domain_average("Extraversion")
	var neuroticism: float       = _get_domain_average("Negative Emotionality")
	var agreeableness: float     = _get_domain_average("Agreeableness")
	var conscientiousness: float = _get_domain_average("Conscientiousness")
	var openness: float          = _get_domain_average("Open-Mindedness")

	print("[TraitDeck] Final scores → E:%.2f N:%.2f A:%.2f C:%.2f O:%.2f"
		% [extraversion, neuroticism, agreeableness, conscientiousness, openness])

	results_ui.display_scores(extraversion, neuroticism, agreeableness, conscientiousness, openness)

	# item_id -> likert of the card chosen this session, for story-moment lines.
	var choices := {}
	DatabaseManager.db.query_with_bindings("SELECT c.item_id AS item_id, c.likert_value AS likert FROM PLAYER_RESPONSE pr JOIN CARD_OPTION c ON pr.card_id = c.card_id WHERE pr.session_id = ?;", [active_session_id])
	for row in DatabaseManager.db.query_result:
		choices[int(row["item_id"])] = int(row["likert"])
	var scores := _scores()
	results_ui.display_profile(TraitProfile.archetype(scores), TraitProfile.summary(scores, choices))

	answer_ui.visible  = false
	hud.visible = false
	results_ui.visible = true

## ==========================================
## 7. RESTART HANDLER
## ==========================================

func _on_restart_requested() -> void:
	print("[TraitDeck] Restart requested. Resetting session...")

	results_ui.visible = false
	answer_ui.visible  = false
	hud.visible = true

	InventoryManager.clear()
	TelemetryTracker.reset()
	_start_new_playthrough(current_student_name)

	current_step = 0
	_load_scenario(current_step)

## ==========================================
## 8. REAL-TIME BFI-2 CALCULATIONS
## ==========================================

func _get_domain_average(domain_name: String) -> float:
	return DatabaseManager.get_domain_score(domain_name)

## ==========================================
## 9. GLOBAL LIGHTING — Extraversion-driven
## ==========================================

## Story moods override the trait-driven lighting for key beats (doc: Act I cool morning,
## first dinner golden hour, Thursday storm, sunlit Bai'ah). Keyed by ITEM id.
const ITEM_MOODS := {1: "act1", 2: "act1", 3: "act1", 8: "act1", 9: "act1", 10: "act1",
	5: "golden", 16: "storm", 12: "bright"}
const MOOD_LIGHT := {
	"act1":   [Color(0.62, 0.72, 0.9), 0.7],
	"golden": [Color(1.0, 0.8, 0.55), 1.1],
	"storm":  [Color(0.35, 0.42, 0.55), 0.35],
	"bright": [Color(1.0, 0.93, 0.78), 1.6],
}

func _scores() -> Dictionary:
	var s := {}
	for d in TraitProfile.DOMAINS:
		s[d] = _get_domain_average(d)
	return s

## Indoor rooms show a dark backdrop instead of the sky beyond their walls.
func _set_indoor_backdrop(indoor: bool) -> void:
	if world_environment and world_environment.environment:
		var env := world_environment.environment
		env.background_mode = Environment.BG_COLOR if indoor else Environment.BG_SKY
		env.background_color = Palette.ESPRESSO

func _process_environmental_updates() -> void:
	var mood: String = ITEM_MOODS.get(current_item_id, "")
	if world_environment and world_environment.environment:
		world_environment.environment.fog_enabled = mood == "storm"
		world_environment.environment.fog_density = 0.04
		var sky := world_environment.environment.sky
		if sky and sky.sky_material is ShaderMaterial:
			(sky.sky_material as ShaderMaterial).set_shader_parameter("overcast", 1.0 if mood == "storm" else 0.0)
	WindSway.set_strength(3.0 if mood == "storm" else 1.0)  # monsoon gusts bend the trees harder
	if not directional_light:
		return

	if mood != "":
		directional_light.light_color = MOOD_LIGHT[mood][0]
		directional_light.light_energy = MOOD_LIGHT[mood][1]
	else:
		# Act II: Extraversion warms the hue, Negative Emotionality dims it.
		var e_blend: float = clampf((_get_domain_average("Extraversion") - 1.0) / 4.0, 0.0, 1.0)
		var n_blend: float = clampf((_get_domain_average("Negative Emotionality") - 1.0) / 4.0, 0.0, 1.0)
		directional_light.light_color = Color(0.6, 0.75, 1.0).lerp(Color(1.0, 0.85, 0.6), e_blend)
		directional_light.light_energy = lerp(0.5, 1.5, e_blend) * lerp(1.1, 0.75, n_blend)

	print("[TraitDeck] Lighting → mood=%s | color=%s | energy=%.2f"
		% [mood if mood != "" else "traits", directional_light.light_color, directional_light.light_energy])
