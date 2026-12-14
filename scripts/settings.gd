## Player settings (autoload named "Settings"): music volume and last song, fullscreen, window size, taskbar order.
## Saved to user://settings.cfg and applied at start.
extends Node

const PATH := "user://settings.cfg"
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]

var fullscreen := false
var window_size_index := 0
## Order of the app buttons on the in-game taskbar (the player can drag them around).
var taskbar_order: Array[String] = ["helpdesk", "admin", "charts", "flows", "market", "email", "arcade", "settings"]
## In-game desktop background (see scripts/ui/wallpaper.gd).
var wallpaper := "nimbus"
signal wallpaper_changed
var _loading := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	Music.settings_changed.connect(func(): if not _loading: save_settings())
	Music.track_changed.connect(func(): if not _loading: save_settings())


func load_settings() -> void:
	_loading = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		# Saves from before the quieter default (no "volume_v2" key) start at the new quiet volume.
		if cfg.has_section_key("audio", "volume_v2"):
			Music.set_volume(cfg.get_value("audio", "music_volume", Music.DEFAULT_VOLUME))
		# Music always starts paused; the player remembers the last album and song.
		Music.album_id = cfg.get_value("audio", "album", "")
		Music.track_index = cfg.get_value("audio", "track", 0)
		fullscreen = cfg.get_value("display", "fullscreen", false)
		window_size_index = clampi(cfg.get_value("display", "window_size", 0), 0, WINDOW_SIZES.size() - 1)
		wallpaper = cfg.get_value("game", "wallpaper", "nimbus")
		var order: Array = cfg.get_value("game", "taskbar_order", [])
		for id in taskbar_order:
			if not order.has(id):
				order.append(id)
		taskbar_order.assign(order.filter(func(id): return taskbar_order.has(id)))
	_loading = false
	apply_display()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", Music.volume)
	cfg.set_value("audio", "album", Music.album_id)
	cfg.set_value("audio", "track", Music.track_index)
	cfg.set_value("audio", "volume_v2", true)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "window_size", window_size_index)
	cfg.set_value("game", "taskbar_order", Array(taskbar_order))
	cfg.set_value("game", "wallpaper", wallpaper)
	cfg.save(PATH)


func set_wallpaper(id: String) -> void:
	wallpaper = id
	wallpaper_changed.emit()
	save_settings()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_display()
	save_settings()


func set_window_size(index: int) -> void:
	window_size_index = index
	apply_display()
	save_settings()


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var sz: Vector2i = WINDOW_SIZES[window_size_index]
		DisplayServer.window_set_size(sz)
		var screen_size := DisplayServer.screen_get_size()
		DisplayServer.window_set_position((screen_size - sz) / 2)
