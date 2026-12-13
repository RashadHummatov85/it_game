## Main menu: Continue, New Game, Settings, Credits, Quit. The desk is shown dimmed behind it.
extends Control

const Style = preload("res://scripts/ui/menu_style.gd")
const DeskArt = preload("res://scripts/desk_art.gd")
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")
const Credits = preload("res://scripts/ui/credits.gd")

var main_box: Control
var settings_panel: Control
var credits: Control
var continue_btn: Button
var new_btn: Button
var _confirm: Label


func _ready() -> void:
	Game.running = false
	theme = Style.theme()

	var art := DeskArt.new()
	art.set_anchors_preset(PRESET_FULL_RECT)
	add_child(art)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.09, 0.72)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)

	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 12)
	main_box.custom_minimum_size = Vector2(380, 0)
	center.add_child(main_box)
	main_box.add_child(Style.title("IT Helpdesk", 56))
	var sub := Style.title("Start as a junior. Solve tickets. Climb the ranks.", 18)
	sub.add_theme_color_override("font_color", Style.MUTED)
	main_box.add_child(sub)
	main_box.add_child(Control.new())

	continue_btn = Style.button("Continue", true)
	continue_btn.pressed.connect(_on_continue)
	main_box.add_child(continue_btn)
	new_btn = Style.button("New game")
	new_btn.pressed.connect(_on_new_game)
	main_box.add_child(new_btn)
	_confirm = Label.new()
	_confirm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.add_theme_color_override("font_color", Style.ACCENT)
	_confirm.add_theme_font_size_override("font_size", 15)
	_confirm.visible = false
	main_box.add_child(_confirm)
	var settings_btn := Style.button("Settings")
	settings_btn.pressed.connect(func(): _show(settings_panel))
	main_box.add_child(settings_btn)
	var credits_btn := Style.button("Credits")
	credits_btn.pressed.connect(func(): _show(credits))
	main_box.add_child(credits_btn)
	var quit_btn := Style.button("Quit")
	quit_btn.pressed.connect(func(): get_tree().quit())
	main_box.add_child(quit_btn)

	settings_panel = SettingsPanel.new()
	settings_panel.closed.connect(func(): _show(main_box))
	center.add_child(settings_panel)
	credits = Credits.new()
	credits.closed.connect(func(): _show(main_box))
	center.add_child(credits)
	_show(main_box)

	var has_save := Game.has_save()
	continue_btn.visible = has_save
	(continue_btn if has_save else new_btn).grab_focus()


func _show(which: Control) -> void:
	for c in [main_box, settings_panel, credits]:
		c.visible = c == which
	if which == settings_panel:
		settings_panel.refresh()


func _on_continue() -> void:
	Game.continue_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_new_game() -> void:
	# Starting over erases saved progress, so ask once.
	if Game.has_save() and not _confirm.visible:
		_confirm.text = "This erases your saved XP, money and accessories. Click New game again to confirm."
		_confirm.visible = true
		return
	Game.new_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
