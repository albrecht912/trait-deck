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

## The light of each step's place and time, by the step's "mood" (see Story). The balance follows
## Animal Crossing: New Horizons: indoors one soft pool of light that fades towards the walls, outdoors
## a clear sun with coloured shadows and a little haze, at night blue everywhere but by the lamps.
##   sun      [colour, energy, height in degrees, compass angle (0 = from the camera side, 90 = from the right)]
##            indoors it only fills in, without shadows
##   fill     [ambient colour, energy]
##   traits   how far the trait sun (SCORING.md §4) tints the main light: 0 = the story's light only
##   ceiling  [colour, energy, optional pool size in place of CEILING_EDGE] of the pool of light over an indoor room: its main light, with the shadows
##   lamps    [colour, resting energy] of the wall and pillar lights
##   haze     [colour, density] of the air, outdoors
##   night    0..1: how dark the sky and the windows are
const MOOD_LIGHT := {
	"office":         {"sun": [Color(0.8, 0.88, 1.0), 0.12, 60.0, -35.0], "fill": [Color(0.6, 0.68, 0.84), 0.36], "ceiling": [Color(0.94, 0.96, 1.0), 0.62], "lamps": [Color(0.86, 0.94, 1.0), 0.45]},
	"dorm":           {"sun": [Color(1.0, 0.95, 0.84), 0.15, 60.0, -35.0], "fill": [Color(0.68, 0.7, 0.8), 0.42], "ceiling": [Color(1.0, 0.94, 0.82), 0.75], "lamps": [Color(1.0, 0.82, 0.55), 0.12]},
	"dorm_late":      {"sun": [Color(1.0, 0.89, 0.72), 0.12, 50.0, -50.0], "fill": [Color(0.68, 0.64, 0.74), 0.4], "ceiling": [Color(1.0, 0.86, 0.66), 0.68], "lamps": [Color(1.0, 0.82, 0.55), 0.15]},
	"dusk":           {"sun": [Color(0.45, 0.48, 0.95), 0.12, 45.0, -60.0], "fill": [Color(0.34, 0.36, 0.72), 0.6], "ceiling": [Color(1.0, 0.62, 0.32), 0.7, 0.42], "lamps": [Color(1.0, 0.64, 0.3), 1.2], "night": 0.85},
	"night_hall":     {"sun": [Color(0.8, 0.76, 0.95), 0.08, 60.0, -20.0], "fill": [Color(0.5, 0.48, 0.64), 0.42], "ceiling": [Color(1.0, 0.86, 0.68), 0.72], "lamps": [Color(1.0, 0.76, 0.46), 0.8], "night": 1.0},
	"early":          {"sun": [Color(1.0, 0.88, 0.66), 1.1, 34.0, 55.0], "fill": [Color(0.68, 0.74, 0.84), 0.6], "haze": [Color(0.86, 0.9, 1.0), 0.0015], "traits": 0.4},
	"hall_morning":   {"sun": [Color(1.0, 0.89, 0.72), 0.12, 46.0, 45.0], "fill": [Color(0.66, 0.62, 0.7), 0.42], "ceiling": [Color(1.0, 0.89, 0.72), 0.75], "lamps": [Color(1.0, 0.8, 0.5), 0.6], "traits": 0.4},
	"hall_noon":      {"sun": [Color(1.0, 0.97, 0.9), 0.18, 62.0, -20.0], "fill": [Color(0.72, 0.72, 0.78), 0.46], "ceiling": [Color(1.0, 0.95, 0.84), 0.8], "lamps": [Color(1.0, 0.84, 0.58), 0.3], "traits": 0.4},
	"noon":           {"sun": [Color(1.0, 0.95, 0.8), 1.1, 58.0, -40.0], "fill": [Color(0.7, 0.75, 0.84), 0.6], "haze": [Color(0.8, 0.9, 1.0), 0.001], "traits": 0.4},
	"auditorium":     {"sun": [Color(1.0, 0.9, 0.76), 0.1, 60.0, -20.0], "fill": [Color(0.54, 0.48, 0.58), 0.46], "ceiling": [Color(1.0, 0.86, 0.64), 0.7], "lamps": [Color(1.0, 0.76, 0.44), 0.8], "traits": 0.3},
	"auditorium_dim": {"sun": [Color(0.84, 0.88, 1.0), 0.12, 60.0, -20.0], "fill": [Color(0.52, 0.54, 0.7), 0.62], "ceiling": [Color(0.96, 0.9, 0.84), 0.8], "lamps": [Color(1.0, 0.76, 0.44), 0.6], "traits": 0.3},
	"afternoon":      {"sun": [Color(1.0, 0.88, 0.62), 1.1, 42.0, -50.0], "fill": [Color(0.68, 0.72, 0.82), 0.58], "haze": [Color(0.86, 0.92, 1.0), 0.001], "traits": 0.4},
	"late_morning":   {"sun": [Color(1.0, 0.93, 0.74), 1.0, 50.0, 40.0], "fill": [Color(0.68, 0.74, 0.82), 0.56], "haze": [Color(0.82, 0.92, 1.0), 0.0012], "traits": 0.4},
	"storm":          {"sun": [Color(0.35, 0.42, 0.55), 0.35, 60.0, -30.0], "fill": [Color(0.5, 0.58, 0.78), 0.6], "haze": [Color(0.46, 0.52, 0.64), 0.03], "lamps": [Color(1.0, 0.84, 0.58), 1.4]},
	"clinic":         {"sun": [Color(0.88, 0.97, 1.0), 0.1, 60.0, -15.0], "fill": [Color(0.46, 0.56, 0.7), 0.36], "ceiling": [Color(0.94, 1.0, 0.98), 0.58], "lamps": [Color(0.84, 0.97, 1.0), 0.5], "night": 1.0, "traits": 0.3},
	"bright":         {"sun": [Color(1.0, 0.9, 0.68), 0.2, 50.0, -40.0], "fill": [Color(0.8, 0.7, 0.64), 0.5], "ceiling": [Color(1.0, 0.88, 0.66), 0.95], "lamps": [Color(1.0, 0.8, 0.5), 0.8]},
	"sunset":         {"sun": [Color(1.0, 0.68, 0.38), 1.25, 32.0, 32.0], "fill": [Color(0.72, 0.58, 0.68), 0.55], "haze": [Color(1.0, 0.72, 0.5), 0.0015]},
}

const EASE := 1.5            ## higher = faster; ~1.5 s to settle on a new target
const CUTSCENE_DIM := 0.88    ## sun multiplier while a cutscene plays
const CRISIS_DIM := 0.6      ## sun multiplier during a QTE
const CRISIS_COLOUR := Color(0.75, 0.82, 1.0)
const RELIEF_COLOUR := Color(1.0, 0.85, 0.65)
const RELIEF_SEC := 5.0
const LIGHTNING_EVERY := Vector2(6.0, 14.0)  ## seconds between strikes in the storm
const EXPLORE_START := 0.8   ## ambient multiplier on entering a room; 1.0 once its floor is covered
const EXPLORE_CELL := 1.5    ## metres; the floor is split into cells this size
const LAMP_NAME := "(?i)(shade|globe|walllamp|lantern|bulb|tubelight)"
const LAMP_COLOUR := Color(1.0, 0.82, 0.55)
const LAMP_CROWD := 2.0      ## metres: lamps this close together (strings of bulbs) share one lamp's light
const CEILING_HIGH := 1.1    ## the ceiling light hangs this many room widths up (there is no ceiling to hit)...
const CEILING_LEAN := Vector2(-0.3, 0.3)  ## ...and this far to the left and front, so shadows fall away from the camera
const CEILING_EDGE := 0.62   ## where the pool ends, in room diagonals from its centre
const WINDOW_NAME := "(?i)^(slideglass|winglass)"  ## glass to the outside, dark at night
const WINDOW_NIGHT := Color(0.09, 0.11, 0.22)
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
var _target_fill := 1.0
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
var _lamps: Array = []         # [{light: OmniLight3D, mat: StandardMaterial3D or null, share: float}]
var _glows: Array = []         # [{light: OmniLight3D, node: Node3D}]
var _walkable := {}            # Vector2i cell -> true
var _visited := {}
var _ambient_mult := 1.0
var _new_room := false
var _ceiling: SpotLight3D       # an indoor room's main light, or null
var _target_ceiling := [Color.WHITE, 0.0]
var _lamp_rest := -1.0         # the look's resting lamp glow; -1 = the default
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
	_target_colour = t["sun_colour"]
	_target_energy = t["sun_energy"]
	_target_ambient = t["ambient"]
	_target_fill = 1.0
	if MOOD_LIGHT.has(mood):
		var look: Dictionary = MOOD_LIGHT[mood]
		var share: float = look.get("traits", 0.0)
		_target_colour = look["sun"][0].lerp(_target_colour, share)
		_target_energy = look["sun"][1] * lerpf(1.0, _target_energy, share)
		if look.has("ceiling"):
			_target_ceiling = [look["ceiling"][0].lerp(t["sun_colour"], share), look["ceiling"][1] * lerpf(1.0, t["sun_energy"], share)]
		_target_ambient = look["fill"][0].lerp(_target_ambient, 0.3)
		_target_fill = look["fill"][1]
	_target_saturation = t["saturation"]
	_target_contrast = t["contrast"]
	if _new_room:  # a new place starts in its own light; only changes within it are eased
		_new_room = false
		_colour = _target_colour
		_energy = _target_energy
		if _ceiling:
			_ceiling.light_color = _target_ceiling[0]
			_ceiling.light_energy = _target_ceiling[1]
		if env:
			env.ambient_light_color = _target_ambient
			env.ambient_light_energy = _base_ambient_energy * _ambient_mult * _target_fill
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
func begin_room(room: Node3D, player: Node3D, mood := "") -> void:
	var look: Dictionary = MOOD_LIGHT.get(mood, {})
	_player = player
	_new_room = true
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
	if look:
		sun.global_basis = Basis.from_euler(Vector3(deg_to_rad(-look["sun"][2]), deg_to_rad(look["sun"][3]), 0.0))
	sun.shadow_enabled = not look.has("ceiling")
	_ceiling = _add_ceiling(room, look["ceiling"][2] if look["ceiling"].size() > 2 else CEILING_EDGE) if look.has("ceiling") else null
	_darken_windows(room, look.get("night", 0.0))
	var lamp_colour: Color = look["lamps"][0] if look.has("lamps") else LAMP_COLOUR
	_lamp_rest = look["lamps"][1] if look.has("lamps") else -1.0

	var name_re := RegEx.create_from_string(LAMP_NAME)
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if name_re.search(m.name) == null or not m.is_visible_in_tree():
			continue
		var light := _omni(room, (m.global_transform * m.get_aabb()).get_center(), lamp_colour, 5.0)
		var mat := m.get_active_material(0)
		if mat is StandardMaterial3D:
			mat = mat.duplicate()
			mat.emission_enabled = true
			mat.emission = lamp_colour
			m.material_override = mat
		_lamps.append({"light": light, "mat": mat if mat is StandardMaterial3D else null, "share": 1.0})
	for lamp in _lamps:
		lamp["share"] = 1.0 / _lamps.filter(func(o: Dictionary) -> bool:
			return o["light"].global_position.distance_to(lamp["light"].global_position) < LAMP_CROWD).size()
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

## One big soft light high over the room, brightest in the middle.
func _add_ceiling(room: Node3D, edge: float) -> SpotLight3D:
	var b: AABB = room.room_bounds
	var floor_mid := b.get_center()
	var wide := maxf(b.size.x, b.size.z)
	var high := wide * CEILING_HIGH
	var spot := SpotLight3D.new()
	spot.shadow_enabled = true
	spot.shadow_blur = 2.0
	spot.light_specular = 0.2
	spot.spot_range = high * 3.0
	spot.spot_attenuation = 0.0
	spot.spot_angle = rad_to_deg(atan(Vector2(b.size.x, b.size.z).length() * edge / high))
	room.add_child(spot)
	spot.global_position = floor_mid + Vector3(CEILING_LEAN.x * wide, high, CEILING_LEAN.y * wide)
	spot.look_at(floor_mid)
	return spot

func _darken_windows(room: Node3D, night: float) -> void:
	if night <= 0.0:
		return
	var name_re := RegEx.create_from_string(WINDOW_NAME)
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		var mat := m.get_active_material(0) as StandardMaterial3D
		if mat and name_re.search(m.name):
			mat = mat.duplicate()
			mat.albedo_texture = null
			mat.albedo_color = Color(0.6, 0.8, 0.92).lerp(WINDOW_NIGHT, night)
			m.material_override = mat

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
	if _ceiling and is_instance_valid(_ceiling):
		_ceiling.light_color = _ceiling.light_color.lerp(_target_ceiling[0], k)
		_ceiling.light_energy = lerpf(_ceiling.light_energy, _target_ceiling[1] * mult, k)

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
			var glow := lerpf(0.15 + 0.45 * dark, 1.4, near) if _lamp_rest < 0.0 else _lamp_rest + 0.4 * near
			lamp["light"].light_energy = lerpf(lamp["light"].light_energy, glow * lamp["share"], k)
			if lamp["mat"]:
				lamp["mat"].emission_energy_multiplier = lamp["light"].light_energy / lamp["share"] * 1.5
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
		env.ambient_light_energy = lerpf(env.ambient_light_energy, _base_ambient_energy * _ambient_mult * _target_fill * (CUTSCENE_DIM if _cutscene else 1.0), k)
