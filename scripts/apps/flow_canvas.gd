## Canvas of the Flow Studio app. Blocks are dropped here, moved, connected and named.
##   - Drag a block from the palette onto the canvas to add it.
##   - Drag a block's body to move it. Click it to select it (then name it below the canvas).
##   - Drag from the round dot on a block's right side to another block to connect them.
##   - Click a connection (wire) to select it, then click its red × (or press Delete) to remove it.
##   - Right-click a block or a wire to delete it right away.
extends Control

const Company = preload("res://scripts/company.gd")

signal selection_changed(node)  # Dictionary or null
signal changed

const NODE_SIZE := Vector2(140, 46)
const PORT_R := 7.0

var nodes: Array = []  # {"id", "type", "label", "pos"}
var edges: Array = []  # [from_id, to_id]
var selected = null
var selected_edge = null  # [from_id, to_id] or null
var _next_id := 1
var _drag_node = null
var _drag_offset := Vector2.ZERO
var _link_from = null
var _mouse := Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	focus_mode = FOCUS_CLICK


# ------------------------------------------------------------------ editing API

## Adds a block. If a block was selected, the new one is connected after it automatically.
func add_block(type: String, pos: Vector2) -> Dictionary:
	var prev = selected
	var n := {"id": _next_id, "type": type, "label": "", "pos": _clamp_pos(pos)}
	_next_id += 1
	nodes.append(n)
	if prev != null:
		connect_blocks(prev, n)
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


func remove_edge(e: Array) -> void:
	edges.erase(e)
	if selected_edge == e:
		selected_edge = null
	changed.emit()
	queue_redraw()


func select_edge(e) -> void:
	selected_edge = e
	if e != null:
		select(null)
		selected_edge = e
	queue_redraw()


## Deletes whatever is selected (a block or a wire).
func delete_selected() -> void:
	if selected_edge != null:
		remove_edge(selected_edge)
	elif selected != null:
		remove_block(selected)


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
	selected_edge = null
	select(null)
	changed.emit()
	queue_redraw()


func set_label(n: Dictionary, text: String) -> void:
	n["label"] = text
	changed.emit()
	queue_redraw()


func select(n) -> void:
	selected = n
	if n != null:
		selected_edge = null
	selection_changed.emit(n)
	queue_redraw()


## "Start" blocks (Timer) only start flows. "Get data from" blocks can be started by a Timer.
func has_input(n: Dictionary) -> bool:
	return Company.FLOW_BLOCKS[n["type"]]["group"] != "Start"


func has_output(n: Dictionary) -> bool:
	return Company.FLOW_BLOCKS[n["type"]]["group"] != "Send to"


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
			# The red × on a selected wire deletes it.
			if selected_edge != null and _edge_mid(selected_edge).distance_to(event.position) <= 11:
				remove_edge(selected_edge)
				return
			var out_node = _out_port_at(event.position)
			if out_node != null:
				_link_from = out_node
				return
			var n = _node_at(event.position)
			if n == null:
				var e = _edge_at(event.position)
				if e != null:
					select_edge(e)
					return
			select(n)
			selected_edge = null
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
			var e = _edge_at(event.position)
			if e != null:
				remove_edge(e)


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.pressed and not event.echo and (event.keycode == KEY_DELETE or event.keycode == KEY_BACKSPACE):
		if selected_edge != null or selected != null:
			delete_selected()
			get_viewport().set_input_as_handled()


func _wire_points(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dx := maxf(40.0, absf(b.x - a.x) * 0.5)
	# Long wires on the same row bend downwards so they don't hide behind blocks in between.
	var bend := Vector2(0, 90) if absf(b.y - a.y) < 30 and absf(b.x - a.x) > 120 else Vector2.ZERO
	for i in 25:
		pts.append(a.bezier_interpolate(a + Vector2(dx, 0) + bend, b - Vector2(dx, 0) + bend, b, i / 24.0))
	return pts


## The wire under the mouse (within a few pixels of the curve), or null.
func _edge_at(p: Vector2):
	for e in edges:
		var a = _find(e[0])
		var b = _find(e[1])
		if a == null or b == null:
			continue
		var pts := _wire_points(_out_port(a), _in_port(b))
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) <= 7.0:
				return e
	return null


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
	if size.x < NODE_SIZE.x * 2 or size.y < NODE_SIZE.y * 2:
		return p  # Not laid out yet.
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
	return _wire_points(_out_port(a), _in_port(b))[12]


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#fafbfc"))
	for x in range(0, int(size.x), 20):
		for y in range(0, int(size.y), 20):
			draw_rect(Rect2(x, y, 1.5, 1.5), Color("#d5d9de"))
	var font := get_theme_default_font()
	if nodes.is_empty():
		draw_string(font, Vector2(0, size.y / 2 - 10), "Drag blocks from the left and drop them here.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color("#9aa0a6"))
		draw_string(font, Vector2(0, size.y / 2 + 14), "Tip: select a block first, and the next block you add connects to it.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("#9aa0a6"))

	for e in edges:
		var a = _find(e[0])
		var b = _find(e[1])
		if a != null and b != null:
			var sel: bool = e == selected_edge
			_draw_wire(_out_port(a), _in_port(b), Color("#d93025") if sel else Color("#5f6368"), 4.0 if sel else 2.5)
	if _link_from != null:
		_draw_wire(_out_port(_link_from), _mouse, Color("#1a73e8"))

	for n in nodes:
		_draw_node(n, font)
	if selected_edge != null:
		# Red × button on the selected wire.
		var m := _edge_mid(selected_edge)
		draw_circle(m, 11, Color("#d93025"))
		draw_line(m + Vector2(-4, -4), m + Vector2(4, 4), Color.WHITE, 2.5)
		draw_line(m + Vector2(-4, 4), m + Vector2(4, -4), Color.WHITE, 2.5)


func _draw_wire(a: Vector2, b: Vector2, color: Color, width := 2.5) -> void:
	var pts := _wire_points(a, b)
	draw_polyline(pts, color, width, true)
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
			draw_string(font, r.position + Vector2(14, 37), "click: pick %s" % need, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18, 11, Color("#d93025"))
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
