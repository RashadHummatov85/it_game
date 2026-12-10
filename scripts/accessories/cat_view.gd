## A sleeping cat drawn with shapes. Used on the desk and as the picture in the Market.
extends Control

## Where the cat's body centre sits inside this control (unscaled).
const CENTER := Vector2(70, 64)
const BASE_SIZE := Vector2(130, 100)

var art_scale := 1.0
var _t := 0.0


func _ready() -> void:
	custom_minimum_size = BASE_SIZE * art_scale


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var offset := (size - BASE_SIZE * art_scale) / 2.0
	draw_set_transform(offset, 0.0, Vector2(art_scale, art_scale))
	_draw_cat(CENTER)


func _draw_cat(c: Vector2) -> void:
	var fur := Color("#e89a4f")
	var dark := Color("#c06f2c")
	var breathe := sin(_t * 1.6) * 1.5
	# Shadow and curled body.
	_draw_ellipse(c + Vector2(0, 22), Vector2(52, 8), Color(0, 0, 0, 0.18))
	_draw_ellipse(c, Vector2(46, 24 + breathe), fur)
	# Stripes.
	for i in 3:
		var x := c.x + 2 + i * 12
		draw_arc(Vector2(x, c.y + 4), 16, -PI * 0.85, -PI * 0.55, 8, dark, 3)
	# Tail wrapped around the front.
	draw_arc(c + Vector2(4, -6), 30, PI * 0.12, PI * 0.72, 20, dark, 9)
	draw_arc(c + Vector2(4, -6), 30, PI * 0.12, PI * 0.72, 20, fur, 6)
	# Head resting on the left.
	var h := c + Vector2(-38, 4)
	draw_colored_polygon(PackedVector2Array([h + Vector2(-16, -8), h + Vector2(-12, -26), h + Vector2(-2, -14)]), fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(16, -8), h + Vector2(12, -26), h + Vector2(2, -14)]), fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(-12, -11), h + Vector2(-11, -21), h + Vector2(-5, -14)]), Color("#f4b6c2"))
	draw_colored_polygon(PackedVector2Array([h + Vector2(12, -11), h + Vector2(11, -21), h + Vector2(5, -14)]), Color("#f4b6c2"))
	draw_circle(h, 18, fur)
	# Closed eyes, nose, whiskers.
	draw_arc(h + Vector2(-7, -1), 4, 0.2, PI - 0.2, 8, Color("#3c2a1e"), 2)
	draw_arc(h + Vector2(7, -1), 4, 0.2, PI - 0.2, 8, Color("#3c2a1e"), 2)
	draw_circle(h + Vector2(0, 6), 2.2, Color("#d9748a"))
	for side in [-1, 1]:
		draw_line(h + Vector2(side * 6, 8), h + Vector2(side * 22, 6), Color(1, 1, 1, 0.7), 1)
		draw_line(h + Vector2(side * 6, 10), h + Vector2(side * 22, 12), Color(1, 1, 1, 0.7), 1)
	# Floating "z z Z".
	var font := get_theme_default_font()
	for i in 3:
		var phase := fmod(_t * 0.5 + i / 3.0, 1.0)
		var pos := h + Vector2(14 + phase * 26, -24 - phase * 36)
		draw_string(font, pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + int(phase * 10), Color(1, 1, 1, 1.0 - phase))



func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := i * TAU / 32
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)
