## Canvas of the Flow Studio app. Blocks are dropped here, moved, connected and named.
##   - Drag a block from the palette onto the canvas to add it.
##   - Drag a block's body to move it. Click it to select it (then name it below the canvas).
##   - Drag from the round dot on a block's right side to another block to connect them.
##   - Right-click a block to delete it. Right-click a connection's middle dot to delete it.
extends Control

const Company = preload("res://scripts/company.gd")

signal selection_changed(node)  # Dictionary or null
signal changed

const NODE_SIZE := Vector2(128, 46)
const PORT_R := 7.0

var nodes: Array = []  # {"id", "type", "label", "pos"}
var edges: Array = []  # [from_id, to_id]
var selected = null
var _next_id := 1
var _drag_node = null
var _drag_offset := Vector2.ZERO
var _link_from = null
var _mouse := Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	focus_mode = FOCUS_CLICK


# ------------------------------------------------------------------ editing API

func add_block(type: String, pos: Vector2) -> Dictionary:
	var n := {"id": _next_id, "type": type, "label": "", "pos": _clamp_pos(pos)}
	_next_id += 1
	nodes.append(n)
	select(n)
	changed.emit()
	return n


func connect_blocks(a: Dictionary, b: Dictionary) -> bool:
	if a == b or not has_output(a) or not has_input(b):
		return false
	for e in edges:
		if e[0] == a["id"] and e[1] == b["id"]:
			return false
	edges.append([a["id"], b["id"]])
	changed.emit()
	queue_redraw()
	return true


func remove_block(n: Dictionary) -> void:
	nodes.erase(n)
	edges = edges.filter(func(e): return e[0] != n["id"] and e[1] != n["id"])
	if selected == n:
		select(null)
	changed.emit()
	queue_redraw()


func clear_all() -> void:
	nodes.clear()
	edges.clear()
	select(null)
	changed.emit()
	queue_redraw()


func set_label(n: Dictionary, text: String) -> void:
	n["label"] = text
	changed.emit()
	queue_redraw()


func select(n) -> void:
	selected = n
	selection_changed.emit(n)
	queue_redraw()


## Triggers only start flows. Sources can take an input from a trigger (e.g. Schedule).
func has_input(n: Dictionary) -> bool:
	return Company.FLOW_BLOCKS[n["type"]]["group"] != "Triggers"


func has_output(n: Dictionary) -> bool:
	return Company.FLOW_BLOCKS[n["type"]]["group"] != "Destinations"


# ------------------------------------------------------------------ drag & drop from the palette

func _can_drop_data(_at: Vector2, data) -> bool:
	return data is Dictionary and data.has("flow_block")


func _drop_data(at: Vector2, data) -> void:
	add_block(data["flow_block"], at - NODE_SIZE / 2)


# ------------------------------------------------------------------ mouse

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position
		if _drag_node != null:
			_drag_node["pos"] = _clamp_pos(event.position - _drag_offset)
			queue_redraw()
		elif _link_from != null:
			queue_redraw()
	elif event is InputEventMouseButton:
		_mouse = event.position
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var out_node = _out_port_at(event.position)
			if out_node != null:
				_link_from = out_node
				return
			var n = _node_at(event.position)
			select(n)
			if n != null:
				_drag_node = n
				_drag_offset = event.position - n["pos"]
				nodes.erase(n)
				nodes.append(n)  # Bring to front.
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if _link_from != null:
				var target = _node_at(event.position)
				if target != null:
					connect_blocks(_link_from, target)
				_link_from = null
				queue_redraw()
			_drag_node = null
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			var n = _node_at(event.position)
			if n != null:
				remove_block(n)
				return
			for e in edges:
				if _edge_mid(e).distance_to(event.position) < 10:
					edges.erase(e)
					changed.emit()
					queue_redraw()
					return


func _node_at(p: Vector2):
	for i in range(nodes.size() - 1, -1, -1):
		if Rect2(nodes[i]["pos"], NODE_SIZE).grow(4).has_point(p):
			return nodes[i]
	return null


func _out_port_at(p: Vector2):
	for i in range(nodes.size() - 1, -1, -1):
		var n = nodes[i]
		if has_output(n) and _out_port(n).distance_to(p) <= PORT_R + 5:
			return n
	return null


func _clamp_pos(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 4, maxf(4, size.x - NODE_SIZE.x - 12)), clampf(p.y, 4, maxf(4, size.y - NODE_SIZE.y - 4)))


func _find(id: int):
	for n in nodes:
		if n["id"] == id:
			return n
	return null


func _out_port(n: Dictionary) -> Vector2:
	return n["pos"] + Vector2(NODE_SIZE.x, NODE_SIZE.y / 2)


func _in_port(n: Dictionary) -> Vector2:
	return n["pos"] + Vector2(0, NODE_SIZE.y / 2)


func _edge_mid(e: Array) -> Vector2:
	var a = _find(e[0])
	var b = _find(e[1])
	if a == null or b == null:
		return Vector2(-999, -999)
	return (_out_port(a) + _in_port(b)) / 2


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#fafbfc"))
	for x in range(0, int(size.x), 20):
		for y in range(0, int(size.y), 20):
			draw_rect(Rect2(x, y, 1.5, 1.5), Color("#d5d9de"))
	var font := get_theme_default_font()
	if nodes.is_empty():
		draw_string(font, Vector2(0, size.y / 2 - 10), "Drag blocks from the left and drop them here.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color("#9aa0a6"))
		draw_string(font, Vector2(0, size.y / 2 + 14), "Connect them by dragging from a block's right dot to the next block.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("#9aa0a6"))

	for e in edges:
		var a = _find(e[0])
		var b = _find(e[1])
		if a != null and b != null:
			_draw_wire(_out_port(a), _in_port(b), Color("#5f6368"))
			draw_circle(_edge_mid(e), 4, Color("#9aa0a6"))
	if _link_from != null:
		_draw_wire(_out_port(_link_from), _mouse, Color("#1a73e8"))

	for n in nodes:
		_draw_node(n, font)


func _draw_wire(a: Vector2, b: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	var dx := maxf(40.0, absf(b.x - a.x) * 0.5)
	for i in 25:
		var t := i / 24.0
		var p := a.bezier_interpolate(a + Vector2(dx, 0), b - Vector2(dx, 0), b, t)
		pts.append(p)
	draw_polyline(pts, color, 2.5, true)
	# Arrow head at the end.
	var dir := (pts[24] - pts[22]).normalized()
	draw_colored_polygon(PackedVector2Array([b, b - dir * 9 + dir.orthogonal() * 5, b - dir * 9 - dir.orthogonal() * 5]), color)


func _draw_node(n: Dictionary, font: Font) -> void:
	var info: Dictionary = Company.FLOW_BLOCKS[n["type"]]
	var color: Color = Company.FLOW_GROUP_COLORS[info["group"]]
	var r := Rect2(n["pos"], NODE_SIZE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(8)
	sb.border_color = Color("#1a73e8") if n == selected else Color("#c4c7c5")
	sb.set_border_width_all(3 if n == selected else 1)
	sb.shadow_color = Color(0, 0, 0, 0.12)
	sb.shadow_size = 3
	draw_style_box(sb, r)
	var strip := StyleBoxFlat.new()
	strip.bg_color = color
	strip.corner_radius_top_left = 8
	strip.corner_radius_bottom_left = 8
	draw_style_box(strip, Rect2(r.position, Vector2(8, r.size.y)))
	draw_string(font, r.position + Vector2(14, 19), info["name"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18, 13, Color("#202124"))
	var need: String = info["label"]
	if need != "":
		var label: String = n["label"]
		if label.is_empty():
			draw_string(font, r.position + Vector2(14, 37), "click: add %s" % need, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18, 11, Color("#d93025"))
		else:
			draw_string(font, r.position + Vector2(14, 37), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18, 12, color)
	else:
		draw_string(font, r.position + Vector2(14, 37), info["group"].to_lower(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18, 11, Color("#9aa0a6"))
	if has_input(n):
		draw_circle(_in_port(n), PORT_R - 1, Color.WHITE)
		draw_arc(_in_port(n), PORT_R - 1, 0, TAU, 16, Color("#5f6368"), 2)
	if has_output(n):
		draw_circle(_out_port(n), PORT_R, color)
		draw_arc(_out_port(n), PORT_R, 0, TAU, 16, Color.WHITE, 2)
