## Draws the room, desk, monitor frame, keyboard, mug and the little cactus.
## Everything is simple shapes drawn in code, so there are no image files yet.
extends Control

## Where the monitor's screen is, in 1280x720 game coordinates.
const SCREEN_RECT := Rect2(180, 28, 920, 520)
const BEZEL := 14.0
const DESK_TOP := 596.0

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()  # Only for the mug steam animation.


func _draw() -> void:
	_draw_room()
	_draw_desk()
	_draw_monitor()
	_draw_keyboard_and_mouse()
	_draw_mug(Vector2(92, 640))
	_draw_cactus(Vector2(1185, 676))
	if Game.owned_items.has("cat"):
		_draw_sleeping_cat(Vector2(1055, 672))


func _draw_room() -> void:
	# Wall with a soft vertical gradient.
	var top := Color("#2d3a4b")
	var bottom := Color("#3d4f63")
	var steps := 24
	for i in steps:
		var y0 := DESK_TOP * i / steps
		var y1 := DESK_TOP * (i + 1) / steps
		draw_rect(Rect2(0, y0, size.x, y1 - y0 + 1), top.lerp(bottom, float(i) / steps))
	# A sticky-note board on the wall behind the monitor's left side.
	draw_rect(Rect2(40, 90, 110, 150), Color("#8a6a45"))
	draw_rect(Rect2(46, 96, 98, 138), Color("#c9a77a"))
	var notes := [Color("#fff475"), Color("#ccff90"), Color("#a7ffeb"), Color("#fbbc04")]
	for i in 4:
		var p := Vector2(54 + (i % 2) * 46, 104 + (i / 2) * 64)
		draw_rect(Rect2(p, Vector2(38, 38)), notes[i])
		draw_line(p + Vector2(6, 12), p + Vector2(30, 12), Color(0, 0, 0, 0.35), 2)
		draw_line(p + Vector2(6, 22), p + Vector2(24, 22), Color(0, 0, 0, 0.35), 2)


func _draw_desk() -> void:
	draw_rect(Rect2(0, DESK_TOP, size.x, size.y - DESK_TOP), Color("#7a5230"))
	draw_rect(Rect2(0, DESK_TOP, size.x, 6), Color("#946740"))
	# Wood grain lines.
	for i in 6:
		var y := DESK_TOP + 22 + i * 19
		draw_line(Vector2(0, y), Vector2(size.x, y + 4), Color(0, 0, 0, 0.08), 2)


func _draw_monitor() -> void:
	var outer := SCREEN_RECT.grow(BEZEL)
	# Stand.
	var cx := SCREEN_RECT.get_center().x
	draw_rect(Rect2(cx - 34, outer.end.y - 4, 68, DESK_TOP - outer.end.y + 18), Color("#2a2d31"))
	_draw_ellipse(Vector2(cx, DESK_TOP + 20), Vector2(130, 16), Color("#202326"))
	_draw_ellipse(Vector2(cx, DESK_TOP + 17), Vector2(124, 12), Color("#2f3338"))
	# Bezel.
	_draw_rounded_rect(outer, 10, Color("#1b1d20"))
	draw_rect(SCREEN_RECT.grow(1), Color("#000000"))
	# Small power LED.
	draw_circle(Vector2(outer.end.x - 22, outer.end.y - 7), 2.5, Color("#34a853"))


func _draw_keyboard_and_mouse() -> void:
	var kb := Rect2(420, 640, 440, 62)
	_draw_rounded_rect(kb.grow(3), 8, Color("#1c1e21"))
	_draw_rounded_rect(kb, 6, Color("#2b2e33"))
	var cols := 14
	var key_w := (kb.size.x - 16) / cols
	for row in 3:
		for col in cols:
			var r := Rect2(kb.position.x + 8 + col * key_w, kb.position.y + 7 + row * 17, key_w - 4, 13)
			draw_rect(r, Color("#3c4047"))
	# Mouse.
	_draw_ellipse(Vector2(925, 668), Vector2(20, 28), Color("#1c1e21"))
	_draw_ellipse(Vector2(925, 666), Vector2(17, 25), Color("#2b2e33"))
	draw_line(Vector2(925, 642), Vector2(925, 660), Color("#1c1e21"), 2)


func _draw_mug(base: Vector2) -> void:
	var body := Rect2(base.x - 30, base.y - 56, 60, 62)
	# Handle.
	draw_arc(Vector2(body.end.x + 2, body.position.y + 28), 15, -PI / 2, PI / 2, 16, Color("#d93025"), 7)
	_draw_rounded_rect(body, 6, Color("#ea4335"))
	draw_rect(Rect2(body.position.x, body.position.y, body.size.x, 8), Color("#c5221f"))
	# Animated steam.
	for i in 3:
		var x := body.position.x + 14 + i * 16
		var pts := PackedVector2Array()
		for k in 10:
			var y := body.position.y - 6 - k * 5
			pts.append(Vector2(x + sin(_t * 2.0 + k * 0.6 + i) * 4, y))
		draw_polyline(pts, Color(1, 1, 1, 0.25), 2)


func _draw_cactus(base: Vector2) -> void:
	var green := Color("#3f9b4f")
	var dark := Color("#2e7a3c")
	# Body and arms (rounded capsules).
	_draw_capsule(Vector2(base.x - 15, base.y - 120), Vector2(30, 92), green)
	_draw_capsule(Vector2(base.x - 40, base.y - 98), Vector2(18, 44), green)
	draw_rect(Rect2(base.x - 34, base.y - 66, 24, 14), green)
	_draw_capsule(Vector2(base.x + 20, base.y - 112), Vector2(18, 50), green)
	draw_rect(Rect2(base.x + 8, base.y - 74, 22, 14), green)
	# Ribs and spines.
	draw_line(Vector2(base.x, base.y - 112), Vector2(base.x, base.y - 34), dark, 2)
	for i in 7:
		var y := base.y - 108 + i * 11
		draw_line(Vector2(base.x - 15, y), Vector2(base.x - 20, y - 3), Color("#f1f3c8"), 1)
		draw_line(Vector2(base.x + 15, y + 5), Vector2(base.x + 20, y + 2), Color("#f1f3c8"), 1)
	# Tiny pink flower on top.
	for a in 5:
		var ang := a * TAU / 5
		draw_circle(Vector2(base.x, base.y - 122) + Vector2(cos(ang), sin(ang)) * 5, 4, Color("#ff7eb6"))
	draw_circle(Vector2(base.x, base.y - 122), 3, Color("#fbbc04"))
	# Pot (terracotta trapezoid with a rim).
	var pot := PackedVector2Array([
		Vector2(base.x - 34, base.y - 36), Vector2(base.x + 34, base.y - 36),
		Vector2(base.x + 26, base.y + 14), Vector2(base.x - 26, base.y + 14),
	])
	draw_colored_polygon(pot, Color("#c8693a"))
	draw_rect(Rect2(base.x - 38, base.y - 44, 76, 14), Color("#d97c4a"))
	draw_rect(Rect2(base.x - 30, base.y - 32, 60, 4), Color(0, 0, 0, 0.12))


func _draw_sleeping_cat(c: Vector2) -> void:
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


# ------------------------------------------------------------------ helpers

func _draw_rounded_rect(r: Rect2, radius: float, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, r)


func _draw_capsule(pos: Vector2, sz: Vector2, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(sz.x / 2))
	draw_style_box(sb, Rect2(pos, sz))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := i * TAU / 32
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)
