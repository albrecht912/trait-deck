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

@onready var chapter_transition: ChapterTransition = preload("res://scenes/ui/chapter_transition.tscn").instantiate()
var ambience := Ambience.new()
var lighting := ReactiveLighting.new()

## Active player name — resolved from the database on _ready().
var current_student_name: String = ""

## Cached question text for the current item — populated in _load_scenario()
## and consumed in _on_player_reached_waypoint().
var _current_question_text: String = ""
var _current_card_rows: Array      = []
## card_id of the card just played, for the NPC's reply (Story.RESPONSES).
var _played_card_id: int = 0

## ==========================================
## PROGRESSION — the whole flow lives in scenes/story.gd
## ==========================================

var steps: Array[Dictionary] = Story.STEPS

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
## Act being played (a Story step "title" starting "Act"); reflected on when the next act starts or the game ends.
var _act_title := ""
## Weight of each end-of-act reflection answer against in-game Negative Emotionality evidence (DRAFT).
const CHAPTER_EVAL_WEIGHT := 1.0

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	add_child(chapter_transition)
	add_child(ambience)
	add_child(lighting)
	lighting.setup(directional_light, world_environment.environment)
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
	if step >= steps.size():
		print("[TraitDeck] Story finished at step=%d." % step)
		success.play()
		await _reflect_on_act()
		_on_assessment_completed()
		return

	# --- Step A: Resolve scene path ---
	var story: Dictionary = steps[step]
	var item_id: int = story.get("item", 0)
	current_item_id = item_id
	var target_scene_path: String = story["room"]

	# --- Step B: Lock player input and freeze movement immediately ---
	# Prevents the player from moving during the transition frame.
	if player:
		player.input_enabled = false
	if player:
		player.velocity = Vector3.ZERO

	# --- Step C: Chapter transition — fade to black over the old room before swapping ---
	var chapter_title: String = story.get("title", "")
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
	var new_room: Node = _instance_room(target_scene_path)
	if new_room == null:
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
	# Cutscene-only steps (item 0) have no cards.
	_current_question_text = ""
	_current_card_rows = []
	if item_id != 0:
		_fetch_cards(item_id)

	# --- Step K: lighting, HUD and the chapter card come off ---
	lighting.begin_room(new_room, player)
	_process_environmental_updates()
	ambience.set_room(target_scene_path, story.get("mood", ""))
	_update_hud(story, chapter_title)
	if chapter_title != "":
		await chapter_transition.reveal()
	await _cutscene(_lines(story, "intro"))
	_say_arrival(story)

	# --- Step L: EXPLORE PHASE — hide UI, unlock player movement ---
	answer_ui.visible = false
	if player:
		player.input_enabled = true
	TelemetryTracker.begin_room(new_room, player)

func _fetch_cards(item_id: int) -> void:
	var item_sql: String = "SELECT item_id, context_text FROM ITEM WHERE item_id = %d;" % item_id
	DatabaseManager.db.query(item_sql)

	if DatabaseManager.db.query_result.is_empty():
		push_error("[TraitDeck] No ITEM found for item_id=%d (check data/seed.json)." % item_id)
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
	_current_card_rows.shuffle()  # the doc lists the anxious option last; shuffle so order can't cue it
	print("[TraitDeck] Cached %d card options for item_id=%d." % [_current_card_rows.size(), item_id])

## Loads a room outside _load_scenario(): that coroutine is often still waiting (on a cutscene)
## when the player quits, and a PackedScene or script-typed local held in it crashes Godot on
## exit. Keep its locals to plain data and built-in node types for the same reason.
func _instance_room(path: String) -> Node:
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("[TraitDeck] Failed to load scene: %s" % path)
		return null
	var room := packed.instantiate()
	if not (room is BaseRoom):
		push_error("[TraitDeck] Scene root is not a BaseRoom: %s" % path)
		room.free()
		return null
	return room

## Plays cutscene lines with the HUD tucked away (the letterbox bars would cut across it).
func _cutscene(lines: Array) -> Signal:
	# Returns the signal for the caller to await instead of awaiting it here (the old static
	# CutsceneUI.play did): a coroutine still waiting at quit that holds a script-typed local such
	# as `ui` crashes Godot on exit. See also _instance_room().
	if lines.is_empty():
		return get_tree().process_frame
	hud.visible = false
	lighting.set_cutscene(true)
	var ui := CutsceneUI.new()
	ui._lines = lines
	ui.finished.connect(_end_cutscene.bind(ui), CONNECT_ONE_SHOT)
	get_tree().root.add_child(ui)
	return ui.finished

## One speech bubble over the NPC node named `speaker` in the current room. Returns the signal to
## await (not a coroutine, for the same exit-crash reason as _cutscene).
func _npc_say(speaker: String, text: String) -> Signal:
	var npc := current_room_slot.find_child(speaker, true, false) as Node3D
	if npc == null:
		push_warning("[TraitDeck] No NPC named '%s' in this room for the reply: %s" % [speaker, text])
		return get_tree().process_frame
	var bubble := SpeechBubble.new()
	bubble.target = npc
	bubble.text = text
	bubble.finished.connect(bubble.queue_free, CONNECT_ONE_SHOT)
	get_tree().root.add_child(bubble)
	return bubble.finished

func _end_cutscene(ui: CutsceneUI) -> void:
	ui.queue_free()
	lighting.set_cutscene(false)
	hud.visible = true

## The step's cutscene lines that apply to the current bag ("has:<item>" / "not:<item>").
func _lines(story: Dictionary, key: String) -> Array:
	return story.get(key, []).filter(func(l: Array) -> bool:
		if l.size() < 3:
			return true
		var cond: String = l[2]
		var held := InventoryManager.has(cond.get_slice(":", 1))
		return held if cond.begins_with("has:") else not held)

func _update_hud(story: Dictionary, chapter_title: String) -> void:
	if chapter_title != "":
		_chapter_name = chapter_title.replace("\n", ": ")
	var beat: Array = story.get("beat", ["", "", "", "", ""])
	hud.set_status(beat[0], beat[1], beat[2], _chapter_name, beat[3])

## The arrival monologue, once the chapter card and intro cutscene are gone.
func _say_arrival(story: Dictionary) -> void:
	var line: String = story.get("beat", ["", "", "", "", ""])[4]
	if line != "":
		get_tree().create_timer(0.4).timeout.connect(func():
			hud.say(line)
			Voice.speak("YOU", line))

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

	var story: Dictionary = steps[current_step]
	await _cutscene(_lines(story, "pre"))

	# --- Crisis QTEs (e.g. Haris's collapse) run before the reflection cards ---
	if story.has("qte"):
		var qte: QTEUI = QTE_SCENE.instantiate()
		add_child(qte)
		lighting.set_crisis(true)
		await qte.run_sequence(story["qte"])
		lighting.set_crisis(false)  # warm relief as he comes round
		qte.queue_free()
		await _cutscene(_lines(story, "after_qte"))

	# Cutscene-only step: no cards, straight on.
	if current_item_id == 0:
		await _cutscene(_lines(story, "post"))
		current_step += 1
		_load_scenario(current_step)
		return

	# --- Show the AnswerUI ---
	answer_ui.visible = true

	# --- Slide the QuestionCard in with cached question data ---
	if question_card:
		var haris: String = TraitProfile.haris_line(current_item_id, _scores())
		var number := steps.slice(0, current_step + 1).filter(func(st): return st.get("item", 0) != 0).size()
		question_card.slide_in_from_right(_current_question_text + ("\n\n" + haris if haris != "" else ""), number)
		Voice.speak("", _current_question_text)
		Voice.queue("", haris)

	# --- Populate the card hand with cached answer options ---
	hand.populate_hand_with_choices(_current_card_rows)

## ==========================================
## 4. ANSWER SUBMISSION HANDLER
## ==========================================

func _on_card_answer_submitted(card: CardUI) -> void:
	Voice.stop()
	print("[TraitDeck] Card submitted → card_db_id=%d | item_id=%d | slot=%d"
		% [card.card_db_id, current_item_id, card.likert_value])

	_played_card_id = card.card_db_id
	_save_response(card.card_db_id)
	_advance_to_next_scenario()

## Async advance: slide the QuestionCard out, then load the next scenario.
func _advance_to_next_scenario() -> void:
	if question_card:
		question_card.slide_out_to_left()
		await question_card.slide_out_finished
	answer_ui.visible = false
	for line: Array in _lines({"reply": Story.RESPONSES.get(_played_card_id, [])}, "reply"):
		await _npc_say(line[0], line[1])
	await _cutscene(_lines(steps[current_step], "post"))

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
	# "shown" = card ids in the order dealt, for checking order effects later.
	var meta := {"card_id": played_card_id, "item_id": current_item_id,
		"shown": _current_card_rows.map(func(r): return int(r["card_id"]))}
	db.query_with_bindings("SELECT d.name AS name, e.value AS value FROM CARD_EFFECT e JOIN DOMAIN d ON e.domain_id = d.domain_id WHERE e.card_id = ?;", [played_card_id])
	var effects: Array = db.query_result.duplicate()
	for e in effects:
		DatabaseManager.log_event(e["name"], "card_choice", float(e["value"]), 1.0, meta)
	db.query_with_bindings("SELECT d.name AS name, i.is_reverse AS is_reverse, c.likert_value AS likert, c.requires_item AS req, c.grants_item AS grants FROM CARD_OPTION c JOIN ITEM i ON c.item_id = i.item_id JOIN DOMAIN d ON i.domain_id = d.domain_id WHERE c.card_id = ?;", [played_card_id])
	if not db.query_result.is_empty():
		var r: Dictionary = db.query_result[0]
		if effects.is_empty():
			var likert: int = int(r["likert"])
			DatabaseManager.log_event(r["name"], "card_choice", float(6 - likert if int(r["is_reverse"]) == 1 else likert), 1.0, meta)
		if r["req"] != null:
			InventoryManager.consume(r["req"])
		if r["grants"] != null:
			InventoryManager.add(r["grants"])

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
	print("[TraitDeck] *** Assessment complete! All %d story steps played. ***" % steps.size())

	TelemetryTracker.finish()

	var extraversion: float      = _get_domain_average("Extraversion")
	var neuroticism: float       = _get_domain_average("Negative Emotionality")
	var agreeableness: float     = _get_domain_average("Agreeableness")
	var conscientiousness: float = _get_domain_average("Conscientiousness")
	var openness: float          = _get_domain_average("Open-Mindedness")

	print("[TraitDeck] Final scores → E:%.2f N:%.2f A:%.2f C:%.2f O:%.2f"
		% [extraversion, neuroticism, agreeableness, conscientiousness, openness])

	results_ui.display_scores(extraversion, neuroticism, agreeableness, conscientiousness, openness)

	# Cards chosen this session, for story-moment lines.
	var choices: Array[int] = []
	DatabaseManager.db.query_with_bindings("SELECT card_id FROM PLAYER_RESPONSE WHERE session_id = ?;", [active_session_id])
	for row in DatabaseManager.db.query_result:
		choices.append(int(row["card_id"]))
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
## 9. GLOBAL LIGHTING — scenes/reactive_lighting.gd (traits, story moments, the player)
## ==========================================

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
	var mood: String = steps[current_step].get("mood", "") if current_step < steps.size() else ""
	if world_environment and world_environment.environment:
		world_environment.environment.fog_enabled = mood == "storm"
		world_environment.environment.fog_density = 0.04
		var sky := world_environment.environment.sky
		if sky and sky.sky_material is ShaderMaterial:
			(sky.sky_material as ShaderMaterial).set_shader_parameter("overcast", 1.0 if mood == "storm" else 0.0)
	WindSway.set_strength(3.0 if mood == "storm" else 1.0)  # monsoon gusts bend the trees harder
	lighting.set_scores(_scores(), mood)
