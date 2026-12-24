class_name ReactiveLighting
extends Node

## ==========================================
## reactive_lighting.gd (L3)
## Blends three layers into the sun and environment every frame:
##   1. Traits: the running Big Five scores set the sun colour/energy and the environment tone
##      (story moods override the sun on their steps). Eases in after every card.
##   2. Story moments: cutscenes dim the world, the storm throws lightning, a QTE turns the
##      light cold with a heartbeat, and relief warms it afterwards.
##   3. The player: lamps in the room glow as you walk up, interactables get a soft light when
##      you're near, and each room starts a little dim and brightens as you cover its floor.
## Lighting only displays the scores; nothing here feeds back into them.
## The trait formulas are written out in SCORING.md §4.
## ==========================================

## Story moods: [sun colour, sun energy]. Override the trait sun on steps with a "mood".
const MOOD_LIGHT := {
	"act1":   [Color(0.62, 0.72, 0.9), 0.7],
	"golden": [Color(1.0, 0.8, 0.55), 1.1],
	"storm":  [Color(0.35, 0.42, 0.55), 0.35],
	"sunset": [Color(1.0, 0.78, 0.52), 1.5],
	"bright": [Color(1.0, 0.93, 0.78), 1.6],
}

const EASE := 1.5            ## higher = faster; ~1.5 s to settle on a new target
const CUTSCENE_DIM := 0.7    ## sun multiplier while a cutscene plays
const CRISIS_DIM := 0.6      ## sun multiplier during a QTE
const CRISIS_COLOUR := Color(0.75, 0.82, 1.0)
const RELIEF_COLOUR := Color(1.0, 0.85, 0.65)
const RELIEF_SEC := 5.0
const LIGHTNING_EVERY := Vector2(6.0, 14.0)  ## seconds between strikes in the storm
const EXPLORE_START := 0.8   ## ambient multiplier on entering a room; 1.0 once its floor is covered
const EXPLORE_CELL := 1.5    ## metres; the floor is split into cells this size
const LAMP_NAME := "(?i)(shade|globe|walllamp|lantern|bulb)"
const LAMP_COLOUR := Color(1.0, 0.82, 0.55)
const LAMP_NEAR := 2.5       ## metres: full glow
const LAMP_FAR := 8.0        ## metres: resting glow
const GLOW_NEAR := 1.6       ## interactable light: full at the E range...
const GLOW_FAR := 4.0        ## ...off beyond this

var sun: DirectionalLight3D
var env: Environment

# Targets set by set_scores(); the live values ease towards them.
var _target_colour := Color.WHITE
var _target_energy := 1.0
var _target_saturation := 1.15
var _target_contrast := 1.0
var _target_ambient := Color(0.8, 0.75, 0.7)
var _colour := Color.WHITE
var _energy := 1.0
var _mood := ""

var _cutscene := false
var _crisis := false
var grey := false  # drains the colour (story "Fade")
var _relief_left := 0.0
var _flash := 0.0
var _next_strike := 0.0
var _t := 0.0

var _player: Node3D
var _default_sun_basis := Basis()
var _room_sun: DirectionalLight3D
var _lamps: Array = []         # [{light: OmniLight3D, mat: StandardMaterial3D or null}]
var _glows: Array = []         # [{light: OmniLight3D, node: Node3D}]
var _walkable := {}            # Vector2i cell -> true
var _visited := {}
var _ambient_mult := 1.0
var _base_ambient_energy := 1.0

func setup(p_sun: DirectionalLight3D, p_env: Environment) -> void:
	sun = p_sun
	env = p_env
	_default_sun_basis = sun.global_basis
	_colour = sun.light_color
	_energy = sun.light_energy
	_base_ambient_energy = env.ambient_light_energy if env else 1.0

## ==========================================
## LAYER 1 — traits (and story moods)
## ==========================================

## t(trait) = (score - 1) / 4, so 1 -> 0 and 5 -> 1.
static func blend(score: float) -> float:
	return clampf((score - 1.0) / 4.0, 0.0, 1.0)

## {sun_colour, sun_energy, saturation, contrast, ambient} for a set of scores (SCORING.md §4).
static func trait_targets(scores: Dictionary) -> Dictionary:
	var e := blend(scores.get("Extraversion", 3.0))
	var a := blend(scores.get("Agreeableness", 3.0))
	var c := blend(scores.get("Conscientiousness", 3.0))
	var n := blend(scores.get("Negative Emotionality", 3.0))
	var o := blend(scores.get("Open-Mindedness", 3.0))
	return {
		"sun_colour": Color(0.6, 0.75, 1.0).lerp(Color(1.0, 0.85, 0.6), e),
		"sun_energy": lerpf(0.5, 1.5, e) * lerpf(1.1, 0.75, n),
		"saturation": lerpf(0.9, 1.35, o) * lerpf(1.05, 0.85, n),
		"contrast": lerpf(0.95, 1.1, c),
		"ambient": Color(0.72, 0.76, 0.85).lerp(Color(0.92, 0.78, 0.64), a),
	}

## Sets new targets; the light eases there. Call on room load and after every card.
func set_scores(scores: Dictionary, mood: String) -> void:
	var t := trait_targets(scores)
	_mood = mood
	if MOOD_LIGHT.has(mood):
		_target_colour = MOOD_LIGHT[mood][0]
		_target_energy = MOOD_LIGHT[mood][1]
	else:
		_target_colour = t["sun_colour"]
		_target_energy = t["sun_energy"]
	_target_saturation = t["saturation"]
	_target_contrast = t["contrast"]
	_target_ambient = t["ambient"]
	print("[TraitDeck] Lighting → mood=%s | color=%s | energy=%.2f"
		% [mood if mood != "" else "traits", _target_colour, _target_energy])

## ==========================================
## LAYER 2 — story moments
## ==========================================

func set_cutscene(on: bool) -> void:
	_cutscene = on

func set_crisis(on: bool) -> void:
	if _crisis and not on:
		_relief_left = RELIEF_SEC
	_crisis = on
	if on:
		flash(1.5)

## A lightning-style spike of extra sun energy that fades within a fraction of a second.
func flash(strength := 2.0) -> void:
	_flash = maxf(_flash, strength)

## ==========================================
## LAYER 3 — the player in the room
## ==========================================

## Call once the room is in the tree and the player is at the spawn point.
func begin_room(room: Node3D, player: Node3D) -> void:
	_player = player
	_lamps.clear()
	_glows.clear()
	_visited.clear()
	_walkable.clear()
	_ambient_mult = EXPLORE_START
	if grey:  # the last scene ended on a "Fade" out: the new one starts in colour
		grey = false
		env.adjustment_saturation = _target_saturation

	# Older rooms bring their own fixed sun; hand its direction to the reactive sun instead.
	_room_sun = room.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if _room_sun:
		sun.global_basis = _room_sun.global_basis
		_room_sun.visible = false
	else:
		sun.global_basis = _default_sun_basis

	var name_re := RegEx.create_from_string(LAMP_NAME)
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if name_re.search(m.name) == null or not m.is_visible_in_tree():
			continue
		var light := _omni(room, (m.global_transform * m.get_aabb()).get_center(), LAMP_COLOUR, 5.0)
		var mat := m.get_active_material(0)
		if mat is StandardMaterial3D:
			mat = mat.duplicate()
			mat.emission_enabled = true
			mat.emission = LAMP_COLOUR
			m.material_override = mat
		_lamps.append({"light": light, "mat": mat if mat is StandardMaterial3D else null})
	for n: Node3D in get_tree().get_nodes_in_group("interactable"):
		if room.is_ancestor_of(n):
			_glows.append({"light": _omni(room, n.global_position + Vector3.UP * 0.9, Palette.CREAM, 2.2), "node": n})

	var region := room.get_node_or_null("NavigationRegion3D") as NavigationRegion3D
	if region and region.navigation_mesh:
		_walkable = walkable_cells(region.navigation_mesh, player.global_position.y)

static func walkable_cells(nav: NavigationMesh, floor_y: float) -> Dictionary:
	var cells := {}
	var verts := nav.get_vertices()
	for i in nav.get_polygon_count():
		var poly := nav.get_polygon(i)
		var pts := PackedVector2Array()
		var y := 0.0
		for vi in poly:
			pts.append(Vector2(verts[vi].x, verts[vi].z))
			y += verts[vi].y / poly.size()
		if absf(y - floor_y) > 1.0:
			continue  # another level (icc_inside's seating block)
		var lo := pts[0]
		var hi := pts[0]
		for p in pts:
			lo = lo.min(p)
			hi = hi.max(p)
		# Sample the polygon every 0.5 m: a cell counts if any part of it is walkable
		# (in a cramped room most cell centres fall inside furniture).
		for sx in range(floori(lo.x / 0.5), floori(hi.x / 0.5) + 1):
			for sz in range(floori(lo.y / 0.5), floori(hi.y / 0.5) + 1):
				var pt := Vector2(sx, sz) * 0.5
				if Geometry2D.is_point_in_polygon(pt, pts):
					cells[Vector2i(floori(pt.x / EXPLORE_CELL), floori(pt.y / EXPLORE_CELL))] = true
	return cells

## Share of the room's floor cells the player has stood in.
func explored() -> float:
	if _walkable.is_empty():
		return 1.0
	return float(_visited.size()) / _walkable.size()

func _omni(room: Node3D, at: Vector3, colour: Color, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.omni_range = reach
	light.light_energy = 0.0
	light.shadow_enabled = false
	room.add_child(light)
	light.global_position = at
	return light

## ==========================================
## FRAME UPDATE
## ==========================================

func _process(delta: float) -> void:
	if sun == null:
		return
	_t += delta
	var k := clampf(EASE * delta, 0.0, 1.0)

	# Layer 2: crisis / relief / lightning.
	var colour := _target_colour
	var mult := 1.0
	if _crisis:
		colour = colour.lerp(CRISIS_COLOUR, 0.7)
		mult *= CRISIS_DIM * (1.0 + 0.12 * sin(_t * TAU * 1.2))  # heartbeat
	elif _relief_left > 0.0:
		_relief_left -= delta
		var r := clampf(_relief_left / RELIEF_SEC, 0.0, 1.0)
		colour = colour.lerp(RELIEF_COLOUR, 0.6 * r)
		mult *= 1.0 + 0.25 * r
	if _cutscene:
		mult *= CUTSCENE_DIM
	if _mood == "storm":
		_next_strike -= delta
		if _next_strike <= 0.0:
			flash(2.5)
			get_tree().create_timer(0.18).timeout.connect(flash.bind(1.6))  # double strike
			_next_strike = randf_range(LIGHTNING_EVERY.x, LIGHTNING_EVERY.y)
	_flash = maxf(_flash - delta * 8.0, 0.0)

	# Layer 1 eased towards its targets.
	_colour = _colour.lerp(colour, k)
	_energy = lerpf(_energy, _target_energy * mult, k)
	sun.light_color = _colour
	sun.light_energy = _energy + _flash

	# Layer 3: exploration brightens the room; lamps and interactables glow by distance.
	if _player and is_instance_valid(_player):
		var p := _player.global_position
		var cell := Vector2i(floori(p.x / EXPLORE_CELL), floori(p.z / EXPLORE_CELL))
		if _walkable.has(cell):
			_visited[cell] = true
		_ambient_mult = lerpf(_ambient_mult, lerpf(EXPLORE_START, 1.0, explored()), k)
		var dark := 1.0 if _mood == "storm" or _cutscene else 0.0
		for lamp in _lamps:
			if not is_instance_valid(lamp["light"]) or not lamp["light"].is_inside_tree():
				continue  # the room was swapped out (removed now, freed later); begin_room() refills these
			var near := 1.0 - clampf((p.distance_to(lamp["light"].global_position) - LAMP_NEAR) / (LAMP_FAR - LAMP_NEAR), 0.0, 1.0)
			var glow := lerpf(0.15 + 0.45 * dark, 1.4, near)
			lamp["light"].light_energy = lerpf(lamp["light"].light_energy, glow, k)
			if lamp["mat"]:
				lamp["mat"].emission_energy_multiplier = lamp["light"].light_energy * 1.5
		for g in _glows:
			if not is_instance_valid(g["light"]) or not g["light"].is_inside_tree():
				continue
			var on: bool = is_instance_valid(g["node"]) and g["node"].is_visible_in_tree()
			var d := Vector2(p.x - g["light"].global_position.x, p.z - g["light"].global_position.z).length()
			var target := 0.6 * (1.0 - clampf((d - GLOW_NEAR) / (GLOW_FAR - GLOW_NEAR), 0.0, 1.0)) if on else 0.0
			g["light"].light_energy = lerpf(g["light"].light_energy, target, k)

	if env:
		env.adjustment_saturation = lerpf(env.adjustment_saturation, 0.0 if grey else _target_saturation, k)
		env.adjustment_contrast = lerpf(env.adjustment_contrast, _target_contrast, k)
		env.ambient_light_color = env.ambient_light_color.lerp(_target_ambient, k)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, _base_ambient_energy * _ambient_mult * (CUTSCENE_DIM if _cutscene else 1.0), k)
