## Entry point: puts the desk art on screen and the "computer" inside the monitor.
extends Control

const DeskArt = preload("res://scripts/desk_art.gd")
const ScreenOS = preload("res://scripts/screen_os.gd")

var screen: Control


func _ready() -> void:
	var art := DeskArt.new()
	art.set_anchors_preset(PRESET_FULL_RECT)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(art)

	screen = ScreenOS.new()
	screen.position = DeskArt.SCREEN_RECT.position
	screen.size = DeskArt.SCREEN_RECT.size
	add_child(screen)


func _unhandled_input(event: InputEvent) -> void:
	# Debug shortcut for testing: F2 sends a new ticket right away.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		Game.spawn_ticket()
