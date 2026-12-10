## Entry point: puts the desk art on screen and the "computer" inside the monitor.
extends Control

const DeskArt = preload("res://scripts/desk_art.gd")
const ScreenOS = preload("res://scripts/screen_os.gd")
const DeskItems = preload("res://scripts/desk_items.gd")
const MusicPlayer = preload("res://scripts/music_player.gd")

var screen: Control
var desk_items: Control
var music: Node


func _ready() -> void:
	var art := DeskArt.new()
	art.set_anchors_preset(PRESET_FULL_RECT)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(art)

	screen = ScreenOS.new()
	screen.position = DeskArt.SCREEN_RECT.position
	screen.size = DeskArt.SCREEN_RECT.size
	add_child(screen)

	desk_items = DeskItems.new()
	desk_items.set_anchors_preset(PRESET_FULL_RECT)
	add_child(desk_items)

	# The rules panel is shown over the whole window, in front of the monitor.
	var rules: Control = screen.helpdesk.rules_box
	rules.reparent(self)
	rules.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	music = MusicPlayer.new()
	add_child(music)
	screen.set_music(music)


func _unhandled_input(event: InputEvent) -> void:
	# Debug shortcut for testing: F9 sends a new ticket right away.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		Game.spawn_ticket()
