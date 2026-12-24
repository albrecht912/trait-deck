extends Node

## Player settings (autoload "Settings"): audio volumes and display options.
## Saved to user://settings.cfg and applied at startup; SettingsMenu edits them live.

const PATH := "user://settings.cfg"

const WINDOW_MODES := ["Windowed", "Fullscreen", "Exclusive fullscreen"]
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
## [label, msaa_3d, screen_space_aa]
const AA_MODES := [
	["Off", Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED],
	["FXAA", Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA],
	["SMAA", Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_SMAA],
	["MSAA 2× + SMAA", Viewport.MSAA_2X, Viewport.SCREEN_SPACE_AA_SMAA],
	["MSAA 4× + SMAA", Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_SMAA],
	["MSAA 8× + SMAA", Viewport.MSAA_8X, Viewport.SCREEN_SPACE_AA_SMAA],
]
const DEFAULTS := {
	"master": 1.0, "voice": 1.0, "ambience": 1.0, "music": 1.0,
	"window_mode": 0, "resolution": 2, "anti_aliasing": 4, "post_processing": true, "brightness": 1.0,
}

var values := DEFAULTS.duplicate()
var path := PATH  # tests point this elsewhere

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_all()
	# The 3D world's environment only exists once main_scene loads; style it as it appears.
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is WorldEnvironment:
			apply_environment.call_deferred())

func get_value(key: String) -> Variant:
	return values[key]

## Changes one setting and applies it straight away. Saved when the menu closes.
func set_value(key: String, value: Variant) -> void:
	values[key] = value
	match key:
		"master", "voice", "ambience", "music":
			apply_audio()
		"window_mode", "resolution":
			apply_window()
		"anti_aliasing":
			apply_anti_aliasing()
		"post_processing", "brightness":
			apply_environment()

func load_settings() -> void:
	values = DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key in DEFAULTS:
		var v: Variant = cfg.get_value("settings", key, DEFAULTS[key])
		if typeof(v) == typeof(DEFAULTS[key]) or (DEFAULTS[key] is float and v is int):
			values[key] = v
	values["window_mode"] = clampi(values["window_mode"], 0, WINDOW_MODES.size() - 1)
	values["resolution"] = clampi(values["resolution"], 0, RESOLUTIONS.size() - 1)
	values["anti_aliasing"] = clampi(values["anti_aliasing"], 0, AA_MODES.size() - 1)

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in values:
		cfg.set_value("settings", key, values[key])
	cfg.save(path)

func apply_all() -> void:
	apply_audio()
	apply_window()
	apply_anti_aliasing()
	apply_environment()

func apply_audio() -> void:
	for pair in [["Master", "master"], ["Voice", "voice"], ["Ambience", "ambience"], ["Music", "music"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			var v: float = values[pair[1]]
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(bus, v <= 0.001)

## Linear gain a line on the Voice bus ends up at; the OS speech fallback bypasses the buses.
func voice_gain() -> float:
	return values["master"] * values["voice"]

func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode: int = values["window_mode"]
	if mode == 0:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var size: Vector2i = RESOLUTIONS[values["resolution"]]
		var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		size = size.min(screen.size)
		if DisplayServer.window_get_size() != size:
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if mode == 1 else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

func apply_anti_aliasing() -> void:
	var aa: Array = AA_MODES[values["anti_aliasing"]]
	get_tree().root.msaa_3d = aa[1]
	get_tree().root.screen_space_aa = aa[2]

func environment() -> Environment:
	var world := get_tree().root.find_world_3d()
	return world.environment if world else null

func apply_environment() -> void:
	var env := environment()
	if env == null:
		return
	env.glow_enabled = values["post_processing"]
	env.ssao_enabled = values["post_processing"]
	env.adjustment_enabled = true  # reactive lighting also drives saturation/contrast here
	env.adjustment_brightness = values["brightness"]
