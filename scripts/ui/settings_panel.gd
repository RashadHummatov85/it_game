## Settings: music, display and the list of controls. Used by the main menu and the pause menu.
extends PanelContainer

const Style = preload("res://scripts/ui/menu_style.gd")

signal closed

var volume_slider: HSlider
var mute_check: Button
var fullscreen_check: Button
var size_option: OptionButton


func _ready() -> void:
	custom_minimum_size = Vector2(620, 0)
	add_theme_stylebox_override("panel", Style.panel().get_theme_stylebox("panel"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	v.add_child(Style.title("Settings", 28))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)

	grid.add_child(_label("Music volume"))
	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.custom_minimum_size = Vector2(260, 24)
	volume_slider.value_changed.connect(func(x): Music.set_volume(x))
	grid.add_child(volume_slider)

	grid.add_child(_label("Play music"))
	mute_check = _toggle()
	mute_check.tooltip_text = "Plays the albums you bought in the Market."
	mute_check.toggled.connect(func(on):
		if on != Music.is_playing():
			Music.toggle_play()
		refresh())
	grid.add_child(mute_check)

	grid.add_child(_label("Fullscreen"))
	fullscreen_check = _toggle()
	fullscreen_check.toggled.connect(func(on):
		Settings.set_fullscreen(on)
		size_option.disabled = on
		_toggle_text(fullscreen_check))
	grid.add_child(fullscreen_check)

	grid.add_child(_label("Window size"))
	size_option = OptionButton.new()
	for sz in Settings.WINDOW_SIZES:
		size_option.add_item("%d × %d" % [sz.x, sz.y])
	size_option.item_selected.connect(func(i): Settings.set_window_size(i))
	grid.add_child(size_option)

	v.add_child(HSeparator.new())
	v.add_child(_label("Controls", 20))
	var keys := Label.new()
	keys.add_theme_font_size_override("font_size", 15)
	keys.add_theme_color_override("font_color", Style.MUTED)
	keys.text = (
		"Mouse: click desktop icons, buttons and tickets; drag blocks in Flow Studio\n"
		+ "F1-F8: open Helpdesk / Admin / Charts / Flow Studio / Market / Email / Byte Chase / Settings\n"
		+ "Ctrl+Tab (Ctrl+Shift+Tab): switch between open apps\n"
		+ "Esc: close the app to the desktop; on the desktop, open this menu\n"
		+ "F9: new ticket right away (testing)"
	)
	v.add_child(keys)

	var back := Style.button("Back", true)
	back.pressed.connect(func(): closed.emit())
	v.add_child(back)
	refresh()


func refresh() -> void:
	volume_slider.set_value_no_signal(Music.volume)
	mute_check.set_pressed_no_signal(Music.is_playing())
	mute_check.disabled = not Music.has_music()
	if not Music.has_music():
		mute_check.tooltip_text = "Buy a music album in the Market first."
	fullscreen_check.set_pressed_no_signal(Settings.fullscreen)
	size_option.select(Settings.window_size_index)
	size_option.disabled = Settings.fullscreen
	_toggle_text(mute_check)
	_toggle_text(fullscreen_check)


## An On/Off switch button (easier to see than a small check box).
func _toggle() -> Button:
	var b := Style.button("Off")
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(110, 38)
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed"))
	return b


func _toggle_text(b: Button) -> void:
	b.text = "On" if b.button_pressed else "Off"
	b.modulate = Color(0.55, 1.0, 0.6) if b.button_pressed else Color.WHITE


func _label(text: String, font_size := 17) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Style.TEXT)
	return l
