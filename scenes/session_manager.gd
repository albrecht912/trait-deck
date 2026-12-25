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
## True from the waypoint until the next room loads, so walking back over the marker
## (free while a story "gate" lets the player look for something) can't start it twice.
var _assessing := false

const TALK_TARGET := preload("res://scenes/talk_target.gd")
const FOLLOWER := preload("res://scenes/follower.gd")
const QUEUE_GAP := Vector3(0, 0, 0.75)  # one place in a story "queue"
const QUEUE_SERVE_SECS := 1.6
const QUEUE_WALK_SPEED := 1.3
const SEAT_LIFT := 0.17
const FLOOR_SIT := -0.27  # cross the legs out on the carpet: hips down to the floor
const CLAP_SFX := preload("res://sounds/sfx/clap.wav")  # feet above the floor when sitting on a cafe stool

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
const QUIZ_SCRIPT := preload("res://scenes/ui/quiz_ui.gd")
@onready var hud: GameHUD = $"../GameHUD"

## Title of the chapter the current item belongs to, for the HUD.
var _chapter_name := ""
## Act being played (a Story step "title" starting "Act"); reflected on when the next act starts or the game ends.
var _act_title := ""
## The card tutorial shows over the first hand only.
var _cards_taught := false
## Weight of each end-of-act reflection answer against in-game Negative Emotionality evidence.
const CHAPTER_EVAL_WEIGHT := 0.5

## ==========================================
## LIFECYCLE
## ==========================================

func _ready() -> void:
	add_child(chapter_transition)
	add_child(ambience)
	add_child(lighting)
	lighting.setup(directional_light, world_environment.environment)
	hud.player = player
	hud.hand = hand
	results_ui.visible = false
	results_ui.restart_requested.connect(_on_restart_requested)

	# Onboarding sets the participant; running main_scene straight from the editor falls back to Guest.
	if DatabaseManager.dev_session:
		current_student_name = "DEV"
	else:
		current_student_name = DatabaseManager.participant_id if DatabaseManager.participant_id else "Guest"

	_start_new_playthrough(current_student_name)

	hand.card_answer_submitted.connect(_on_card_answer_submitted)

	current_step = DatabaseManager.dev_start_step if DatabaseManager.dev_session else 0
	if current_step > 0:  # dev chapter picker: as if the steps before had been played
		_chapter_name = Story.chapter_at(current_step)
		_act_title = Story.act_before(current_step)
	_load_scenario(current_step)

## ==========================================
## 1. SESSION INITIALISATION
## ==========================================

## Whose playthrough this is; null for DEV and Guest runs.
func _participant() -> Variant:
	return null if DatabaseManager.dev_session or DatabaseManager.participant_id == "" else DatabaseManager.participant_id

func _start_new_playthrough(student_name: String) -> void:
	DatabaseManager.db.query_with_bindings(
		"INSERT INTO SESSION (student_name, current_scene, participant_id) VALUES (?, 1, ?);",
		[student_name, _participant()])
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
		await chapter_transition.cover("", 0.0, Color("ffd9a0"))  # the screen warms into the results
		_on_assessment_completed()
		chapter_transition.reveal()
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
	var fade: bool = chapter_title != "" or story.get("fade", false)
	if fade:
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
	_assessing = false
	_spawn_cast(new_room, story.get("cast", {}))
	_spawn_props(new_room, story.get("props", {}))
	if story.has("rows"):
		new_room.get_node("PrayerRows").fill(story["rows"]["fill"], story["rows"].get("empty", []), story["rows"].get("stand", ""))
	var formal: bool = story.get("dress", "") == "formal"
	DressCode.apply(new_room, formal)
	DressCode.apply(player, formal)
	_place_nodes(new_room, story.get("place", {}))
	for who: String in story.get("hide", []):
		(new_room.find_child(who, true, false) as Node3D).visible = false
	_follow(new_room, story)
	if story.has("midway"):
		(new_room.find_child(story["midway"]["trigger"], true, false) as Area3D).body_entered.connect(
			_on_midway_entered.bind(new_room, story["midway"]))
	if story.has("talk"):
		var talk: Node3D = TALK_TARGET.new()
		new_room.find_child(story["talk"], true, false).add_child(talk)
		talk.talked.connect(_on_player_reached_waypoint)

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
		var spawn: Array = story.get("spawn", [])
		var spawn_at: Vector3 = new_room.to_global(spawn[0]) if spawn else spawn_node.global_position
		if player and player.has_method("teleport_to_position"):
			player.teleport_to_position(spawn_at)
			player.visible = true  # a story "moves" walk may have hidden or seated the player
			player.remove_meta("seat_lift")
			player.set_physics_process(true)
			if spawn.size() > 1:
				player.rotation.y = deg_to_rad(spawn[1])
			# Whatever they carried stays in the last scene, unless this step starts them with something.
			player._anim.set_meta("gait", story.get("gait", ""))
			CharacterAnimator.set_walking(player._anim, false)
			if spawn.size() > 2:  # "sit" / "floor": already sitting when the scene opens
				player.set_physics_process(false)
				_sit_down(player, player._anim, FLOOR_SIT if spawn[2] == "floor" else SEAT_LIFT, spawn[1])
			print("[TraitDeck] Player snapped to: %s" % spawn_at)
	else:
		push_warning("[TraitDeck] Room '%s' is missing a 'SpawnPoint' node!" % new_room.name)

	# --- Step G: Sync camera ---
	camera_3d.setup_camera_for_room(
		new_room.camera_mode,
		new_room.custom_camera_position,
		new_room.custom_camera_rotation,
		story.get("view", new_room.room_bounds),
		new_room.wall_height,
		story.has("view")
	)
	var opening: Array = story.get("shots", {}).get("start", [])
	if opening:
		camera_3d.start_shot(new_room.to_global(opening[0]), new_room.to_global(opening[1]))
	_set_indoor_backdrop(new_room.camera_mode == "Interior" and not new_room.outdoor)

	# --- Step H: Await two physics frames so the PhysicsServer fully updates
	# the world matrix and clears any lingering collision overlap flags from
	# the previous room or the teleport repositioning.
	await get_tree().process_frame
	await get_tree().process_frame

	# --- Step I: Re-enable the waypoint Area3D now that the player is anchored ---
	if waypoint_area and not story.has("talk"):  # "talk" steps start on E, not on arrival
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
	lighting.begin_room(new_room, player, story.get("mood", ""))
	_process_environmental_updates()
	ambience.set_room(target_scene_path, story.get("mood", ""))
	Music.play(story.get("music", ""))
	_update_hud(story, chapter_title)
	if opening.size() > 2:  # drifting as the scene opens
		camera_3d.pan(new_room.to_global(opening[2]), new_room.to_global(opening[3]), opening[4])
	if fade:
		await chapter_transition.reveal()
	if story.has("opening"):
		await _play_moves(new_room, story["opening"])
		player.set_physics_process(not story.get("auto", false))
	await _cutscene(_lines(story, "intro"))
	if opening and not story.get("auto", false):  # free to walk: down behind the player
		camera_3d.release()
	await _run_offers(story, "intro")
	_say_arrival(story)

	# --- Step L: EXPLORE PHASE — hide UI, unlock player movement ---
	answer_ui.visible = false
	TelemetryTracker.begin_room(new_room, player)
	if story.get("auto", false):  # scripted scene: no walk, straight to the waypoint beat
		if waypoint_node:
			waypoint_node.visible = false  # no destination to point at
		if story.has("queue"):
			await _play_queue(new_room, story["queue"])
		_on_player_reached_waypoint()
	elif player:
		player.input_enabled = true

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
	for row in _current_card_rows:  # its strongest trait (highest value, then first listed), for the card's corner colour
		DatabaseManager.db.query_with_bindings("SELECT domain_id FROM CARD_EFFECT WHERE card_id = ? ORDER BY value DESC, rowid LIMIT 1;", [row["card_id"]])
		for effect in DatabaseManager.db.query_result:
			row["top_trait"] = effect["domain_id"]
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
	return SpeechBubble.say(npc, speaker, text).finished

## The story ends on the sunset, not on "Find Haris": the HUD stays off once they are found.
func _last_scene() -> bool:
	return _assessing and current_step == steps.size() - 1

func _end_cutscene(ui: CutsceneUI) -> void:
	ui.queue_free()
	lighting.set_cutscene(false)
	hud.visible = not _last_scene()

## The step's cutscene lines that apply right now: "has:<item>" / "not:<item>" check the bag,
## "card:<id>,<id>" the card just played.
func _lines(story: Dictionary, key: String) -> Array:
	return story.get(key, []).filter(func(l: Array) -> bool:
		return l.size() < 3 or _cond_ok(l[2]))

func _cond_ok(cond: String) -> bool:
	var arg := cond.get_slice(":", 1)
	if cond.begins_with("card:"):
		return Array(arg.split(",")).has(str(_played_card_id))
	return InventoryManager.has(arg) == cond.begins_with("has:")

## Story "offers" (see Story): a Yes/No prompt to use a held item, at "intro" (after the intro
## cutscene) or "card" (after a matching card). Yes logs its effects and uses the item up.
func _run_offers(story: Dictionary, at: String) -> void:
	for offer: Dictionary in story.get("offers", []):
		if offer["at"] != at or not InventoryManager.has(offer["item"]):
			continue
		if offer.has("cards") and not offer["cards"].has(_played_card_id):
			continue
		var yes: bool = await ItemPopup.choice(get_tree(), InventoryManager.ITEMS[offer["item"]], offer["ask"], offer["yes"], offer["no"])
		DatabaseManager.log_effects(offer.get("effects" if yes else "no_effects", {}), "item_offer",
			{"item": offer["item"], "used": yes, "item_id": current_item_id})
		if yes and offer.has("gait"):
			player._anim.set_meta("gait", offer["gait"])
			CharacterAnimator.set_walking(player._anim, false)
		if yes:
			InventoryManager.consume(offer["item"])
		await _cutscene(offer.get("yes_lines" if yes else "no_lines", []))

## Story "gate" (see Story): before the story goes on, the player must find something in the
## room: pick up gate["need"], or press E on the POI gate["poi"]. Skipped when gate["skip_if"]
## (or "need") is already held, or the played card isn't in gate["cards"].
func _run_gate(story: Dictionary, at: String) -> void:
	var gate: Dictionary = story.get("gate", {})
	if gate.get("at", "") != at:
		return
	if gate.has("cards") and not gate["cards"].has(_played_card_id):
		return
	var need: String = gate.get("need", "")
	if InventoryManager.has(gate.get("skip_if", need)) and gate.get("skip_if", need) != "":
		if gate.has("back") and story.get("interlude", {}).has(_played_card_id):
			await _cut_back(story)
		return
	var poi: String = gate.get("poi", "")
	var found := [false]
	var on_poi := func(id: String): found[0] = found[0] or id == poi
	if poi != "":
		TelemetryTracker.poi_interacted.connect(on_poi)
	await _cutscene(_lines(gate, "lines"))
	var beat: Array = story.get("beat", ["", "", "", "", ""])
	hud.set_status(beat[0], beat[1], beat[2], _chapter_name, gate["objective"])
	var room := current_room_slot.get_child(0) if gate.has("back") else null
	camera_3d.release(room == null)  # up from any close-up to go and look
	player.set_physics_process(true)
	if room:  # companion in tow
		_follow(room, story)
	player.input_enabled = true
	while not (found[0] or (need != "" and InventoryManager.has(need))):
		await get_tree().create_timer(0.2).timeout
	if poi != "":
		TelemetryTracker.poi_interacted.disconnect(on_poi)
		if gate.has("read"):
			player.input_enabled = false
			await _play_moves(current_room_slot.get_child(0), gate["read"])
		else:
			await get_tree().create_timer(4.0).timeout  # let the board's text be read
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	hud.set_status(beat[0], beat[1], beat[2], _chapter_name, beat[3])
	if room:
		await _cut_back(story)

## Fades to black (over the card's "interlude" text, if any) and back with everyone at the gate's "back" spots.
func _cut_back(story: Dictionary) -> void:
	var room := current_room_slot.get_child(0)
	var back: Array = story["gate"]["back"]
	var interlude: Array = story.get("interlude", {}).get(_played_card_id, [""])
	await chapter_transition.cover(interlude[0], 2.5)
	var follower := room.find_child("Follower", true, false)
	if follower:
		follower.free()
	for b: Array in back:
		var n: Node3D = player if b[0] == "Player" else room.find_child(b[0], true, false)
		var to: Vector3 = room.to_global(b[1])
		n.global_position = Vector3(to.x, n.global_position.y, to.z)
	if interlude.size() > 1:
		(room.find_child(interlude[1], true, false) as Node3D).visible = true
	await _play_moves(room, [back.map(func(b: Array) -> Array: return [b[0], [], b[2], b[3]])])
	_shot(story, _played_card_id)
	await chapter_transition.reveal()

## Story "follow" (see Story): the companion walks beside the player until they reach the waypoint.
func _follow(room: Node, story: Dictionary) -> void:
	if story.has("follow"):
		var follower: Node = FOLLOWER.new()
		follower.name = "Follower"
		follower.player = player
		room.find_child(story["follow"], true, false).add_child(follower)

## Story "cast" (see Story): extra characters for this step, placed relative to the waypoint.
## Skips any name the room already has. Not carved out of the navmesh, so the player can walk
## through them. shortcut: placed by offset only; give them real spots in L2 (level design).
func _spawn_cast(room: Node, cast: Dictionary) -> void:
	var waypoint := room.find_child("ActiveWaypoint", true, false) as Node3D
	var origin: Vector3 = waypoint.position if waypoint else Vector3.ZERO
	for who: String in cast:
		if room.find_child(who, true, false):
			continue
		var model: String = cast[who][0]
		var actor := (load("res://assets/characters/%s.glb" % model) as PackedScene).instantiate() as Node3D
		actor.name = who
		actor.position = origin + cast[who][1]
		actor.rotation.y = deg_to_rad(cast[who][2]) if cast[who].size() > 2 else 0.0
		room.add_child(actor)
		FloorSnap.snap(actor, actor)
		actor.set_meta("anim", CharacterAnimator.attach(actor))
		if cast[who].size() > 3 and cast[who][3].begins_with("gait:"):
			actor.get_meta("anim").set_meta("gait", cast[who][3].trim_prefix("gait:"))
			CharacterAnimator.set_walking(actor.get_meta("anim"), false)
		elif cast[who].size() > 3 and cast[who][3].begins_with("pose:"):
			CharacterAnimator.pose(actor.get_meta("anim"), StringName(cast[who][3].trim_prefix("pose:")))
		elif cast[who].size() > 3:
			_seat_cast(actor, FLOOR_SIT if cast[who][3] == "floor" else SEAT_LIFT, cast[who][2])

## Story "props" (see Story): small things from scenes/props set down for this step.
func _spawn_props(room: Node, props: Dictionary) -> void:
	for id: String in props:
		var prop := (load("res://scenes/props/%s.tscn" % props[id][0]) as PackedScene).instantiate() as Node3D
		prop.name = id
		prop.position = props[id][1]
		prop.rotation.y = deg_to_rad(props[id][2]) if props[id].size() > 2 else 0.0
		prop.visible = props[id].size() < 4  # a fourth entry keeps it hidden until ["Show", id]
		room.add_child(prop)

## Story "queue" (see Story): students lined up ahead of the player at the counter. Each is served
## in turn, then walks to the exit and despawns while the line, player included, shuffles up.
func _play_queue(room: Node3D, q: Dictionary) -> void:
	var front: Vector3 = room.to_global(q["front"])
	var line: Array[Node3D] = []
	for i in q["models"].size():
		var s := (load("res://assets/characters/%s.glb" % q["models"][i]) as PackedScene).instantiate() as Node3D
		room.add_child(s)
		s.global_position = front + QUEUE_GAP * i
		s.rotation.y = PI  # facing the counter (-Z)
		s.set_meta("anim", CharacterAnimator.attach(s))
		line.append(s)
	player.set_physics_process(false)  # walked by the tweens below; input is off in "auto" steps
	player.set_meta("anim", player._anim)
	line.append(player)
	while line.size() > 1:
		await get_tree().create_timer(QUEUE_SERVE_SECS).timeout
		var served: Node3D = line.pop_front()
		_queue_walk(served, room.to_global(q["exit"])).finished.connect(served.queue_free)
		var shuffle: Tween
		for k in line.size():
			shuffle = _queue_walk(line[k], front + QUEUE_GAP * k)
		await shuffle.finished
	player.set_physics_process(true)

func _queue_walk(n: Node3D, to: Vector3) -> Tween:
	var anim: AnimationPlayer = n.get_meta("anim")
	var off := Vector3(to.x - n.global_position.x, 0.0, to.z - n.global_position.z)
	n.rotation.y = atan2(off.x, off.z)
	CharacterAnimator.set_walking(anim, true)
	var t := n.create_tween()  # dies with n: a student still walking out when the room is swapped
	t.tween_property(n, "global_position", Vector3(to.x, n.global_position.y, to.z), off.length() / QUEUE_WALK_SPEED)
	t.tween_callback(func() -> void:
		CharacterAnimator.set_walking(anim, false)
		n.rotation.y = PI)
	return t

## Story "midway" (see Story): crossing the trigger on the way stops the player for a scripted
## beat: its moves play (a "follow" character stops following), then everyone walks on together.
func _on_midway_entered(body: Node3D, room: Node3D, m: Dictionary) -> void:
	if body != player or room.has_meta("midway_done"):
		return
	room.set_meta("midway_done", true)
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)  # its own idle/walk switching would fight the scripted walk
	var follower := room.find_child("Follower", true, false)
	if follower:
		follower.paused = true
	await _play_moves(room, m["moves"])
	camera_3d.release()
	player.set_physics_process(true)
	if follower:
		follower.paused = false  # its walk/idle switching ends the lean
	player.input_enabled = true

## ["Claps", [who, ...], times] in story moves: everyone listed ("Player" too) claps in sync while the
## clap sound plays on each beat, then goes back to sitting or standing.
func _play_claps(room: Node3D, who_claps: Array, times: int) -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = CLAP_SFX
	add_child(sfx)
	var people: Array = who_claps.map(func(who: String) -> Node3D: return player if who == "Player" else room.find_child(who, true, false))
	for n: Node3D in people:
		CharacterAnimator.clap(n.get_meta("anim"), n.has_meta("seat_lift"))
	for k in times:
		await get_tree().create_timer(CharacterAnimator.CLAP_HIT if k == 0 else CharacterAnimator.CLAP_BEAT).timeout
		sfx.play()
	await get_tree().create_timer(CharacterAnimator.CLAP_BEAT).timeout
	for n: Node3D in people:
		if n.has_meta("seat_lift"):
			CharacterAnimator.sit(n.get_meta("anim"))
		else:
			CharacterAnimator.set_walking(n.get_meta("anim"), false)
	sfx.queue_free()

## Story "moves" (see Story): after the card, characters walk paths in phases; everyone in a
## phase walks at once. A walk ends "sit" (onto a stool, facing yaw) or "leave" (despawns; the
## player just hides until the next room loads).
func _play_moves(room: Node3D, phases: Array) -> void:
	if phases.is_empty():
		return
	player.set_physics_process(false)  # back on when the next room loads
	player._prompt.hide()  # its physics step would have: input is off, so nothing is in reach
	player.set_meta("anim", player._anim)
	for phase: Array in phases:
		var left := [phase.size()]
		for w: Array in phase:
			_walk_path(room, w, left)
		while left[0] > 0:
			await get_tree().process_frame

func _walk_path(room: Node3D, w: Array, left: Array) -> void:
	var n: Node3D = player if w[0] == "Player" else room.find_child(w[0], true, false)
	if w[0] == "Wait":  # ["Wait", seconds]: a pause inside a phase
		await get_tree().create_timer(w[1]).timeout
		left[0] -= 1
		return
	if w[0] == "Seq":  # ["Seq", [walk, ...]]: one after another inside a phase
		for step: Array in w[1]:
			await _walk_path(room, step, [0])
		left[0] -= 1
		return
	if w[0] == "Show":  # ["Show", node, optional false to hide it]: a prop appears
		n = room.find_child(w[1], true, false)
		n.visible = w.size() < 3 or w[2]
		left[0] -= 1
		return
	if w[0] == "Tip":  # ["Tip", who, head direction, face direction, position, seconds]: tips over / is placed
		_tip(room, w)
		left[0] -= 1
		return
	if w[0] == "Claps":
		await _play_claps(room, w[1], w[2])
		left[0] -= 1
		return
	if w[0] == "At":  # ["At", who, position, yaw]: already there when the camera cuts to them (height above their floor in y)
		n = player if w[1] == "Player" else room.find_child(w[1], true, false)
		if n.has_meta("seat_lift"):
			n.global_position.y -= n.get_meta("seat_lift")
			n.remove_meta("seat_lift")
		var spot := room.to_global(w[2])
		n.global_position = Vector3(spot.x, n.global_position.y + w[2].y, spot.z)
		n.rotation.y = deg_to_rad(w[3])
		CharacterAnimator.set_walking(n.get_meta("anim"), false)
		left[0] -= 1
		return
	if w[0] == "Gait":  # ["Gait", who, "_x" or ""]: from now on they walk and idle with their walk_x / idle_x clips
		n = player if w[1] == "Player" else room.find_child(w[1], true, false)
		n.get_meta("anim").set_meta("gait", w[2])
		CharacterAnimator.set_walking(n.get_meta("anim"), false)
		left[0] -= 1
		return
	if w[0] == "Drop":  # ["Drop", node]: lets go of what the "gait" carried; it shows up on the ground
		if player._anim.has_meta("gait"):
			player._anim.remove_meta("gait")
			CharacterAnimator.set_walking(player._anim, false)
			(room.find_child(w[1], true, false) as Node3D).visible = true
		left[0] -= 1
		return
	if w[0] == "Shake":  # ["Shake"]: jolts the camera and flashes lightning
		camera_3d.shake()
		lighting.flash(3.0)
		left[0] -= 1
		return
	if w[0] == "Fade":  # ["Fade", "out"]: the colour drains, then black; ["Fade", "in"]: back, the colour returning last
		if w[1] == "out":
			hud.visible = false
			lighting.grey = true
			await get_tree().create_timer(1.2).timeout
			await chapter_transition.cover("")
		else:
			await chapter_transition.reveal()
			lighting.grey = false
			hud.visible = true
		left[0] -= 1
		return
	if w[0] == "Reply":  # ["Reply"]: the card's RESPONSES bubbles, here instead of before the moves
		for line: Array in _lines({"reply": Story.RESPONSES.get(_played_card_id, [])}, "reply"):
			await _npc_say(line[0], line[1])
		left[0] -= 1
		return
	if w[0] == "Go":  # ["Go", who, [points]]: sets off, nobody waits (still walking as the scene fades)
		_path_tween(room, room.find_child(w[1], true, false), w[2])  # not the player: they outlive the room
		left[0] -= 1
		return
	if w[0] == "Shot":  # ["Shot", camera position, look-at point, optional "cut" or "", optional roll in degrees]
		var roll: float = w[4] if w.size() > 4 else 0.0
		if w.has("cut"):
			camera_3d.start_shot(room.to_global(w[1]), room.to_global(w[2]), 58.0, roll)
		else:
			camera_3d.shot(room.to_global(w[1]), room.to_global(w[2]), 45.0 if w.size() < 4 else 58.0, roll)
		left[0] -= 1
		return
	if w[0] == "Pan":  # ["Pan", camera position, look-at point, seconds]: drifts there, nobody waits
		camera_3d.pan(room.to_global(w[1]), room.to_global(w[2]), w[3])
		left[0] -= 1
		return
	if w[0] == "Turn":  # ["Turn", who, yaw, seconds]: turns round on the spot, keeping their pose
		n = player if w[1] == "Player" else room.find_child(w[1], true, false)
		var turn := n.create_tween()
		turn.tween_property(n, "rotation:y", lerp_angle(n.rotation.y, deg_to_rad(w[2]), 1.0), w[3]).set_trans(Tween.TRANS_SINE)
		await turn.finished
		left[0] -= 1
		return
	if w[0] == "Rows":  # ["Rows", clip]: everyone in the room's PrayerRows
		room.get_node("PrayerRows").pose(w[1])
		left[0] -= 1
		return
	if w[0] == "Lines":  # ["Lines", i]: the step's "during" cutscene i
		await _cutscene(_lines({"l": steps[current_step]["during"][w[1]]}, "l"))
		left[0] -= 1
		return
	if w[0] == "Queue":  # ["Queue", times, [who stands still, ...]]
		for i in w[1]:
			await get_tree().create_timer(QUEUE_SERVE_SECS).timeout
			await _line_moves_up(room, 1, w[2]).finished
		left[0] -= 1
		return
	var anim: AnimationPlayer = n.get_meta("anim")
	if not w[1].is_empty():  # walking somewhere: stand up first
		if n.has_meta("seat_lift"):
			n.global_position.y -= n.get_meta("seat_lift")
			n.remove_meta("seat_lift")
		await _path_tween(room, n, w[1], w[3] if w[2] == "back" else null).finished
	if w[2].begins_with("pose:"):  # turn and hold a CharacterAnimator clip where they are
		n.rotation.y = deg_to_rad(w[3])
		CharacterAnimator.pose(anim, StringName(w[2].trim_prefix("pose:")))
	elif w[2] == "floor":
		_sit_down(n, anim, FLOOR_SIT, w[3])
	elif w[2] == "lean":
		n.rotation.y = deg_to_rad(w[3])
		CharacterAnimator.lean(anim)
	elif w[2] == "stop" or w[2] == "back":
		n.rotation.y = deg_to_rad(w[3])
		CharacterAnimator.set_walking(anim, false)
	elif w[2] == "sit":
		_sit_down(n, anim, SEAT_LIFT, w[3])
	elif n == player:
		CharacterAnimator.set_walking(anim, false)
		n.visible = false
	else:
		n.queue_free()
	left[0] -= 1

## Kept out of _walk_path: with these locals in a coroutine, quitting while it waits crashes Godot on exit (see _cutscene).
func _tip(room: Node3D, w: Array) -> void:
	var n: Node3D = player if w[1] == "Player" else room.find_child(w[1], true, false)
	if n.has_meta("tip"):
		(n.get_meta("tip") as Tween).kill()
	var up: Vector3 = w[2].normalized()
	var side: Vector3 = up.cross(w[3]).normalized()
	var to := Transform3D(Basis(side, up, side.cross(up)), room.to_global(w[4]))
	if w[5] == 0:
		n.global_transform = to
	else:
		var t := n.create_tween()
		t.tween_property(n, "global_transform", to, w[5]).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		n.set_meta("tip", t)

## Walks n through room points, facing where it goes (or `yaw` degrees throughout).
func _path_tween(room: Node3D, n: Node3D, points: Array, yaw: Variant = null) -> Tween:
	CharacterAnimator.set_walking(n.get_meta("anim"), true)
	var at := n.global_position
	var t := n.create_tween()  # dies with n if the room goes first
	for p: Vector3 in points:
		var to := room.to_global(p)
		to.y = at.y
		var off := to - at
		var face: float = atan2(off.x, off.z) if yaw == null else deg_to_rad(yaw)
		t.tween_callback(func() -> void: n.rotation.y = face)
		t.tween_property(n, "global_position", to, off.length() / QUEUE_WALK_SPEED)
		at = to
	return t

## Story "line" (see Story): the first `places` people are served and walk off to the exit, and
## everyone behind them (except `hold`) moves up that many places. Returns the last move.
func _line_moves_up(room: Node3D, places: int, hold: Array) -> Tween:
	var line: Dictionary = steps[current_step]["line"]
	var served: int = room.get_meta("served", 0)
	room.set_meta("served", served + places)
	for who: String in line["who"].slice(served, served + places):
		var out := room.find_child(who, true, false) as Node3D
		_path_tween(room, out, line["exit"]).tween_callback(out.queue_free)  # not awaited: the room may go first
	var last: Tween
	for who: String in line["who"].slice(served + places):
		if not hold.has(who):
			var n: Node3D = player if who == "Player" else room.find_child(who, true, false)
			last = _queue_walk(n, n.global_position - QUEUE_GAP * places)
	return last

## Story "shots" (see Story): cut to a close-up for this moment, if the step has one.
func _shot(story: Dictionary, key: Variant) -> void:
	var at: Array = story.get("shots", {}).get(key, [])
	if not at.is_empty():
		var room := current_room_slot.get_child(0) as Node3D
		if at.has("cut"):
			camera_3d.start_shot(room.to_global(at[0]), room.to_global(at[1]), 58.0)
		else:
			camera_3d.shot(room.to_global(at[0]), room.to_global(at[1]))

## A cast member sitting from the start: after FloorSnap has landed them.
func _seat_cast(actor: Node3D, lift: float, yaw: float) -> void:
	await FloorSnap.snap(actor, actor)
	if is_instance_valid(actor):
		_sit_down(actor, actor.get_meta("anim"), lift, yaw)

## Sits n down where it stands (lift: SEAT_LIFT onto a stool, FLOOR_SIT onto the carpet).
func _sit_down(n: Node3D, anim: AnimationPlayer, lift: float, yaw: float) -> void:
	n.rotation.y = deg_to_rad(yaw)
	if not n.has_meta("seat_lift"):
		n.global_position.y += lift
		n.set_meta("seat_lift", lift)
	CharacterAnimator.sit(anim)

## Story "place" (see Story): moves room nodes for this step and shows them (props hidden until needed).
func _place_nodes(room: Node, place: Dictionary) -> void:
	for who: String in place:
		var node := room.find_child(who, true, false) as Node3D
		assert(node != null, "place: room has no node " + who)
		node.position = place[who][0]
		if place[who].size() > 1:
			node.rotation.y = deg_to_rad(place[who][1])
		if place[who].size() > 2:
			CharacterAnimator.pose(node.get_meta("anim"), StringName(place[who][2].trim_prefix("pose:")))
		node.visible = true

func _update_hud(story: Dictionary, chapter_title: String) -> void:
	if chapter_title != "":
		_chapter_name = Story.chapter_at(current_step)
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
	if _assessing:
		return
	_assessing = true
	print("[TraitDeck] Waypoint reached — entering assessment phase for item_id=%d." % current_item_id)

	TelemetryTracker.end_room()
	hud.visible = not _last_scene()

	# --- Lock player movement ---
	if player:
		player.input_enabled = false

	# Stop any residual navigation momentum.
	if player:
		player.velocity = Vector3.ZERO

	var story: Dictionary = steps[current_step]
	if story.has("talk") or story.get("hold_shot", false):  # no arrow over them in the close-ups
		(current_room_slot.get_child(0).get_node("ActiveWaypoint") as Node3D).visible = false
	var follower := current_room_slot.get_child(0).find_child("Follower", true, false)
	if follower:
		follower.queue_free()  # arrived: from here the step's own walks move them
	await _play_moves(current_room_slot.get_child(0), story.get("arrive", []))
	_shot(story, "arrive")
	await _cutscene(_lines(story, "pre"))

	# --- Crisis QTEs (e.g. Haris's collapse) run before the reflection cards ---
	if story.has("qte"):
		var qte: QTEUI = QTE_SCENE.instantiate()
		add_child(qte)
		lighting.set_crisis(true)
		hud.visible = false
		await qte.run_sequence(story["qte"], func(id: String, moment: String) -> void:
			await _play_moves(current_room_slot.get_child(0), story["qte_moves"][id][moment]))
		hud.visible = true
		lighting.set_crisis(false)
		qte.queue_free()
		await _run_gate(story, "qte")
		for call: Array in _lines(story, "call_moves"):
			await _play_moves(current_room_slot.get_child(0), call[1])
		InventoryManager.consume(story.get("gate", {}).get("skip_if", ""))  # after the calls: they check for it

	# Cutscene-only step: no cards, straight on.
	if current_item_id == 0:
		await _cutscene(_lines(story, "post"))
		current_step += 1
		_load_scenario(current_step)
		return

	# Quiz steps (the post-crisis reflection) ask over a black screen as multiple choice, not cards.
	if story.get("quiz"):
		var quiz := CanvasLayer.new()
		quiz.set_script(QUIZ_SCRIPT)
		quiz.name = "QuizUI"
		add_child(quiz)
		quiz.setup(_current_question_text, _current_card_rows)
		quiz.picked.connect(_submit_answer)
		Voice.speak("", _current_question_text)
		return

	_show_answers()

## Slides in the question and deals the cards.
func _show_answers() -> void:
	answer_ui.visible = true

	# --- Slide the QuestionCard in with cached question data ---
	if question_card:
		var haris: String = TraitProfile.haris_line(current_item_id, _scores())
		question_card.slide_in_from_right(_current_question_text + ("\n\n" + haris if haris != "" else ""))
		Voice.speak("", _current_question_text)
		Voice.queue("", haris)

	# --- Populate the card hand with cached answer options ---
	# L9: cards that need a held item fly out of the bag; its inventory card hides until the choice is made.
	var bag_items: Array = _current_card_rows.map(func(r): return r["requires_item"]).filter(func(i): return i != null)
	hand.populate_hand_with_choices(_current_card_rows, hud.lend_items(bag_items))
	if not _cards_taught:
		_cards_taught = true
		var tutorial := CardTutorial.new()
		tutorial.hand = hand
		answer_ui.add_child(tutorial)

## ==========================================
## 4. ANSWER SUBMISSION HANDLER
## ==========================================

func _on_card_answer_submitted(card: CardUI) -> void:
	_submit_answer(card.card_db_id)

func _submit_answer(card_id: int) -> void:
	Voice.stop()
	print("[TraitDeck] Answer submitted → card_db_id=%d | item_id=%d" % [card_id, current_item_id])
	_played_card_id = card_id
	hud.lend_items([])  # unplayed bag cards go back in the bag
	_save_response(card_id)
	_advance_to_next_scenario()

## Async advance: slide the QuestionCard out, then load the next scenario.
func _advance_to_next_scenario() -> void:
	if question_card and not steps[current_step].get("quiz"):
		question_card.slide_out_to_left()
		hand.hide_pile()
		await question_card.slide_out_finished
	answer_ui.visible = false
	await _run_offers(steps[current_step], "card")
	_shot(steps[current_step], _played_card_id)
	var moves: Array = steps[current_step].get("moves", {}).get(_played_card_id, [])
	if not moves.any(func(phase: Array) -> bool: return phase.has(["Reply"])):
		for line: Array in _lines({"reply": Story.RESPONSES.get(_played_card_id, [])}, "reply"):
			await _npc_say(line[0], line[1])
	await _run_gate(steps[current_step], "card")
	var gate: Dictionary = steps[current_step].get("gate", {})
	if gate.get("cards", []).has(_played_card_id):
		InventoryManager.consume(gate.get("need", ""))  # it's on the ground now
	await _play_moves(current_room_slot.get_child(0), moves + steps[current_step].get("closing", []))
	if not steps[current_step].has("line") and not steps[current_step].get("shots", {}).has("start") \
			and not steps[current_step].get("hold_shot", false):  # in close-up to the end
		camera_3d.release()
	await _cutscene(_lines(steps[current_step], "post"))
	if steps[current_step].has("line"):  # pull back: the line is still moving up as the scene fades out
		camera_3d.release()
		_line_moves_up(current_room_slot.get_child(0), 2, [])
		await get_tree().create_timer(0.8).timeout

	current_step += 1
	_load_scenario(current_step)

## ==========================================
## 5. DATABASE WRITE
## ==========================================

func _save_response(played_card_id: int) -> void:
	if active_session_id == -1:
		push_error("[TraitDeck] Cannot save response: no active session.")
		return

	DatabaseManager.db.query_with_bindings("INSERT INTO PLAYER_RESPONSE (participant_id, session_id, card_id) VALUES (?, ?, ?);",
		[_participant(), active_session_id, played_card_id])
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
	DatabaseManager.save_result(current_student_name, scores, TraitProfile.archetype(scores))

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
		env.background_color = Color(0.035, 0.032, 0.035)  # near black, so the lit room stands out

func _process_environmental_updates() -> void:
	var mood: String = steps[current_step].get("mood", "") if current_step < steps.size() else ""
	if world_environment and world_environment.environment:
		var haze: Array = ReactiveLighting.MOOD_LIGHT.get(mood, {}).get("haze", [])
		world_environment.environment.fog_enabled = not haze.is_empty()
		if haze:
			world_environment.environment.fog_light_color = haze[0]
			world_environment.environment.fog_density = haze[1]
			world_environment.environment.fog_sky_affect = 1.0 if mood == "storm" else 0.0
		var sky := world_environment.environment.sky
		if sky and sky.sky_material is ShaderMaterial:
			(sky.sky_material as ShaderMaterial).set_shader_parameter("overcast", 1.0 if mood == "storm" else 0.0)
			(sky.sky_material as ShaderMaterial).set_shader_parameter("sunset", 1.0 if mood == "sunset" else 0.0)
			(sky.sky_material as ShaderMaterial).set_shader_parameter("night", ReactiveLighting.MOOD_LIGHT.get(mood, {}).get("night", 0.0))
	WindSway.set_strength(3.0 if mood == "storm" else 1.0)  # monsoon gusts bend the trees harder
	lighting.set_scores(_scores(), mood)
