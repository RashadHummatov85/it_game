## Plays calm background music on a loop (autoload named "Music", keeps playing in menus and pause).
## Volume and mute are set from the taskbar or Settings, and saved by the Settings autoload.
extends Node

## Add more tracks here (CC0 / public domain only, and list them in audio/music/LICENSES.md).
const TRACKS := [
	"res://audio/music/calm_desk.ogg",
]

signal settings_changed

const DEFAULT_VOLUME := 0.15  # Quiet by default: barely there in the background.

var volume := DEFAULT_VOLUME  # 0..1
var muted := false
var player: AudioStreamPlayer
var _index := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	add_child(player)
	player.finished.connect(_next)
	_apply_volume()
	_play(0)


func _play(i: int) -> void:
	if TRACKS.is_empty():
		return
	_index = i % TRACKS.size()
	var stream = load(TRACKS[_index])
	if stream == null:
		return
	player.stream = stream
	player.play()


func _next() -> void:
	_play(_index + 1)


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()


func toggle_mute() -> void:
	muted = not muted
	_apply_volume()


func _apply_volume() -> void:
	if player == null:
		return
	player.volume_db = linear_to_db(volume * 0.6) if volume > 0.0 else -80.0
	player.stream_paused = muted
	settings_changed.emit()
