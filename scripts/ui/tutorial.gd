## Guided help inside the monitor: a note box with an arrow pointing at the part of the
## screen to use, step by step. Shown once at the start (find Helpdesk) and the first time
## each ticket type is opened. The player can still click everything while it's shown.
extends Control

const UI = preload("res://scripts/ui_kit.gd")

signal finished(tutorial_id: String)

var screen: Control  # The ScreenOS that owns this overlay.
var tutorial_id := ""
var steps: Array = []  # {"text", "target": Callable -> Control, "app": String, "wait_app": String}
var index := 0
var _note: PanelContainer
var _text: RichTextLabel
var _next_btn: Button
var _skip_btn: Button
var _counter: Label
var _t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	_note = PanelContainer.new()
	_note.add_theme_stylebox_override("panel", UI.box(Color("#fff8e1"), 10, Color("#fbbc04"), 3, 12))
	_note.custom_minimum_size = Vector2(330, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_note.add_child(v)
	_counter = UI.label("", 12, UI.ORANGE)
	v.add_child(_counter)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.custom_minimum_size = Vector2(306, 0)
	_text.add_theme_font_size_override("normal_font_size", 15)
	_text.add_theme_font_size_override("bold_font_size", 15)
	v.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	_skip_btn = UI.button("Skip help", true)
	_skip_btn.pressed.connect(finish)
	row.add_child(_skip_btn)
	_next_btn = UI.button("Next")
	_next_btn.pressed.connect(next_step)
	row.add_child(_next_btn)
	v.add_child(row)
	add_child(_note)


func start(id: String, new_steps: Array) -> void:
	tutorial_id = id
	steps = new_steps
	index = -1
	visible = true
	next_step()


func next_step() -> void:
	index += 1
	if index >= steps.size():
		finish()
		return
	var step: Dictionary = steps[index]
	if step.get("app", "") != "":
		screen.open_app(step["app"])
	_text.text = step["text"]
	_counter.text = "HELP  %d / %d" % [index + 1, steps.size()]
	var waiting: bool = step.get("wait_app", "") != ""
	_next_btn.visible = not waiting
	_next_btn.text = "Got it!" if index == steps.size() - 1 else "Next"
	_note.reset_size()


func finish() -> void:
	visible = false
	steps = []
	finished.emit(tutorial_id)


func _process(delta: float) -> void:
	if not visible or index < 0 or index >= steps.size():
		return
	_t += delta
	var step: Dictionary = steps[index]
	if step.get("wait_app", "") != "" and screen.current_app == step["wait_app"]:
		next_step()
		return
	_place_note()
	queue_redraw()


func _target_rect() -> Rect2:
	var step: Dictionary = steps[index]
	var target: Control = step["target"].call()
	if target == null or not target.is_visible_in_tree():
		return Rect2()
	var r := target.get_global_rect()
	r.position -= get_global_rect().position
	return r.intersection(Rect2(Vector2.ZERO, size)) if r.intersects(Rect2(Vector2.ZERO, size)) else Rect2()


func _place_note() -> void:
	var r := _target_rect()
	var ns := _note.size
	var pos: Vector2
	if r.size == Vector2.ZERO:
		pos = (size - ns) / 2
	elif r.end.x + 60 + ns.x < size.x:
		pos = Vector2(r.end.x + 60, r.get_center().y - ns.y / 2)  # Right of the target.
	elif r.position.x - 60 - ns.x > 0:
		pos = Vector2(r.position.x - 60 - ns.x, r.get_center().y - ns.y / 2)  # Left of it.
	elif r.position.y - 50 - ns.y > 0:
		pos = Vector2(r.get_center().x - ns.x / 2, r.position.y - 50 - ns.y)  # Above.
	else:
		pos = Vector2(r.get_center().x - ns.x / 2, r.end.y + 50)  # Below.
	pos.x = clampf(pos.x, 6, size.x - ns.x - 6)
	pos.y = clampf(pos.y, 6, size.y - ns.y - 6)
	_note.position = pos


func _draw() -> void:
	if index < 0 or index >= steps.size():
		return
	var r := _target_rect()
	if r.size == Vector2.ZERO:
		return
	var pulse := 0.5 + 0.5 * sin(_t * 6.0)
	var hl := StyleBoxFlat.new()
	hl.bg_color = Color(1, 0.85, 0.2, 0.12)
	hl.border_color = Color("#fbbc04").lerp(Color.WHITE, pulse * 0.4)
	hl.set_border_width_all(3)
	hl.set_corner_radius_all(8)
	draw_style_box(hl, r.grow(4 + pulse * 2))
	# Arrow from the note to the target.
	var note_r := Rect2(_note.position, _note.size)
	var from := note_r.get_center()
	var to := r.get_center()
	from = _edge_point(note_r, to)
	to = _edge_point(r.grow(8), from)
	var dir := (to - from).normalized()
	if dir == Vector2.ZERO:
		return
	var col := Color("#fbbc04")
	draw_line(from, to - dir * 8, Color(0, 0, 0, 0.35), 7)
	draw_line(from, to - dir * 8, col, 4)
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([to, to - dir * 18 + side * 10, to - dir * 18 - side * 10]), col)


## Point on the rectangle's border in the direction of `toward`.
func _edge_point(r: Rect2, toward: Vector2) -> Vector2:
	var c := r.get_center()
	var d := toward - c
	if d == Vector2.ZERO:
		return c
	var sx := (r.size.x / 2) / absf(d.x) if d.x != 0 else INF
	var sy := (r.size.y / 2) / absf(d.y) if d.y != 0 else INF
	return c + d * minf(sx, sy)
