## Entry point: puts the desk art on screen and the "computer" inside the monitor.
extends Control

const DeskArt = preload("res://scripts/desk_art.gd")
const ScreenOS = preload("res://scripts/screen_os.gd")
const DeskItems = preload("res://scripts/desk_items.gd")
const PauseMenu = preload("res://scripts/ui/pause_menu.gd")
const SecondDesk = preload("res://scripts/second_desk.gd")

const PAN_TIME := 0.35
const EDGE_W := 22.0  # Mouse in this strip at the side of the window = look at the other monitor.
const EDGE_DELAY := 0.25

var screen: Control
var desk_items: Control
var pause_menu: Control
## Everything on the desk lives in "world". With a second monitor the desk is wider, and the
## view slides left/right between the monitors, like turning your head.
var world: Control
var second_desk: Control = null
var looking_at := 1  # Which monitor the view is on.
var edge_left: Button
var edge_right: Button
var _edge_time := 0.0
var _pan_tween: Tween


func _ready() -> void:
	world = Control.new()
	world.size = Vector2(1280, 720)
	world.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(world)

	var art := DeskArt.new()
	art.set_anchors_preset(PRESET_FULL_RECT)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	world.add_child(art)

	screen = ScreenOS.new()
	screen.position = DeskArt.SCREEN_RECT.position
	screen.size = DeskArt.SCREEN_RECT.size
	world.add_child(screen)

	desk_items = DeskItems.new()
	desk_items.set_anchors_preset(PRESET_FULL_RECT)
	world.add_child(desk_items)

	edge_right = _edge_button("▶", "Look at the second monitor")
	edge_right.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	edge_right.offset_left = -EDGE_W
	edge_right.pressed.connect(func(): look_at_monitor(2))
	edge_left = _edge_button("◀", "Look at the main monitor")
	edge_left.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	edge_left.offset_right = EDGE_W
	edge_left.pressed.connect(func(): look_at_monitor(1))
	screen.look_requested.connect(look_at_monitor)
	Game.items_changed.connect(_update_second_monitor)
	_update_second_monitor()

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


func _edge_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = FOCUS_NONE
	b.visible = false
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.18)
	b.add_theme_stylebox_override("normal", sb)
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(1, 1, 1, 0.15)
	b.add_theme_stylebox_override("hover", hb)
	b.add_theme_stylebox_override("pressed", hb)
	add_child(b)
	return b


## Adds or removes the second monitor when you buy it, place it or put it away in the Market.
func _update_second_monitor() -> void:
	var want := Game.placed_items.has("monitor2")
	if want and second_desk == null:
		second_desk = SecondDesk.new()
		second_desk.position = Vector2(1280, 0)
		world.add_child(second_desk)
		world.size.x = 1280 + SecondDesk.WIDTH
		second_desk.back_requested.connect(func(): look_at_monitor(1))
		screen.set_second_screen(second_desk)
	elif not want and second_desk != null:
		look_at_monitor(1)
		screen.set_second_screen(null)
		second_desk.queue_free()
		second_desk = null
		world.size.x = 1280
	_update_edges()


func look_at_monitor(display: int) -> void:
	if display == 2 and second_desk == null:
		return
	looking_at = display
	var target := 0.0 if display == 1 else -SecondDesk.WIDTH
	if _pan_tween != null and _pan_tween.is_valid():
		_pan_tween.kill()
	if is_inside_tree():
		_pan_tween = create_tween()
		_pan_tween.tween_property(world, "position:x", target, PAN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	else:
		world.position.x = target
	_update_edges()


func _update_edges() -> void:
	edge_right.visible = second_desk != null and looking_at == 1
	edge_left.visible = second_desk != null and looking_at == 2
	move_child(edge_right, -1)
	move_child(edge_left, -1)


func _process(delta: float) -> void:
	# Like moving the mouse across to the other monitor: rest it at the edge and the view follows.
	var hovered: Button = null
	for b in [edge_left, edge_right]:
		if b.visible and b.get_global_rect().has_point(get_global_mouse_position()):
			hovered = b
	if hovered == null:
		_edge_time = 0.0
		return
	_edge_time += delta
	if _edge_time >= EDGE_DELAY:
		_edge_time = -999.0  # Once per visit to the edge.
		look_at_monitor(2 if hovered == edge_right else 1)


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
