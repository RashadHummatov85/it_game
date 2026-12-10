## The "operating system" inside the monitor: app area, taskbar, toasts.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Ticket = preload("res://scripts/ticket.gd")
const HelpdeskApp = preload("res://scripts/apps/helpdesk_app.gd")
const AdminApp = preload("res://scripts/apps/admin_app.gd")
const ChartsApp = preload("res://scripts/apps/charts_app.gd")
const MarketApp = preload("res://scripts/apps/market_app.gd")
const XpBar = preload("res://scripts/xp_bar.gd")

const APP_NAMES := ["Helpdesk", "Workspace Admin", "Charts", "Market"]
const MID_BUBBLE_TIME := 5.0

const TASKBAR_H := 40.0

var helpdesk: Control
var admin: Control
var charts: Control
var market: Control
var xp_bar: Control
var _money_label: Label
var music_btn: Button
var volume_slider: HSlider
var _music: Node
var mid_bubble: PanelContainer
var _mid_label: Label
var _mid_time := 0.0
var _apps: Array[Control] = []
var _tab_buttons: Array[Button] = []
var _clock_label: Label
var _toast: PanelContainer
var _toast_label: Label
var _toast_time := 0.0


func _ready() -> void:
	clip_contents = true
	theme = UI.make_screen_theme()

	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)

	var app_area := Control.new()
	app_area.set_anchors_preset(PRESET_FULL_RECT)
	app_area.offset_bottom = -TASKBAR_H
	add_child(app_area)

	helpdesk = HelpdeskApp.new()
	admin = AdminApp.new()
	charts = ChartsApp.new()
	market = MarketApp.new()
	for app in [helpdesk, admin, charts, market]:
		app.set_anchors_preset(PRESET_FULL_RECT)
		app_area.add_child(app)
		_apps.append(app)
	helpdesk.open_app_requested.connect(_on_open_app_requested)

	_build_taskbar()
	_build_toast()
	_build_mid_bubble()
	show_app(0)

	Game.ticket_added.connect(_on_ticket_added)
	Game.ticket_changed.connect(_on_ticket_changed)
	Game.xp_changed.connect(_on_xp_changed)
	Game.money_changed.connect(func(_c): _refresh_taskbar())
	Game.mid_said.connect(show_mid_message)
	_refresh_taskbar()


func _process(delta: float) -> void:
	var tm := Time.get_time_dict_from_system()
	_clock_label.text = "%02d:%02d" % [tm["hour"], tm["minute"]]
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.4, 0.0, 1.0)
		_toast.visible = _toast_time > 0.0
	if _mid_time > 0.0:
		_mid_time -= delta
		mid_bubble.modulate.a = clampf(_mid_time / 0.4, 0.0, 1.0)
		mid_bubble.visible = _mid_time > 0.0


func show_app(index: int) -> void:
	for i in _apps.size():
		_apps[i].visible = i == index
		_tab_buttons[i].button_pressed = i == index


func toast(text: String, color := UI.BLUE) -> void:
	_toast_label.text = text
	_toast.add_theme_stylebox_override("panel", UI.box(Color("#202124"), 6, color, 2, 10))
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast_time = 4.0


func _build_taskbar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.box(Color("#202124"), 0, Color.TRANSPARENT, 0, 3))
	bar.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bar.offset_top = -TASKBAR_H
	add_child(bar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)

	var logo := UI.label(" ◆ Nimbus ", 13, Color("#8ab4f8"))
	row.add_child(logo)

	var group := ButtonGroup.new()
	for name in APP_NAMES:
		var b := Button.new()
		b.text = name
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_stylebox_override("normal", UI.box(Color("#303134"), 4, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("pressed", UI.box(Color("#174ea6"), 4, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("hover_pressed", UI.box(Color("#1a5bbf"), 4, Color.TRANSPARENT, 0, 3))
		var idx := _tab_buttons.size()
		b.pressed.connect(func(): show_app(idx))
		row.add_child(b)
		_tab_buttons.append(b)

	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(spacer)

	xp_bar = XpBar.new()
	xp_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(xp_bar)
	_money_label = UI.label("", 14, Color("#81c995"))
	row.add_child(_money_label)
	music_btn = Button.new()
	music_btn.focus_mode = FOCUS_NONE
	music_btn.tooltip_text = "Music on/off"
	music_btn.add_theme_font_size_override("font_size", 13)
	music_btn.add_theme_stylebox_override("normal", UI.box(Color("#303134"), 4, Color.TRANSPARENT, 0, 3))
	music_btn.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	music_btn.add_theme_stylebox_override("pressed", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	music_btn.pressed.connect(func(): if _music: _music.toggle_mute())
	row.add_child(music_btn)
	volume_slider = HSlider.new()
	volume_slider.custom_minimum_size = Vector2(60, 0)
	volume_slider.size_flags_vertical = SIZE_SHRINK_CENTER
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.focus_mode = FOCUS_NONE
	volume_slider.tooltip_text = "Music volume"
	volume_slider.value_changed.connect(func(v): if _music: _music.set_volume(v))
	row.add_child(volume_slider)
	_clock_label = UI.label("", 13, Color("#e8eaed"))
	row.add_child(_clock_label)
	row.add_child(UI.label(" ", 13))


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.visible = false
	_toast.mouse_filter = MOUSE_FILTER_IGNORE
	_toast.set_anchors_preset(PRESET_TOP_RIGHT)
	_toast.position = Vector2(size.x - 300, 10)
	_toast.custom_minimum_size = Vector2(280, 0)
	_toast_label = UI.label("", 13, Color.WHITE)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_child(_toast_label)
	add_child(_toast)


func _refresh_taskbar() -> void:
	var open := Game.open_ticket_count()
	_tab_buttons[0].text = "Helpdesk (%d)" % open if open > 0 else "Helpdesk"
	_money_label.text = "  " + Game.format_money(Game.money_cents) + "  "


func _on_xp_changed(_xp: int, delta: int) -> void:
	if delta == 0 or xp_bar == null:
		return
	# Floating "+13 XP" that rises from the XP bar and fades out.
	var l := UI.label("%+d XP" % delta, 22, Color("#fbbc04") if delta > 0 else UI.RED)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	var start := xp_bar.get_global_rect().get_center() - global_position + Vector2(-30, -40)
	l.position = start
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", start.y - 70, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


func _on_ticket_added(t) -> void:
	_refresh_taskbar()
	toast("New ticket #%d from %s" % [t.id, t.requester()])


func set_music(music: Node) -> void:
	_music = music
	volume_slider.set_value_no_signal(music.volume)
	music.settings_changed.connect(_refresh_music_ui)
	_refresh_music_ui()


func _refresh_music_ui() -> void:
	if _music == null:
		return
	music_btn.text = "Music: off" if _music.muted else "Music"
	music_btn.modulate = Color(1, 1, 1, 0.55) if _music.muted else Color.WHITE


func show_mid_message(text: String) -> void:
	_mid_label.text = text
	mid_bubble.reset_size()
	mid_bubble.visible = true
	mid_bubble.modulate.a = 1.0
	_mid_time = MID_BUBBLE_TIME


func _build_mid_bubble() -> void:
	# Chat bubble from the Mid colleague, at the top middle of the monitor.
	mid_bubble = PanelContainer.new()
	mid_bubble.visible = false
	mid_bubble.mouse_filter = MOUSE_FILTER_IGNORE
	mid_bubble.add_theme_stylebox_override("panel", UI.box(Color("#fff8e1"), 10, UI.ORANGE, 2, 10))
	mid_bubble.custom_minimum_size = Vector2(320, 0)
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(UI.label(Game.MID_NAME, 13, UI.ORANGE))
	_mid_label = UI.label("", 13)
	_mid_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mid_label.custom_minimum_size = Vector2(300, 0)
	v.add_child(_mid_label)
	mid_bubble.add_child(v)
	add_child(mid_bubble)
	mid_bubble.custom_minimum_size = Vector2(420, 0)
	_mid_label.custom_minimum_size = Vector2(400, 0)
	mid_bubble.resized.connect(func(): mid_bubble.position = Vector2((size.x - mid_bubble.size.x) / 2, 12))


func _on_open_app_requested(app_name: String) -> void:
	if app_name == "charts":
		show_app(2)
	else:
		show_app(1)


func _on_ticket_changed(t) -> void:
	_refresh_taskbar()
	match t.status_text():
		"Solved":
			if t.stars > 0:
				toast("Ticket #%d solved  %s  %+d XP" % [t.id, Ticket.stars_text(t.stars), t.xp_result], UI.GREEN)
		"Failed":
			toast("Ticket #%d failed.  %d XP" % [t.id, t.xp_result], UI.RED)
