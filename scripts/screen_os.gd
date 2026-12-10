## The "operating system" inside the monitor: app area, taskbar, toasts.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const HelpdeskApp = preload("res://scripts/apps/helpdesk_app.gd")
const AdminApp = preload("res://scripts/apps/admin_app.gd")

const TASKBAR_H := 34.0

var helpdesk: Control
var admin: Control
var _apps: Array[Control] = []
var _tab_buttons: Array[Button] = []
var _xp_label: Label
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
	for app in [helpdesk, admin]:
		app.set_anchors_preset(PRESET_FULL_RECT)
		app_area.add_child(app)
		_apps.append(app)
	helpdesk.open_admin_requested.connect(func(): show_app(1))

	_build_taskbar()
	_build_toast()
	show_app(0)

	Game.ticket_added.connect(_on_ticket_added)
	Game.ticket_changed.connect(_on_ticket_changed)
	Game.xp_changed.connect(func(_xp, _d): _refresh_taskbar())
	_refresh_taskbar()


func _process(delta: float) -> void:
	var tm := Time.get_time_dict_from_system()
	_clock_label.text = "%02d:%02d" % [tm["hour"], tm["minute"]]
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.4, 0.0, 1.0)
		_toast.visible = _toast_time > 0.0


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

	var logo := UI.label("  ◆ NimbusOS ", 13, Color("#8ab4f8"))
	row.add_child(logo)

	var group := ButtonGroup.new()
	for name in ["Helpdesk", "Workspace Admin"]:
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

	_xp_label = UI.label("", 13, Color("#e8eaed"))
	row.add_child(_xp_label)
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
	var next := Game.next_rank_xp()
	var progress := "  %d / %d XP" % [Game.xp, next] if next > 0 else "  %d XP" % Game.xp
	_xp_label.text = "%s%s   " % [Game.rank_name(), progress]


func _on_ticket_added(t) -> void:
	_refresh_taskbar()
	toast("New ticket #%d from %s" % [t.id, t.requester()])


func _on_ticket_changed(t) -> void:
	_refresh_taskbar()
	match t.status_text():
		"Solved":
			toast("Ticket #%d solved!  +%d XP" % [t.id, Game.XP_SOLVED], UI.GREEN)
		"Failed":
			toast("Ticket #%d was not solved correctly.  %d XP" % [t.id, Game.XP_WRONG], UI.RED)
		"Expired":
			toast("Ticket #%d ran out of time.  %d XP" % [t.id, Game.XP_EXPIRED], UI.ORANGE)
