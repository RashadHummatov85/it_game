## The music player (autoload named "Music"). Keeps playing in menus and pause.
## Music is OFF at the start. It only plays albums you bought in the Market (Game.ALBUMS),
## and you control it from the player card in the taskbar tray (the ^ button).
## Volume and the last album/track are saved by the Settings autoload.
extends Node

signal settings_changed  # volume or play/pause changed
signal track_changed  # another track (or album) was picked

const DEFAULT_VOLUME := 0.15  # Quiet by default: barely there in the background.

var volume := DEFAULT_VOLUME  # 0..1
var player: AudioStreamPlayer
var album_id := ""  # Album that is loaded in the player ("" = none bought yet).
var track_index := 0
var _paused_at := 0.0  # Where to continue after a pause.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = AudioStreamPlayer.new()
	add_child(player)
	player.finished.connect(func(): _skip(1, true))  # album keeps going
	_apply_volume()
	Game.items_changed.connect(_on_items_changed)


# ------------------------------------------------------------------ library

## Album ids the player owns, in Market order.
func owned_albums() -> Array[String]:
	var out: Array[String] = []
	for id in Game.ALBUMS:
		if Game.owned_items.has(id):
			out.append(id)
	return out


func has_music() -> bool:
	return not owned_albums().is_empty()


func album() -> Dictionary:
	return Game.ALBUMS.get(album_id, {})


func track() -> Dictionary:
	var a := album()
	if a.is_empty():
		return {}
	return a["tracks"][track_index % a["tracks"].size()]


func _on_items_changed() -> void:
	# The first album you buy is loaded into the player (still paused: you press play).
	if album_id.is_empty() or not Game.owned_items.has(album_id):
		var owned := owned_albums()
		album_id = owned[0] if not owned.is_empty() else ""
		track_index = 0
		_paused_at = 0.0
		player.stop()
		track_changed.emit()
		settings_changed.emit()


# ------------------------------------------------------------------ controls

func is_playing() -> bool:
	return player.playing and not player.stream_paused


func play() -> void:
	if not has_music():
		return
	if album_id.is_empty() or not Game.owned_items.has(album_id):
		album_id = owned_albums()[0]
	if player.stream == null or player.stream.resource_path != track()["file"]:
		_load_track(_paused_at)
	elif not player.playing:
		player.play(_paused_at)
	player.stream_paused = false
	settings_changed.emit()


func pause() -> void:
	if player.playing:
		_paused_at = player.get_playback_position()
	player.stream_paused = true
	settings_changed.emit()


func toggle_play() -> void:
	if is_playing():
		pause()
	else:
		play()


func next_track() -> void:
	_skip(1, is_playing())


func previous_track() -> void:
	# Like real players: "back" restarts the song unless you are at the very start.
	if position() > 3.0:
		seek(0.0)
		return
	_skip(-1, is_playing())


func _skip(step: int, keep_playing: bool) -> void:
	var a := album()
	if a.is_empty():
		return
	track_index = (track_index + step + a["tracks"].size()) % a["tracks"].size()
	_paused_at = 0.0
	_load_track(0.0, keep_playing)


## Loads an album you own and starts its first track.
func play_album(id: String) -> void:
	if not Game.owned_items.has(id) or not Game.ALBUMS.has(id):
		return
	album_id = id
	track_index = 0
	_paused_at = 0.0
	_load_track(0.0, true)


func seek(seconds: float) -> void:
	_paused_at = maxf(0.0, seconds)
	if player.playing:
		player.seek(_paused_at)


## Seconds into the current track.
func position() -> float:
	return player.get_playback_position() if player.playing and not player.stream_paused else _paused_at


func length() -> float:
	return player.stream.get_length() if player.stream != null else 0.0


func _load_track(from := 0.0, start := true) -> void:
	var t := track()
	if t.is_empty():
		return
	var stream = load(t["file"])
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = false
	player.stream = stream
	if start:
		player.play(from)
		player.stream_paused = false
	else:
		player.stop()
	track_changed.emit()
	settings_changed.emit()


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()


func _apply_volume() -> void:
	if player == null:
		return
	player.volume_db = linear_to_db(volume * 0.6) if volume > 0.0 else -80.0
	settings_changed.emit()


static func format_time(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
