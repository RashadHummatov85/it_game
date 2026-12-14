## The "operating system" inside the monitor: desktop with app icons, app windows,
## taskbar, quick app switching, toasts and the Mid chat bubble.
##
## Switching apps without Alt+Tab (which would leave the game):
##   F1-F8        open Helpdesk / Workspace Admin / Charts / Flow Studio / Market / Email / Byte Chase / Settings
##   Ctrl+Tab     next open app (Ctrl+Shift+Tab: previous)
##   Esc          back to the desktop (on the desktop: pause menu)
extends Control

signal menu_requested
signal look_requested(display: int)  # 1 = main monitor, 2 = second monitor.

const UI = preload("res://scripts/ui_kit.gd")
const Ticket = preload("res://scripts/ticket.gd")
const HelpdeskApp = preload("res://scripts/apps/helpdesk_app.gd")
const AdminApp = preload("res://scripts/apps/admin_app.gd")
const ChartsApp = preload("res://scripts/apps/charts_app.gd")
const FlowApp = preload("res://scripts/apps/flow_app.gd")
const MarketApp = preload("res://scripts/apps/market_app.gd")
const EmailApp = preload("res://scripts/apps/email_app.gd")
const ArcadeApp = preload("res://scripts/apps/arcade_app.gd")
const SettingsApp = preload("res://scripts/apps/settings_app.gd")
const Wallpaper = preload("res://scripts/ui/wallpaper.gd")
const XpBar = preload("res://scripts/xp_bar.gd")
const DesktopIcon = preload("res://scripts/desktop_icon.gd")
const Tutorial = preload("res://scripts/ui/tutorial.gd")
const MusicCard = preload("res://scripts/ui/music_card.gd")

## App id -> name, hotkey and icon look. Order = F1..F5.
const APPS := [
	{"id": "helpdesk", "name": "Helpdesk", "key": KEY_F1, "color": Color("#1a73e8"), "glyph": "?"},
	{"id": "admin", "name": "Workspace Admin", "key": KEY_F2, "color": Color("#ea4335"), "glyph": "@"},
	{"id": "charts", "name": "Charts", "key": KEY_F3, "color": Color("#188038"), "glyph": "%"},
	{"id": "flows", "name": "Flow Studio", "key": KEY_F4, "color": Color("#e37400"), "glyph": ">"},
	{"id": "market", "name": "Market", "key": KEY_F5, "color": Color("#a142f4"), "glyph": "$"},
	{"id": "email", "name": "Email", "key": KEY_F6, "color": Color("#c5221f"), "glyph": "✉"},
	{"id": "arcade", "name": "Byte Chase", "key": KEY_F7, "color": Color("#0b7a4b"), "glyph": "◆"},
	{"id": "settings", "name": "Settings", "key": KEY_F8, "color": Color("#5f6368"), "glyph": "≡"},
]
const MID_BUBBLE_TIME := 5.0
const TASKBAR_H := 40.0
const WINDOW_BAR_H := 26.0

var helpdesk: Control
var admin: Control
var charts: Control
var flows: Control
var market: Control
var email: Control
var arcade: Control
var settings_app: Control
var wallpaper: Control
var xp_bar: Control
var desktop: Control
var current_app := ""  # "" = desktop
var tutorial: Control
var open_apps: Array[String] = []  # Open apps in taskbar order (Settings.taskbar_order, drag to change).
var _windows := {}  # id -> window Control (frame + app)
var _app_nodes := {}  # id -> app Control
var _icons := {}  # id -> DesktopIcon
var _task_row: Control  # Taskbar buttons, placed by _layout_tasks (so they can slide).
const TASK_GAP := 4.0
const NOTIF_TIME := 5.0
var notif: PanelContainer  # "New ticket" notification (bottom right).
var notif_title: Label
var notif_body: Label
var _notif_tween: Tween
var _notif_app := "helpdesk"
var _notif_icon: PanelContainer
var _notif_glyph: Label
var _notif_head: Label
var _ding: AudioStreamPlayer
var screen2: Control = null  # The second monitor (set by the game scene when you own one).
var on_screen2 := ""  # App whose window is on the second monitor ("" = none).
var _move_btns := {}  # app id -> ⇄ button in the window title bar
var _app_area: Control
var _task_area: Control  # Space left for app buttons between Menu and the XP bar.
var _drag_id := ""  # App whose taskbar button is being dragged.
var _drag_grab := 0.0
var _taskbar_dirty := false  # Something changed during a drag: rebuild the buttons after it.
var _task_buttons := {}  # id -> Button
var _money_label: Label
var music_card: PanelContainer  # The music player (only after you own an album).
var music_hint: Label
var tray_title: Label
var shift_status_btn: Button  # "Off shift" / "On shift" / "On break" in the taskbar.
var now_playing_btn: Button  # Small ♪ next to the tray button while music plays.
var tray: PanelContainer  # Quick settings popup (music, fullscreen).
var tray_btn: Button
var fullscreen_btn: Button
var _tray_catcher: Control
var mid_bubble: PanelContainer
var _mid_label: Label
var _mid_time := 0.0
var _clock_label: Label
var _toast: PanelContainer
var _toast_label: Label
var _toast_time := 0.0
var _switcher: PanelContainer
var _switcher_label: RichTextLabel
var _switcher_time := 0.0


func _ready() -> void:
	clip_contents = true
	theme = UI.make_screen_theme()

	var app_area := Control.new()
	app_area.set_anchors_preset(PRESET_FULL_RECT)
	app_area.offset_bottom = -TASKBAR_H
	add_child(app_area)
	_app_area = app_area

	_build_desktop(app_area)

	helpdesk = HelpdeskApp.new()
	admin = AdminApp.new()
	charts = ChartsApp.new()
	flows = FlowApp.new()
	market = MarketApp.new()
	email = EmailApp.new()
	arcade = ArcadeApp.new()
	settings_app = SettingsApp.new()
	var nodes := [helpdesk, admin, charts, flows, market, email, arcade, settings_app]
	for i in APPS.size():
		var info: Dictionary = APPS[i]
		_app_nodes[info["id"]] = nodes[i]
		var win := _make_window(info, nodes[i])
		win.visible = false
		app_area.add_child(win)
		_windows[info["id"]] = win
	helpdesk.open_app_requested.connect(open_app)

	_build_taskbar()
	_build_tray()
	_build_toast()
	_build_mid_bubble()
	_build_switcher()
	tutorial = Tutorial.new()
	tutorial.screen = self
	tutorial.finished.connect(func(id):
		if not Game.seen_tutorials.has(id):
			Game.seen_tutorials.append(id))
	add_child(tutorial)
	# Ticket clocks stop while you read a help note.
	tutorial.visibility_changed.connect(func(): Game.help_showing = tutorial.visible)
	helpdesk.ticket_opened.connect(_on_ticket_opened)
	show_desktop()

	Game.ticket_added.connect(_on_ticket_added)
	Game.email_added.connect(_on_email_added)
	Game.emails_changed.connect(_refresh_taskbar)
	Game.game_invite_changed.connect(_refresh_taskbar)
	Game.play_online_requested.connect(func(_who):
		open_app("arcade")
		if arcade.state != "play":
			arcade.show_menu())
	Game.incident.connect(func(text): toast("⚠ " + text, UI.RED))
	Game.ticket_changed.connect(_on_ticket_changed)
	Game.xp_changed.connect(_on_xp_changed)
	Game.money_changed.connect(func(_c): _refresh_taskbar())
	Game.mid_said.connect(show_mid_message)
	Game.shift_changed.connect(_refresh_shift_status)
	_refresh_taskbar()
	_refresh_shift_status()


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
	if _switcher_time > 0.0:
		_switcher_time -= delta
		_switcher.visible = _switcher_time > 0.0


# ------------------------------------------------------------------ windows

func open_app(id: String) -> void:
	if not _windows.has(id):
		return
	if not open_apps.has(id):
		open_apps.append(id)
		_sort_open_apps()
	if id == on_screen2:
		look_requested.emit(2)  # It's on the other monitor: look there.
		_refresh_taskbar()
		return
	current_app = id
	for k in _windows:
		if k != on_screen2:
			_windows[k].visible = k == id
	desktop.visible = false
	_refresh_taskbar()


func show_desktop() -> void:
	current_app = ""
	for k in _windows:
		if k != on_screen2:
			_windows[k].visible = false
	desktop.visible = true
	_refresh_taskbar()


func minimize_app(id: String) -> void:
	if id == on_screen2:
		_bring_back(id)
		_windows[id].visible = false
		look_requested.emit(1)
		_refresh_taskbar()
	elif current_app == id:
		show_desktop()


func close_app(id: String) -> void:
	open_apps.erase(id)
	if id == on_screen2:
		_bring_back(id)
		_windows[id].visible = false
		_refresh_taskbar()
	elif current_app == id:
		show_desktop()
	else:
		_refresh_taskbar()


# ------------------------------------------------------------------ second monitor

## Turns the second monitor on or off (owned and placed in the Market).
func set_second_screen(s2: Control) -> void:
	if s2 == null and not on_screen2.is_empty():
		var id := on_screen2
		_bring_back(id)
		open_app(id)
	screen2 = s2
	for id in _move_btns:
		_move_btns[id].visible = screen2 != null
	_refresh_taskbar()


## Sends an app window to the other monitor (like Win+Shift+Arrow on Windows).
func move_to_other_screen(id: String) -> void:
	if screen2 == null or not _windows.has(id):
		return
	if id == on_screen2:
		_bring_back(id)
		open_app(id)
		look_requested.emit(1)
		return
	if not on_screen2.is_empty():  # Only one window per display: swap the old one back.
		var old := on_screen2
		_bring_back(old)
		_windows[old].visible = false
	if not open_apps.has(id):
		open_apps.append(id)
		_sort_open_apps()
	var win: Control = _windows[id]
	win.reparent(screen2.app_area, false)
	win.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	win.visible = true
	on_screen2 = id
	_move_btns[id].tooltip_text = "Move back to the main monitor (Ctrl+Shift+←)"
	if current_app == id:
		show_desktop()
	else:
		_refresh_taskbar()
	look_requested.emit(2)


func _bring_back(id: String) -> void:
	if on_screen2 != id:
		return
	var win: Control = _windows[id]
	win.reparent(_app_area, false)
	win.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	on_screen2 = ""
	_move_btns[id].tooltip_text = "Move to the second monitor (Ctrl+Shift+→)"


func _sort_open_apps() -> void:
	open_apps.sort_custom(func(a, b): return Settings.taskbar_order.find(a) < Settings.taskbar_order.find(b))


## Moves a taskbar button: puts app `id` just before (or after) app `target`. Saved in settings.
func move_task(id: String, target: String, after := false) -> void:
	if id == target:
		return
	var order: Array[String] = Settings.taskbar_order
	order.erase(id)
	var i := order.find(target)
	order.insert(i + 1 if after else i, id)
	Settings.save_settings()
	_sort_open_apps()
	_refresh_taskbar()


## A taskbar button you can drag left or right. While you drag, the other buttons slide
## out of the way (like the Windows taskbar); letting go saves the new order.
class TaskButton extends Button:
	var app_id := ""
	var screen: Control
	var dragged := false  # True after a drag, so letting go doesn't also click the button.
	var _press_x = null

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press_x = (get_transform() * event.position).x  # In taskbar-row coordinates.
				dragged = false
			else:
				_press_x = null
				if screen._drag_id == app_id:
					screen.end_task_drag()
		elif event is InputEventMouseMotion and _press_x != null:
			var x: float = (get_transform() * event.position).x
			if not dragged and absf(x - _press_x) > 6.0:
				dragged = true
				screen.begin_task_drag(app_id, _press_x)
			if dragged:
				screen.update_task_drag(x)


func begin_task_drag(id: String, from_x: float) -> void:
	var b: Control = _task_buttons.get(id)
	if b == null:
		return
	_drag_id = id
	b.dragged = true
	_drag_grab = from_x - b.position.x
	_task_row.move_child(b, -1)  # Draw the dragged button on top.
	b.modulate = Color(1, 1, 1, 0.9)
	b.scale = Vector2(1.04, 1.04)
	b.pivot_offset = b.size / 2.0


func update_task_drag(mouse_x: float) -> void:
	var b: Control = _task_buttons.get(_drag_id)
	if b == null:
		return
	b.position.x = clampf(mouse_x - _drag_grab, -8.0, maxf(0.0, float(_task_row.get_meta("used_w", 0.0)) - b.size.x) + 8.0)
	# Where would the dragged button go? Count the other buttons whose middle is left of the
	# mouse (using where they sit now), so a neighbour slides over once you pass its middle.
	var center := mouse_x
	var idx := 0
	for id in open_apps:
		if id == _drag_id or not _task_buttons.has(id):
			continue
		var other: Control = _task_buttons[id]
		if center > float(other.get_meta("slot_x", other.position.x)) + other.size.x / 2.0:
			idx += 1
	if open_apps.find(_drag_id) != idx:
		open_apps.erase(_drag_id)
		open_apps.insert(idx, _drag_id)
		_layout_tasks(true)


func end_task_drag() -> void:
	var b: Control = _task_buttons.get(_drag_id)
	_drag_id = ""
	if b != null:
		b.modulate = Color.WHITE
		b.scale = Vector2.ONE
	_save_task_order()
	_layout_tasks(true)
	if _taskbar_dirty:
		_taskbar_dirty = false
		_refresh_taskbar.call_deferred()


## Writes the order of the open apps into Settings.taskbar_order (closed apps keep their places).
func _save_task_order() -> void:
	var order: Array[String] = Settings.taskbar_order
	var slots: Array[int] = []
	for id in open_apps:
		slots.append(order.find(id))
	slots.sort()
	for i in open_apps.size():
		order[slots[i]] = open_apps[i]
	Settings.save_settings()


## Puts the taskbar buttons in place. animate = slide there smoothly.
func _layout_tasks(animate: bool) -> void:
	if _task_row == null:
		return
	var x := 0.0
	var h := _task_row.size.y
	# Shrink every button the same amount when they don't all fit (like Windows).
	var natural := 0.0
	var count := 0
	for id in open_apps:
		if _task_buttons.has(id):
			natural += _task_buttons[id].get_meta("natural_w", 100.0)
			count += 1
	var room := (_task_area.size.x if _task_area != null else natural) - TASK_GAP * maxf(0.0, count - 1)
	var factor := 1.0 if natural <= room or natural <= 0.0 else maxf(0.0, room) / natural
	for id in open_apps:
		var b: Control = _task_buttons.get(id)
		if b == null:
			continue
		b.custom_minimum_size.x = maxf(30.0, float(b.get_meta("natural_w", 100.0)) * factor)
		b.size = Vector2(b.custom_minimum_size.x, h)
		b.set_meta("slot_x", x)
		if id != _drag_id:
			var target := Vector2(x, 0)
			if b.has_meta("tween"):
				var old: Tween = b.get_meta("tween")
				if old.is_valid():
					old.kill()
			if animate and is_inside_tree():
				var tw := b.create_tween()
				tw.tween_property(b, "position", target, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				b.set_meta("tween", tw)
			else:
				b.position = target
		x += b.size.x + TASK_GAP
	_task_row.set_meta("used_w", maxf(0.0, x - TASK_GAP))


## Ctrl+Tab style switching between open apps (and the desktop).
func cycle_apps(step: int) -> void:
	var order: Array[String] = [""]
	order.append_array(open_apps.filter(func(a): return a != on_screen2))
	var i := order.find(current_app)
	var next: String = order[(i + step + order.size()) % order.size()]
	if next == "":
		show_desktop()
	else:
		open_app(next)
	_show_switcher(order)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k := event as InputEventKey
	if screen2 != null and k.ctrl_pressed and k.shift_pressed and k.keycode in [KEY_RIGHT, KEY_LEFT]:
		if k.keycode == KEY_RIGHT and current_app != "":
			move_to_other_screen(current_app)
		elif k.keycode == KEY_LEFT and on_screen2 != "":
			move_to_other_screen(on_screen2)
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_TAB and k.ctrl_pressed:
		cycle_apps(-1 if k.shift_pressed else 1)
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_ESCAPE and tray.visible:
		toggle_tray(false)
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_ESCAPE and current_app != "":
		show_desktop()
		get_viewport().set_input_as_handled()
		return
	for info in APPS:
		if k.keycode == info["key"] and not k.ctrl_pressed and not k.alt_pressed:
			open_app(info["id"])
			get_viewport().set_input_as_handled()
			return


func _make_window(info: Dictionary, app: Control) -> Control:
	var win := VBoxContainer.new()
	win.set_anchors_preset(PRESET_FULL_RECT)
	win.add_theme_constant_override("separation", 0)
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, WINDOW_BAR_H)
	bar.add_theme_stylebox_override("panel", UI.box(Color("#dee1e6"), 0, Color.TRANSPARENT, 0, 2))
	var row := HBoxContainer.new()
	bar.add_child(row)
	var title := UI.label("  %s   (F%d)" % [info["name"], APPS.find(info) + 1], 12, UI.TEXT_MUTED)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(title)
	var mv := UI.button("⇄", true)
	mv.tooltip_text = "Move to the second monitor (Ctrl+Shift+→)"
	mv.custom_minimum_size = Vector2(30, 0)
	mv.add_theme_font_size_override("font_size", 13)
	mv.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 3, Color.TRANSPARENT, 0, 1))
	mv.add_theme_stylebox_override("hover", UI.box(Color("#c8cbd0"), 3, Color.TRANSPARENT, 0, 1))
	mv.add_theme_color_override("font_color", UI.TEXT)
	mv.add_theme_color_override("font_hover_color", UI.TEXT)
	mv.visible = false
	mv.pressed.connect(func(): move_to_other_screen(info["id"]))
	row.add_child(mv)
	_move_btns[info["id"]] = mv
	for spec in [["–", "Minimize (Esc)", func(): minimize_app(info["id"])], ["×", "Close", func(): close_app(info["id"])]]:
		var b := UI.button(spec[0], true)
		b.tooltip_text = spec[1]
		b.custom_minimum_size = Vector2(30, 0)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 3, Color.TRANSPARENT, 0, 1))
		b.add_theme_stylebox_override("hover", UI.box(Color("#ea4335") if spec[0] == "×" else Color("#c8cbd0"), 3, Color.TRANSPARENT, 0, 1))
		b.add_theme_color_override("font_color", UI.TEXT)
		b.add_theme_color_override("font_hover_color", UI.TEXT)
		b.pressed.connect(spec[2])
		row.add_child(b)
	win.add_child(bar)
	var holder := Control.new()
	holder.size_flags_vertical = SIZE_EXPAND_FILL
	holder.clip_contents = true
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(PRESET_FULL_RECT)
	holder.add_child(bg)
	app.set_anchors_preset(PRESET_FULL_RECT)
	holder.add_child(app)
	win.add_child(holder)
	return win


func _build_desktop(parent: Control) -> void:
	desktop = Control.new()
	desktop.set_anchors_preset(PRESET_FULL_RECT)
	parent.add_child(desktop)
	wallpaper = Wallpaper.new()
	wallpaper.set_anchors_preset(PRESET_FULL_RECT)
	desktop.add_child(wallpaper)
	var brand := UI.label("Nimbus Corp  ·  IT Support", 26, Color(1, 1, 1, 0.25))
	brand.position = Vector2(590, 14)
	desktop.add_child(brand)
	var hint := UI.label("Click an icon to open an app.   F1-F8: open apps   Ctrl+Tab: switch   Esc: desktop", 12, Color(1, 1, 1, 0.7))
	hint.position = Vector2(16, 450)
	desktop.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(16, 14)
	grid.add_theme_constant_override("v_separation", 6)
	desktop.add_child(grid)
	for i in APPS.size():
		var info: Dictionary = APPS[i]
		var icon := DesktopIcon.new()
		icon.setup(info["name"], info["color"], info["glyph"], "F%d" % (i + 1))
		var id: String = info["id"]
		icon.pressed.connect(func(): open_app(id))
		grid.add_child(icon)
		_icons[id] = icon


# ------------------------------------------------------------------ guided help

## Called by main.gd once the rules are closed: points at the Helpdesk icon the first time.
func start_desktop_help() -> void:
	if Game.seen_tutorials.has("desktop") or current_app == "helpdesk":
		return
	tutorial.start("desktop", [{
		"text": "Customer tickets arrive in the [b]Helpdesk[/b].\nClick its icon to open it (or press [b]F1[/b]).",
		"target": func(): return _icons["helpdesk"],
		"wait_app": "helpdesk",
	}])


func _on_ticket_opened(t) -> void:
	if Game.seen_tutorials.has(t.kind) or (tutorial.visible and tutorial.tutorial_id == t.kind):
		return
	tutorial.start(t.kind, help_steps(t.kind))


## The guided steps for each ticket type, shown the first time one is opened.
func help_steps(kind: String) -> Array:
	var hd = helpdesk
	var first: Array = [
		{"text": "New tickets get an orange [b]Auto-reply[/b] button here. Press it within [b]30 seconds[/b] of the ticket arriving, or you get only half the XP.",
			"target": func(): return hd._rows.get_parent().get_parent(), "app": "helpdesk"},
		{"text": "Read what the customer needs here.", "target": func(): return hd._conversation, "app": "helpdesk"},
	]
	var last: Array = [
		{"text": "Done? Come back and choose:\n[b]Ask Mid[/b]: safe, normal XP.\n[b]Reply to customer[/b]: 1.25x XP, but wrong = you lose XP.",
			"target": func(): return hd.reply_btn.get_parent(), "app": "helpdesk"},
	]
	var middle: Array = []
	if kind == "phish":
		return [
			{"text": "Careful: this message is [b]phishing[/b]. Look at the sender: it's not [b]nimbus-corp.com[/b], and it rushes you to click.",
				"target": func(): return hd._meta, "app": "helpdesk"},
			{"text": "Never press its button. Press [b]⚠ Report fake[/b] instead: you get XP and money for it.",
				"target": func(): return hd.report_btn, "app": "helpdesk"},
		]
	match kind:
		"account":
			middle = [
				{"text": "Account requests are solved in [b]Workspace Admin[/b] (F2).", "target": func(): return hd.open_tool_btn, "app": "helpdesk"},
				{"text": "Type the first and last name, username [b]firstname.lastname[/b] (small letters), pick the department, then press [b]Create account[/b].",
					"target": func(): return admin.first_edit.get_parent(), "app": "admin"},
				{"text": "Then press [b]Create account[/b].", "target": func(): return admin.create_btn, "app": "admin"},
			]
		"chart":
			middle = [
				{"text": "Chart requests are solved in [b]Charts[/b] (F3).", "target": func(): return hd.open_tool_btn, "app": "helpdesk"},
				{"text": "Type the tag as [b]source/TAG[/b], for example [b]petrolink/HBO14OIL_IMPORT[/b].", "target": func(): return charts.tag_edit, "app": "charts"},
				{"text": "Pick the chart type and the period the customer asked for. If they didn't say a period, pick [b]Default[/b].", "target": func(): return charts.period_option, "app": "charts"},
				{"text": "Press [b]Build chart[/b].", "target": func(): return charts.build_btn, "app": "charts"},
			]
		"flow":
			middle = [
				{"text": "Data flow requests are solved in [b]Flow Studio[/b] (F4).", "target": func(): return hd.open_tool_btn, "app": "helpdesk"},
				{"text": "Drag blocks from here onto the canvas, or just click them. If a block is selected, the next one is added after it and [b]connected automatically[/b].",
					"target": func(): return flows.palette, "app": "flows"},
				{"text": "To connect by hand, drag from a block's [b]right dot[/b] to the next block. Wrong wire? Click it, then its red [b]×[/b].",
					"target": func(): return flows.canvas, "app": "flows"},
				{"text": "Click a blue [b]Source[/b] or a green [b]Output[/b] block and pick the client or department from this list.",
					"target": func(): return flows.label_option, "app": "flows"},
				{"text": "The flow must be exactly what the customer asked. Then press [b]Deploy flow[/b].", "target": func(): return flows.deploy_btn, "app": "flows"},
			]
	return first + middle + last


func _build_switcher() -> void:
	_switcher = PanelContainer.new()
	_switcher.visible = false
	_switcher.mouse_filter = MOUSE_FILTER_IGNORE
	_switcher.add_theme_stylebox_override("panel", UI.box(Color(0.12, 0.13, 0.15, 0.92), 10, Color("#8ab4f8"), 2, 12))
	_switcher_label = RichTextLabel.new()
	_switcher_label.bbcode_enabled = true
	_switcher_label.fit_content = true
	_switcher_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_switcher_label.add_theme_font_size_override("normal_font_size", 15)
	_switcher_label.add_theme_font_size_override("bold_font_size", 15)
	_switcher_label.add_theme_color_override("default_color", Color("#e8eaed"))
	_switcher_label.mouse_filter = MOUSE_FILTER_IGNORE
	_switcher.add_child(_switcher_label)
	add_child(_switcher)


func _show_switcher(order: Array[String]) -> void:
	var parts: Array[String] = []
	for id in order:
		var name: String = "Desktop" if id == "" else _app_info(id)["name"]
		parts.append("[b][color=#fbbc04][ %s ][/color][/b]" % name if id == current_app else name)
	_switcher_label.text = "   ".join(parts)
	_switcher.reset_size()
	_switcher.position = (size - Vector2(0, TASKBAR_H) - _switcher.size) / 2
	_switcher.visible = true
	_switcher_time = 1.2


func _app_info(id: String) -> Dictionary:
	for info in APPS:
		if info["id"] == id:
			return info
	return {}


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

	var start := Button.new()
	start.text = "◆ Desktop"
	start.tooltip_text = "Show the desktop (Esc)"
	start.focus_mode = FOCUS_NONE
	start.add_theme_font_size_override("font_size", 13)
	start.add_theme_color_override("font_color", Color("#8ab4f8"))
	start.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 3))
	start.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	start.pressed.connect(show_desktop)
	row.add_child(start)
	var menu := Button.new()
	menu.text = "II Menu"
	menu.tooltip_text = "Pause menu (Esc on the desktop)"
	menu.focus_mode = FOCUS_NONE
	menu.add_theme_font_size_override("font_size", 13)
	menu.add_theme_color_override("font_color", Color("#e8eaed"))
	menu.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 3))
	menu.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	menu.pressed.connect(func(): menu_requested.emit())
	row.add_child(menu)
	# App buttons live in an area that takes whatever space is left, so the right side
	# (XP, money, shift, ^, clock) is never pushed off screen. Buttons shrink to fit.
	_task_area = Control.new()
	_task_area.size_flags_horizontal = SIZE_EXPAND_FILL
	_task_area.clip_contents = true
	_task_area.mouse_filter = MOUSE_FILTER_IGNORE
	_task_area.resized.connect(func(): _layout_tasks(false))
	row.add_child(_task_area)
	_task_row = Control.new()
	_task_row.mouse_filter = MOUSE_FILTER_IGNORE
	_task_row.set_anchors_preset(PRESET_FULL_RECT)
	_task_area.add_child(_task_row)

	xp_bar = XpBar.new()
	xp_bar.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(xp_bar)
	_money_label = UI.label("", 14, Color("#81c995"))
	row.add_child(_money_label)
	# Shift status: click it to go to the Helpdesk (where you start, pause and resume).
	shift_status_btn = Button.new()
	shift_status_btn.focus_mode = FOCUS_NONE
	shift_status_btn.tooltip_text = "Your work shift. Click to open the Helpdesk."
	shift_status_btn.add_theme_font_size_override("font_size", 12)
	shift_status_btn.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	shift_status_btn.add_theme_stylebox_override("pressed", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	shift_status_btn.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 3))
	shift_status_btn.pressed.connect(func(): open_app("helpdesk"))
	row.add_child(shift_status_btn)
	now_playing_btn = Button.new()
	now_playing_btn.text = "♪"
	now_playing_btn.tooltip_text = "Music is playing. Click to open the player."
	now_playing_btn.focus_mode = FOCUS_NONE
	now_playing_btn.visible = false
	now_playing_btn.add_theme_font_size_override("font_size", 15)
	now_playing_btn.add_theme_color_override("font_color", Color("#81c995"))
	now_playing_btn.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 3))
	now_playing_btn.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	now_playing_btn.pressed.connect(func(): toggle_tray(not tray.visible))
	row.add_child(now_playing_btn)
	# Windows-style tray: a small ^ button that opens quick settings (music player, fullscreen).
	tray_btn = Button.new()
	tray_btn.text = "^"
	tray_btn.tooltip_text = "Show hidden icons: music player and quick settings"
	tray_btn.focus_mode = FOCUS_NONE
	tray_btn.custom_minimum_size = Vector2(30, 0)
	tray_btn.add_theme_font_size_override("font_size", 15)
	tray_btn.add_theme_color_override("font_color", Color("#e8eaed"))
	tray_btn.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 3))
	tray_btn.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	tray_btn.add_theme_stylebox_override("pressed", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
	tray_btn.pressed.connect(func(): toggle_tray(not tray.visible))
	row.add_child(tray_btn)
	_clock_label = UI.label("", 13, Color("#e8eaed"))
	row.add_child(_clock_label)
	row.add_child(UI.label(" ", 13))


func _build_tray() -> void:
	# Click anywhere else to close the tray.
	_tray_catcher = Control.new()
	_tray_catcher.set_anchors_preset(PRESET_FULL_RECT)
	_tray_catcher.visible = false
	_tray_catcher.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			toggle_tray(false))
	add_child(_tray_catcher)

	tray = PanelContainer.new()
	tray.visible = false
	tray.add_theme_stylebox_override("panel", UI.box(Color("#2b2d31"), 8, Color("#5f6368"), 1, 12))
	tray.custom_minimum_size = Vector2(320, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	tray.add_child(v)
	tray_title = UI.label("Quick settings", 14, Color("#e8eaed"))
	v.add_child(tray_title)

	# Music player: appears here after you buy your first album in the Market.
	music_card = MusicCard.new()
	v.add_child(music_card)
	music_hint = UI.label("♪  Want music? Buy an album in the Market (F5)\n     and the player shows up here.", 12, Color("#9aa0a6"))
	v.add_child(music_hint)

	fullscreen_btn = _tray_toggle()
	fullscreen_btn.pressed.connect(func():
		Settings.set_fullscreen(not Settings.fullscreen)
		_refresh_tray())
	v.add_child(fullscreen_btn)

	var tips := UI.label("Tip: Ctrl+Tab switches apps, F1-F8 open them.", 11, Color("#9aa0a6"))
	v.add_child(tips)
	add_child(tray)


func _tray_toggle() -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color("#e8eaed"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", UI.box(Color("#3c4043"), 6, Color.TRANSPARENT, 0, 6))
	b.add_theme_stylebox_override("hover", UI.box(Color("#4a4e54"), 6, Color.TRANSPARENT, 0, 6))
	b.add_theme_stylebox_override("pressed", UI.box(Color("#4a4e54"), 6, Color.TRANSPARENT, 0, 6))
	return b


## Opens or closes the tray popup above the ^ button.
func toggle_tray(open: bool) -> void:
	tray.visible = open
	_tray_catcher.visible = open
	tray_btn.text = "v" if open else "^"
	if open:
		_refresh_tray()
		tray.reset_size()
		tray.position = Vector2(size.x - tray.size.x - 8, size.y - TASKBAR_H - tray.size.y - 6)
		move_child(_tray_catcher, -1)
		move_child(tray, -1)


func _refresh_tray() -> void:
	if fullscreen_btn != null:
		fullscreen_btn.text = "⛶  Fullscreen: " + ("On" if Settings.fullscreen else "Off")
	_refresh_music_ui()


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
	if _task_row == null:
		return
	var open := Game.open_ticket_count()
	_icons["helpdesk"].set_badge(open)
	_icons["email"].set_badge(Game.unread_email_count())
	_icons["arcade"].set_badge(0 if Game.game_invite.is_empty() else 1)
	_money_label.text = "  " + Game.format_money(Game.money_cents) + "  "
	if not _drag_id.is_empty():
		_taskbar_dirty = true  # Don't pull the button out from under the mouse.
		return
	for c in _task_row.get_children():
		_task_row.remove_child(c)
		c.queue_free()
	_task_buttons.clear()
	for id in open_apps:
		var info := _app_info(id)
		var b := TaskButton.new()
		b.app_id = id
		b.screen = self
		b.tooltip_text = info["name"] + "\nClick to show or hide. Drag left or right to move it."
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.text = info["name"]
		if id == "email" and Game.unread_email_count() > 0:
			b.text += " (%d)" % Game.unread_email_count()
		if id == "helpdesk" and open > 0:
			b.text += " (%d)" % open
		b.focus_mode = FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		var active := id == current_app
		if id == on_screen2:
			b.text = "[2] " + b.text
			b.tooltip_text = info["name"] + " is on the second monitor.\nClick to look at it."
		b.add_theme_stylebox_override("normal", UI.box(Color("#174ea6") if active else Color("#4a3a78") if id == on_screen2 else Color("#303134"), 4, info["color"], 0, 3))
		b.add_theme_stylebox_override("hover", UI.box(Color("#1a5bbf") if active else Color("#3c4043"), 4, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("pressed", UI.box(Color("#174ea6"), 4, Color.TRANSPARENT, 0, 3))
		b.pressed.connect(func():
			if b.dragged:
				return
			if current_app == id:
				minimize_app(id)
			else:
				open_app(id))
		_task_row.add_child(b)
		# Long names are shortened ("Workspace A…") so the taskbar never pushes the tray off screen.
		var w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16
		b.custom_minimum_size.x = minf(w, 112.0)
		b.set_meta("natural_w", b.custom_minimum_size.x)
		_task_buttons[id] = b
	_layout_tasks(false)


func _refresh_shift_status() -> void:
	match Game.shift:
		Game.Shift.ON:
			shift_status_btn.text = "● On shift"
			shift_status_btn.add_theme_color_override("font_color", Color("#81c995"))
		Game.Shift.BREAK:
			shift_status_btn.text = "☕ On break"
			shift_status_btn.add_theme_color_override("font_color", Color("#fdd663"))
		_:
			shift_status_btn.text = "○ Off shift"
			shift_status_btn.add_theme_color_override("font_color", Color("#9aa0a6"))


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
	notify_ticket(t)


# ------------------------------------------------------------------ new-ticket notification

## Windows-style notification at the bottom right with a short "ding". Click it to open the Helpdesk.
func notify_ticket(t) -> void:
	notify("helpdesk", "New ticket #%d" % t.id, "%s\n%s" % [t.requester(), t.subject()])


func _on_email_added(mail: Dictionary) -> void:
	_refresh_taskbar()
	notify("email", mail["subject"], "%s  <%s>" % [mail["from_name"], mail["from_addr"]])


## Shows the notification for an app (click opens that app).
func notify(app_id: String, title: String, body: String) -> void:
	if notif == null:
		_build_notification()
	var info := _app_info(app_id)
	_notif_app = app_id
	_notif_icon.add_theme_stylebox_override("panel", UI.box(info["color"], 8, Color.TRANSPARENT, 0, 0))
	_notif_glyph.text = info["glyph"]
	_notif_head.text = "%s  ·  now" % info["name"]
	notif_title.text = title
	notif_body.text = body
	notif.reset_size()
	var shown := Vector2(size.x - notif.size.x - 10, size.y - TASKBAR_H - notif.size.y - 10)
	move_child(notif, -1)
	notif.visible = true
	notif.modulate.a = 1.0
	if _notif_tween != null and _notif_tween.is_valid():
		_notif_tween.kill()
	notif.position = shown + Vector2(notif.size.x + 20, 0)
	_notif_tween = create_tween()
	_notif_tween.tween_property(notif, "position", shown, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_notif_tween.tween_interval(NOTIF_TIME)
	_notif_tween.tween_property(notif, "modulate:a", 0.0, 0.4)
	_notif_tween.tween_callback(func(): notif.visible = false)
	if _ding != null and is_inside_tree():
		_ding.play()


func _build_notification() -> void:
	notif = PanelContainer.new()
	notif.visible = false
	notif.custom_minimum_size = Vector2(300, 0)
	notif.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	notif.tooltip_text = "Click to open"
	notif.add_theme_stylebox_override("panel", UI.box(Color("#2b2d31"), 8, Color("#5f6368"), 1, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	notif.add_child(row)
	var icon := PanelContainer.new()
	_notif_icon = icon
	icon.custom_minimum_size = Vector2(36, 36)
	icon.size_flags_vertical = SIZE_SHRINK_BEGIN
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.add_theme_stylebox_override("panel", UI.box(UI.BLUE, 8, Color.TRANSPARENT, 0, 0))
	var glyph := UI.label("?", 18, Color.WHITE)
	_notif_glyph = glyph
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(glyph)
	row.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(v)
	_notif_head = UI.label("Helpdesk  ·  now", 11, Color("#9aa0a6"))
	v.add_child(_notif_head)
	notif_title = UI.label("", 14, Color.WHITE)
	v.add_child(notif_title)
	notif_body = UI.label("", 12, Color("#c4c7c5"))
	notif_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notif_body.custom_minimum_size = Vector2(230, 0)
	v.add_child(notif_body)
	for c in [glyph, notif_title, notif_body]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
	notif.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			notif.visible = false
			open_app(_notif_app))
	add_child(notif)

	_ding = AudioStreamPlayer.new()
	_ding.stream = _make_ding()
	_ding.volume_db = -12.0
	add_child(_ding)


## A soft two-note chime, made in code (no sound file needed).
static func _make_ding() -> AudioStreamWAV:
	var rate := 22050
	var notes := [[880.0, 0.0], [1318.5, 0.11]]
	var length := int(rate * 0.55)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		var t := float(i) / rate
		var v := 0.0
		for n in notes:
			var dt: float = t - n[1]
			if dt >= 0.0:
				v += sin(TAU * n[0] * dt) * exp(-dt * 7.0) * minf(1.0, dt * 400.0)
		data.encode_s16(i * 2, int(clampf(v * 0.4, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func set_music(music: Node) -> void:
	music.settings_changed.connect(_refresh_music_ui)
	music.track_changed.connect(_refresh_music_ui)
	Game.items_changed.connect(_refresh_music_ui)
	_refresh_music_ui()


func _refresh_music_ui() -> void:
	var has: bool = Music.has_music()
	music_card.visible = has
	music_hint.visible = not has
	now_playing_btn.visible = Music.is_playing()
	if tray.visible:
		tray.reset_size()
		tray.position = Vector2(size.x - tray.size.x - 8, size.y - TASKBAR_H - tray.size.y - 6)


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


func _on_ticket_changed(t) -> void:
	_refresh_taskbar()
	match t.status_text():
		"Solved":
			if t.stars > 0:
				toast("Ticket #%d solved  %s  %+d XP  +%s" % [t.id, Ticket.stars_text(t.stars), t.xp_result, Game.format_money(t.cents_result)], UI.GREEN)
		"Failed":
			toast("Ticket #%d failed.  %d XP" % [t.id, t.xp_result], UI.RED)
