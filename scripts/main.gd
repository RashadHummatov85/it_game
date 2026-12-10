## Entry point: puts the desk art on screen and the "computer" inside the monitor.
extends Control

const DeskArt = preload("res://scripts/desk_art.gd")
const ScreenOS = preload("res://scripts/screen_os.gd")
const DeskItems = preload("res://scripts/desk_items.gd")
const PauseMenu = preload("res://scripts/ui/pause_menu.gd")

var screen: Control
var desk_items: Control
var pause_menu: Control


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

	if not Game.show_rules_on_start:
		rules.visible = false
	# After the rules are closed, point at the Helpdesk icon (first time only).
	rules.visibility_changed.connect(func(): if not rules.visible: screen.start_desktop_help())
	if not rules.visible:
		screen.start_desktop_help.call_deferred()

	screen.set_music(Music)
	screen.menu_requested.connect(open_pause)

	pause_menu = PauseMenu.new()
	pause_menu.set_anchors_preset(PRESET_FULL_RECT)
	add_child(pause_menu)

	Game.running = true


func open_pause() -> void:
	pause_menu.open()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	# Esc: in an app it goes to the desktop (handled by the screen); on the desktop it pauses.
	if event.keycode == KEY_ESCAPE and not get_tree().paused:
		open_pause()
		get_viewport().set_input_as_handled()
	# Debug shortcut for testing: F9 sends a new ticket right away.
	elif event.keycode == KEY_F9:
		Game.spawn_ticket()
