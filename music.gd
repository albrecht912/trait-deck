extends Node

## Background music (autoload "Music"). One track at a time; changes crossfade, and a track that
## fades out picks up where it left off. Sits lower while anyone is speaking.
## Every player hears the same music whatever they choose, so it can't sway the assessment.

const FADE_SEC := 2.5
const DUCK_DB := -8.0
const DUCK_SEC := 0.6
## name: [file, volume in dB]. A track with no file is silent; set the volume when one is added.
const TRACKS := {
	"menu": ["res://sounds/music/menu.ogg", -8.0],
	"story": ["res://sounds/music/story.ogg", -8.0],
}
## No music in and around the mosque or in the storm: only the ambience there.
const SILENT_ROOMS := ["musolla", "left_side_mosque", "shas_prayer_hall", "shas_foyer", "rain_corridor"]

var current := ""
var players := {}

var _gain := {}  # track -> 0-1 fade
var _duck := 0.0  # 0-1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps playing behind the pause and settings screens
	for track in TRACKS:
		if ResourceLoader.exists(TRACKS[track][0]):
			add_track(track, load(TRACKS[track][0]))

func add_track(track: String, stream: AudioStreamOggVorbis) -> void:
	stream.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = &"Music"
	p.volume_db = -80.0
	add_child(p)
	p.play()
	p.stream_paused = true
	players[track] = p
	_gain[track] = 0.0

## Fades to a track; "" fades to silence.
func play(track: String) -> void:
	current = track

func track_for(scene_path: String, mood: String) -> String:
	return "" if mood == "storm" or SILENT_ROOMS.has(scene_path.get_file().get_basename()) else "story"

func set_room(scene_path: String, mood: String) -> void:
	play(track_for(scene_path, mood))

func _process(delta: float) -> void:
	_duck = move_toward(_duck, 1.0 if Voice.is_speaking() else 0.0, delta / DUCK_SEC)
	for track in players:
		_gain[track] = move_toward(_gain[track], 1.0 if track == current else 0.0, delta / FADE_SEC)
		var p: AudioStreamPlayer = players[track]
		p.stream_paused = _gain[track] == 0.0
		p.volume_db = linear_to_db(maxf(_gain[track], 0.0001)) + TRACKS[track][1] + DUCK_DB * _duck
