extends Node

## ==========================================
## voice.gd (autoload "Voice")
## Speaks story lines. Each line has a stable ID: "<speaker>_<first 8 of md5(text)>",
## e.g. "haris_1a2b3c4d" (narration uses "narrator", the player "you").
## If res://sounds/voice/<id>.ogg|.wav|.mp3 exists it plays that recording;
## otherwise it falls back to the OS text-to-speech as a placeholder.
## Run tools/export_voice_lines.gd to get the full list of IDs and texts to record.
## ==========================================

const VOICE_DIR := "res://sounds/voice/"
const EXTENSIONS := ["ogg", "wav", "mp3"]
## Placeholder TTS: each speaker gets a fixed voice/pitch so characters sound distinct.
const TTS_PITCH := {"narrator": 1.0, "you": 1.05, "haris": 0.9}
const TTS_RATE := 1.05

var enabled := true
var volume := 0.9  ## 0–1, recordings and TTS

var _player := AudioStreamPlayer.new()
var _queue: Array = []  ## [[speaker, text], ...] waiting after the current line
var _busy := false
var _tts_voices: PackedStringArray = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player.bus = &"Voice"
	add_child(_player)
	_player.finished.connect(_next)
	if _tts_ok():
		_tts_voices = DisplayServer.tts_get_voices_for_language("en")
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, func(_id): _next.call_deferred())
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, func(_id): pass)

## The OS speech engine calls these after Godot frees this node unless they're removed: that
## crashed the game on exit (signal 11).
func _exit_tree() -> void:
	if _tts_ok():
		DisplayServer.tts_stop()
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, Callable())
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, Callable())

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

func stop() -> void:
	_queue.clear()
	_busy = false
	_player.stop()
	if _tts_ok():
		DisplayServer.tts_stop()

## Holds the current line while the game is paused, and carries on afterwards.
func set_paused(on: bool) -> void:
	_player.stream_paused = on
	if _tts_ok():
		if on:
			DisplayServer.tts_pause()
		else:
			DisplayServer.tts_resume()

func is_speaking() -> bool:
	return _busy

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
	elif _tts_ok() and not _tts_voices.is_empty():
		var key := speaker_key(line[0])
		var voice: String = _tts_voices[abs(key.hash()) % _tts_voices.size()] if key != "narrator" else _tts_voices[0]
		DisplayServer.tts_speak(line[1], voice, int(volume * Settings.voice_gain() * 100), TTS_PITCH.get(key, 1.0), TTS_RATE)
		_busy = true
	else:
		_next()  # nothing can voice it (e.g. headless): skip

func _tts_ok() -> bool:
	return ProjectSettings.get_setting("audio/general/text_to_speech", false) and DisplayServer.get_name() != "headless"
