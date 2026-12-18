extends Node
class_name Ambience

## Looping background layers that crossfade per room. Volumes are in dB; missing layers fade out.
## Replace sounds/ambience/<layer>.mp3 with real recordings of the same name to upgrade them.

const LAYERS := ["wind", "rain", "birds", "chatter"]
const SILENT_DB := -60.0
const FADE_SEC := 1.5

## Keyed by room scene file name.
const ROOMS := {
	"mo_office": {"chatter": -8.0},
	"mahallah_room": {"birds": -22.0},
	"icc_outside": {"wind": -14.0, "birds": -10.0},
	"cafe": {"chatter": -6.0},
	"icc_inside": {"chatter": -10.0},
	"shas_foyer": {"chatter": -5.0},
	"mosque_walkway": {"wind": -12.0, "birds": -10.0},
	"sports_centre": {"birds": -12.0, "chatter": -14.0, "wind": -18.0},
	"musolla": {"chatter": -14.0},
	"kulliyyah_courtyard": {"wind": -14.0, "birds": -12.0, "chatter": -16.0},
	"rain_corridor": {"rain": -4.0, "wind": -10.0},
	"iium_clinic": {"chatter": -18.0},
	"left_side_mosque": {"wind": -14.0, "birds": -10.0, "chatter": -14.0},
	"shas_prayer_hall": {"chatter": -10.0},
	"kulliyyah_hall": {"chatter": -12.0},
	"behind_masjid_courtyard": {"birds": -12.0, "chatter": -10.0, "wind": -16.0},
}
## The "storm" lighting mood overrides the room's layers.
const STORM := {"rain": -4.0, "wind": -10.0}

var players := {}

func _ready() -> void:
	for layer in LAYERS:
		var stream: AudioStreamMP3 = load("res://sounds/ambience/%s.mp3" % layer)
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = SILENT_DB
		p.bus = &"Ambience"
		add_child(p)
		p.play()
		players[layer] = p

func targets_for(scene_path: String, mood: String) -> Dictionary:
	return STORM if mood == "storm" else ROOMS.get(scene_path.get_file().get_basename(), {})

func set_room(scene_path: String, mood: String) -> void:
	var target := targets_for(scene_path, mood)
	var t := create_tween().set_parallel()
	for layer in LAYERS:
		t.tween_property(players[layer], "volume_db", target.get(layer, SILENT_DB), FADE_SEC)
