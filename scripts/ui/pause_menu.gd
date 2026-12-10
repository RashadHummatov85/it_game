## Pause menu (Esc on the desktop, or "II Menu" in the taskbar). Pauses the game and ticket timers.
extends Control

const Style = preload("res://scripts/ui/menu_style.gd")
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")

var main_box: Control
var settings_panel: Control
var resume_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Style.theme()
	visible = false
	var overlay := Style.overlay()
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	overlay.add_child(center)

	main_box = Style.panel(Vector2(400, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	main_box.add_child(v)
	v.add_child(Style.title("Paused"))
	resume_btn = Style.button("Resume", true)
	resume_btn.pressed.connect(close)
	v.add_child(resume_btn)
	var settings_btn := Style.button("Settings")
	settings_btn.pressed.connect(_show_settings.bind(true))
	v.add_child(settings_btn)
	var menu_btn := Style.button("Save and go to main menu")
	menu_btn.pressed.connect(_to_main_menu)
	v.add_child(menu_btn)
	var quit_btn := Style.button("Save and quit")
	quit_btn.pressed.connect(_quit)
	v.add_child(quit_btn)
	center.add_child(main_box)

	settings_panel = SettingsPanel.new()
	settings_panel.visible = false
	settings_panel.closed.connect(_show_settings.bind(false))
	center.add_child(settings_panel)


func open() -> void:
	visible = true
	_show_settings(false)
	get_tree().paused = true
	resume_btn.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


func _show_settings(on: bool) -> void:
	main_box.visible = not on
	settings_panel.visible = on
	if on:
		settings_panel.refresh()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if settings_panel.visible:
			_show_settings(false)
		else:
			close()
		get_viewport().set_input_as_handled()


func _to_main_menu() -> void:
	Game.save_progress()
	Game.running = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _quit() -> void:
	Game.save_progress()
	get_tree().quit()
