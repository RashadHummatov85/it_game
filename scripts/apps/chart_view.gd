## Draws a bar, line or pie chart from a data tag. Pure shapes, no images.
extends Control

const Company = preload("res://scripts/company.gd")

const COLORS := [Color("#4285f4"), Color("#ea4335"), Color("#fbbc04"), Color("#34a853"), Color("#a142f4"), Color("#24c1e0"), Color("#ff6d01")]
const TEXT := Color("#3c4043")

var tag := ""
var type := "Bar"


func show_chart(new_tag: String, new_type: String) -> void:
	tag = new_tag
	type = new_type
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	var font := get_theme_default_font()
	if not Company.DATA_TAGS.has(tag):
		draw_string(font, Vector2(16, size.y / 2), "Enter a data tag and press Build chart.", HORIZONTAL_ALIGNMENT_CENTER, size.x - 32, 14, Color("#9aa0a6"))
		return
	var data: Dictionary = Company.DATA_TAGS[tag]
	draw_string(font, Vector2(12, 22), "%s  ·  %s" % [data["title"], tag], HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 14, TEXT)
	var area := Rect2(40, 38, size.x - 60, size.y - 70)
	match type:
		"Pie":
			_draw_pie(data, area, font)
		"Line":
			_draw_axes(area)
			_draw_line_chart(data, area, font)
		_:
			_draw_axes(area)
			_draw_bars(data, area, font)


func _draw_axes(area: Rect2) -> void:
	draw_line(area.position + Vector2(0, area.size.y), area.end, Color("#bdc1c6"), 1)
	draw_line(area.position, area.position + Vector2(0, area.size.y), Color("#bdc1c6"), 1)


func _max_value(data: Dictionary) -> float:
	var m := 1.0
	for v in data["values"]:
		m = maxf(m, v)
	return m * 1.1


func _draw_bars(data: Dictionary, area: Rect2, font: Font) -> void:
	var n: int = data["values"].size()
	var slot := area.size.x / n
	var top := _max_value(data)
	for i in n:
		var v: float = data["values"][i]
		var h := area.size.y * v / top
		var r := Rect2(area.position.x + i * slot + slot * 0.18, area.end.y - h, slot * 0.64, h)
		draw_rect(r, COLORS[0])
		draw_string(font, Vector2(r.position.x - 10, r.position.y - 4), str(v), HORIZONTAL_ALIGNMENT_CENTER, r.size.x + 20, 12, TEXT)
		draw_string(font, Vector2(area.position.x + i * slot, area.end.y + 16), data["labels"][i], HORIZONTAL_ALIGNMENT_CENTER, slot, 12, TEXT)


func _draw_line_chart(data: Dictionary, area: Rect2, font: Font) -> void:
	var n: int = data["values"].size()
	var slot := area.size.x / n
	var top := _max_value(data)
	var pts := PackedVector2Array()
	for i in n:
		var v: float = data["values"][i]
		pts.append(Vector2(area.position.x + (i + 0.5) * slot, area.end.y - area.size.y * v / top))
	draw_polyline(pts, COLORS[0], 3, true)
	for i in n:
		draw_circle(pts[i], 5, COLORS[1])
		draw_string(font, pts[i] + Vector2(-30, -10), str(data["values"][i]), HORIZONTAL_ALIGNMENT_CENTER, 60, 12, TEXT)
		draw_string(font, Vector2(area.position.x + i * slot, area.end.y + 16), data["labels"][i], HORIZONTAL_ALIGNMENT_CENTER, slot, 12, TEXT)


func _draw_pie(data: Dictionary, area: Rect2, font: Font) -> void:
	var total := 0.0
	for v in data["values"]:
		total += v
	var radius := minf(area.size.y, area.size.x * 0.5) * 0.5
	var center := Vector2(area.position.x + radius + 10, area.get_center().y + 6)
	var angle := -PI / 2
	for i in data["values"].size():
		var sweep: float = TAU * data["values"][i] / total
		var pts := PackedVector2Array([center])
		var steps := maxi(3, int(sweep * 20))
		for k in steps + 1:
			var a := angle + sweep * k / steps
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		draw_colored_polygon(pts, COLORS[i % COLORS.size()])
		angle += sweep
		# Legend.
		var ly: float = area.position.y + 10 + i * 22
		var lx: float = center.x + radius + 30
		draw_rect(Rect2(lx, ly - 11, 14, 14), COLORS[i % COLORS.size()])
		var pct: float = 100.0 * data["values"][i] / total
		draw_string(font, Vector2(lx + 20, ly), "%s  %d%%" % [data["labels"][i], roundi(pct)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT)
