extends Node

## ==========================================
## voice.gd (autoload "Voice")
## Speaks story lines. Each line has a stable ID: "<speaker>_<first 8 of md5(text)>",
## e.g. "haris_1a2b3c4d" (narration uses "narrator", the player "you").
## Plays the recording res://sounds/voice/<id>.ogg|.wav|.mp3; a line without one stays silent.
## Run tools/export_voice_lines.gd to get the full list of IDs and texts to record.
## ==========================================

const VOICE_DIR := "res://sounds/voice/"
const EXTENSIONS := ["ogg", "wav", "mp3"]
## Speech bubbles and press-E lines sit this far under the main dialogue.
const BACKGROUND_DB := -10.0

var enabled := true
var volume := 0.9  ## 0–1

var _player := AudioStreamPlayer.new()
var _background := AudioStreamPlayer.new()
var _queue: Array = []  ## [[speaker, text], ...] waiting after the current line
var _busy := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player.bus = &"Voice"
	add_child(_player)
	_background.bus = &"Voice"
	add_child(_background)
	_player.finished.connect(_next)

## "" / "YOU" / "HARIS" -> "narrator" / "you" / "haris".
static func speaker_key(speaker: String) -> String:
	return "narrator" if speaker == "" else speaker.to_lower().replace(" ", "_")

static func line_id(speaker: String, text: String) -> String:
	return "%s_%s" % [speaker_key(speaker), text.strip_edges().md5_text().left(8)]

## The recording for a line, or "" if none has been added yet.
static func recording_path(speaker: String, text: String) -> String:
	var id := line_id(speaker, text)
	for ext in EXTENSIONS:
		var p: String = VOICE_DIR + id + "." + ext
		if ResourceLoader.exists(p):
			return p
	return ""

## Speaks a line now, cutting off whatever was playing.
func speak(speaker: String, text: String) -> void:
	stop()
	queue(speaker, text)

## Speaks a line after the current one finishes.
func queue(speaker: String, text: String) -> void:
	if not enabled or text.strip_edges() == "":
		return
	_queue.append([speaker, text])
	if not _busy:
		_next()

## Plays a bubble or press-E line quietly; main dialogue cuts it off. Returns its length in seconds,
## or 0 if it isn't recorded.
func murmur(speaker: String, text: String) -> float:
	_background.stop()
	var path := recording_path(speaker, text)
	if not enabled or path == "":
		return 0.0
	_background.stream = load(path)
	_background.volume_db = linear_to_db(volume) + BACKGROUND_DB
	_background.play()
	return _background.stream.get_length()

func stop_murmur() -> void:
	_background.stop()

func stop() -> void:
	_background.stop()
	_queue.clear()
	_busy = false
	_player.stop()

## Holds the current line while the game is paused, and carries on afterwards.
func set_paused(on: bool) -> void:
	_player.stream_paused = on
	_background.stream_paused = on

func is_speaking() -> bool:
	return _busy or _background.playing

func _next() -> void:
	_busy = false
	if _queue.is_empty():
		return
	var line: Array = _queue.pop_front()
	var path := recording_path(line[0], line[1])
	if path != "":
		_player.stream = load(path)
		_player.volume_db = linear_to_db(volume)
		_player.play()
		_busy = true
	else:
		_next()  # not recorded: skip
