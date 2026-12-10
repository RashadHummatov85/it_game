## Draws a chart from data made by Company.chart_data(). Pure shapes, no images.
extends Control

const COLORS := [Color("#4285f4"), Color("#ea4335"), Color("#fbbc04"), Color("#34a853"), Color("#a142f4"), Color("#24c1e0"), Color("#ff6d01"), Color("#f06292"), Color("#8d6e63"), Color("#009688"), Color("#9e9d24"), Color("#5c6bc0")]
const TEXT := Color("#3c4043")
const GRID := Color("#e8eaed")

var data := {}
var type := "Bar"
var caption := ""


func show_chart(new_data: Dictionary, new_type: String, new_caption: String) -> void:
	data = new_data
	type = new_type
	caption = new_caption
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var font := get_theme_default_font()
	if data.is_empty():
		draw_string(font, Vector2(16, size.y / 2), "Type source/TAG, pick a chart type and period, then press Build chart.", HORIZONTAL_ALIGNMENT_CENTER, size.x - 32, 14, Color("#9aa0a6"))
		return
	draw_string(font, Vector2(12, 22), "%s (%s), last %s  ·  %s" % [data["title"], data["unit"], data["period"], caption], HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 14, TEXT)
	var area := Rect2(48, 40, size.x - 70, size.y - 72)
	match type:
		"Pie":
			_draw_pie(area, font, 0.0)
		"Donut":
			_draw_pie(area, font, 0.55)
		"Radar":
			_draw_radar(area, font)
		"Horizontal bar":
			_draw_hbars(area, font)
		_:
			_draw_axes(area, font)
			match type:
				"Line":
					_draw_line_series(area, font, false, false)
				"Area":
					_draw_line_series(area, font, true, false)
				"Step line":
					_draw_line_series(area, font, false, true)
				"Scatter":
					_draw_points(area, font, false)
				"Lollipop":
					_draw_points(area, font, true)
				_:
					_draw_bars(area, font)


func _values() -> Array:
	return data["values"]


func _labels() -> Array:
	return data["labels"]


func _top() -> float:
	var m := 0.0001
	for v in _values():
		m = maxf(m, v)
	return m * 1.15


func _fmt(v) -> String:
	return str(v)


func _x_center(area: Rect2, i: int) -> float:
	var slot := area.size.x / _values().size()
	return area.position.x + (i + 0.5) * slot


func _y_for(area: Rect2, v: float) -> float:
	return area.end.y - area.size.y * v / _top()


func _draw_axes(area: Rect2, font: Font) -> void:
	for k in 5:
		var y := area.end.y - area.size.y * k / 4.0
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), GRID, 1)
		draw_string(font, Vector2(2, y + 4), str(roundi(_top() * k / 4.0)), HORIZONTAL_ALIGNMENT_RIGHT, area.position.x - 6, 10, Color("#80868b"))
	draw_line(Vector2(area.position.x, area.end.y), area.end, Color("#bdc1c6"), 1)
	var slot := area.size.x / _values().size()
	for i in _labels().size():
		draw_string(font, Vector2(area.position.x + i * slot, area.end.y + 15), _labels()[i], HORIZONTAL_ALIGNMENT_CENTER, slot, 11, TEXT)


func _draw_bars(area: Rect2, font: Font) -> void:
	var slot := area.size.x / _values().size()
	for i in _values().size():
		var v: float = _values()[i]
		var y := _y_for(area, v)
		var r := Rect2(area.position.x + i * slot + slot * 0.18, y, slot * 0.64, area.end.y - y)
		draw_rect(r, COLORS[0])
		draw_string(font, Vector2(r.position.x - 10, y - 4), _fmt(v), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 20, 10, TEXT)


func _draw_hbars(area: Rect2, font: Font) -> void:
	var n := _values().size()
	var slot := area.size.y / n
	var left := area.position.x + 30
	var width := area.size.x - 70
	for i in n:
		var v: float = _values()[i]
		var y := area.position.y + i * slot
		draw_string(font, Vector2(0, y + slot * 0.5 + 4), _labels()[i], HORIZONTAL_ALIGNMENT_RIGHT, left - 6, 11, TEXT)
		var w := width * v / _top()
		draw_rect(Rect2(left, y + slot * 0.15, w, slot * 0.7), COLORS[3])
		draw_string(font, Vector2(left + w + 4, y + slot * 0.5 + 4), _fmt(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TEXT)


func _series_points(area: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in _values().size():
		pts.append(Vector2(_x_center(area, i), _y_for(area, _values()[i])))
	return pts


func _draw_line_series(area: Rect2, font: Font, filled: bool, steps: bool) -> void:
	var pts := _series_points(area)
	if steps:
		var st := PackedVector2Array()
		for i in pts.size():
			if i > 0:
				st.append(Vector2(pts[i].x, pts[i - 1].y))
			st.append(pts[i])
		draw_polyline(st, COLORS[4], 3)
	else:
		if filled:
			var poly := pts.duplicate()
			poly.append(Vector2(pts[-1].x, area.end.y))
			poly.append(Vector2(pts[0].x, area.end.y))
			draw_colored_polygon(poly, Color(COLORS[0], 0.3))
		draw_polyline(pts, COLORS[0], 3, true)
	for i in pts.size():
		draw_circle(pts[i], 4, COLORS[4] if steps else COLORS[1])
		draw_string(font, pts[i] + Vector2(-30, -9), _fmt(_values()[i]), HORIZONTAL_ALIGNMENT_CENTER, 60, 10, TEXT)


func _draw_points(area: Rect2, font: Font, stems: bool) -> void:
	var pts := _series_points(area)
	for i in pts.size():
		if stems:
			draw_line(Vector2(pts[i].x, area.end.y), pts[i], Color("#9aa0a6"), 2)
			draw_circle(pts[i], 7, COLORS[6])
		else:
			draw_circle(pts[i], 6, COLORS[i % COLORS.size()])
		draw_string(font, pts[i] + Vector2(-30, -11), _fmt(_values()[i]), HORIZONTAL_ALIGNMENT_CENTER, 60, 10, TEXT)


func _draw_pie(area: Rect2, font: Font, hole: float) -> void:
	var total := 0.0
	for v in _values():
		total += v
	var radius := minf(area.size.y, area.size.x * 0.5) * 0.5
	var center := Vector2(area.position.x + radius + 10, area.get_center().y + 6)
	var angle := -PI / 2
	for i in _values().size():
		var sweep: float = TAU * _values()[i] / total
		var pts := PackedVector2Array([center])
		var steps := maxi(3, int(sweep * 20))
		for k in steps + 1:
			var a := angle + sweep * k / steps
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		draw_colored_polygon(pts, COLORS[i % COLORS.size()])
		angle += sweep
		var cols := 1 if _values().size() <= 8 else 2
		var row := i % ceili(_values().size() / float(cols))
		var col := i / ceili(_values().size() / float(cols))
		var lx: float = center.x + radius + 30 + col * 150
		var ly: float = area.position.y + 12 + row * 20
		draw_rect(Rect2(lx, ly - 11, 12, 12), COLORS[i % COLORS.size()])
		var pct: float = 100.0 * _values()[i] / total
		draw_string(font, Vector2(lx + 18, ly), "%s  %d%%" % [_labels()[i], roundi(pct)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
	if hole > 0.0:
		draw_circle(center, radius * hole, Color.WHITE)
		draw_string(font, center + Vector2(-50, 5), _fmt(roundi(total)), HORIZONTAL_ALIGNMENT_CENTER, 100, 14, TEXT)


func _draw_radar(area: Rect2, font: Font) -> void:
	var n := _values().size()
	var radius := minf(area.size.x, area.size.y) * 0.45
	var center := area.get_center() + Vector2(0, 6)
	for ring in range(1, 5):
		var rp := PackedVector2Array()
		for i in n + 1:
			var a := -PI / 2 + TAU * (i % n) / n
			rp.append(center + Vector2(cos(a), sin(a)) * radius * ring / 4.0)
		draw_polyline(rp, GRID, 1)
	var pts := PackedVector2Array()
	for i in n:
		var a := -PI / 2 + TAU * i / n
		var dir := Vector2(cos(a), sin(a))
		draw_line(center, center + dir * radius, GRID, 1)
		pts.append(center + dir * radius * _values()[i] / _top())
		draw_string(font, center + dir * (radius + 14) + Vector2(-30, 4), _labels()[i], HORIZONTAL_ALIGNMENT_CENTER, 60, 11, TEXT)
	if n >= 3:
		draw_colored_polygon(pts, Color(COLORS[4], 0.3))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, COLORS[4], 2, true)
