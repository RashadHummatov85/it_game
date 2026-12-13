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


## Keyboard corners in slight perspective (the back edge is narrower than the front).
const KB_BACK_L := Vector2(446, 634)
const KB_BACK_R := Vector2(834, 634)
const KB_FRONT_L := Vector2(420, 708)
const KB_FRONT_R := Vector2(860, 708)
## Key rows: widths in "key units", 15 units per row. "" = normal key, "a" = accent key.
const KB_ROWS := [
	[[1, "a"], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [2, ""]],
	[[1.5, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1.5, ""]],
	[[1.75, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [2.25, "a"]],
	[[2.25, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [1, ""], [2.75, ""]],
	[[1.25, ""], [1.25, ""], [1.25, ""], [6.25, ""], [1.25, ""], [1.25, ""], [1.25, ""], [1.25, ""]],
]


## Maps (u, v) in 0..1 across the keyboard top to a point on screen.
func _kb_point(u: float, v: float) -> Vector2:
	var back := KB_BACK_L.lerp(KB_BACK_R, u)
	var front := KB_FRONT_L.lerp(KB_FRONT_R, u)
	return back.lerp(front, v)


func _kb_quad(u0: float, v0: float, u1: float, v1: float) -> PackedVector2Array:
	return PackedVector2Array([_kb_point(u0, v0), _kb_point(u1, v0), _kb_point(u1, v1), _kb_point(u0, v1)])


func _draw_keyboard_and_mouse() -> void:
	# Soft shadow, then the case with a front lip.
	_draw_ellipse(Vector2(640, 712), Vector2(232, 9), Color(0, 0, 0, 0.25))
	draw_colored_polygon(PackedVector2Array([KB_BACK_L + Vector2(-6, -4), KB_BACK_R + Vector2(6, -4),
		KB_FRONT_R + Vector2(8, 8), KB_FRONT_L + Vector2(-8, 8)]), Color("#16181b"))
	draw_colored_polygon(PackedVector2Array([KB_BACK_L + Vector2(-3, -2), KB_BACK_R + Vector2(3, -2),
		KB_FRONT_R + Vector2(4, 2), KB_FRONT_L + Vector2(-4, 2)]), Color("#25282c"))
	# Keys.
	var margin_u := 0.025
	var rows := KB_ROWS.size()
	for r in rows:
		var v0 := 0.06 + r * (0.88 / rows)
		var v1 := v0 + 0.88 / rows - 0.035
		var u := margin_u
		for key in KB_ROWS[r]:
			var w: float = key[0] / 15.0 * (1.0 - margin_u * 2)
			var accent: bool = key[1] == "a"
			var side := Color("#1f2226")
			var top := Color("#3a3e45") if not accent else Color("#2f5fb3")
			draw_colored_polygon(_kb_quad(u + 0.003, v0, u + w - 0.003, v1), side)
			draw_colored_polygon(_kb_quad(u + 0.007, v0 + 0.01, u + w - 0.007, v1 - 0.07), top)
			# Little shine on the top edge of each cap.
			draw_line(_kb_point(u + 0.009, v0 + 0.02), _kb_point(u + w - 0.009, v0 + 0.02), Color(1, 1, 1, 0.08), 1)
			u += w
	# Status LEDs in the corner.
	for i in 3:
		draw_circle(_kb_point(0.93 + i * 0.018, 0.025), 1.4, Color("#34a853") if i == 0 else Color("#3c4043"))

	# Mouse pad.
	var pad := PackedVector2Array([Vector2(884, 630), Vector2(978, 630), Vector2(990, 712), Vector2(874, 712)])
	draw_colored_polygon(pad, Color("#1e2a3a"))
	draw_polyline(PackedVector2Array([pad[0], pad[1], pad[2], pad[3], pad[0]]), Color("#2f3f55"), 2)
	# Cable going back behind the monitor.
	var cable := PackedVector2Array()
	for i in 16:
		var k := i / 15.0
		cable.append(Vector2(930 + sin(k * PI) * 18 - k * 60, 644 - k * 46))
	draw_polyline(cable, Color("#16181b"), 3)
	# Mouse body with a shadow, two buttons, scroll wheel and a shine.
	var m := Vector2(930, 674)
	_draw_ellipse(m + Vector2(3, 5), Vector2(20, 27), Color(0, 0, 0, 0.3))
	_draw_ellipse(m, Vector2(20, 28), Color("#16181b"))
	_draw_ellipse(m + Vector2(0, -1), Vector2(18, 26), Color("#2b2e33"))
	_draw_ellipse(m + Vector2(0, 8), Vector2(16, 17), Color("#24272b"))
	draw_line(m + Vector2(0, -26), m + Vector2(0, -6), Color("#16181b"), 2)
	draw_line(m + Vector2(-16, -6), m + Vector2(16, -6), Color(0, 0, 0, 0.35), 1.5)
	_draw_rounded_rect(Rect2(m + Vector2(-2.5, -20), Vector2(5, 10)), 2, Color("#5f6368"))
	draw_line(m + Vector2(-2, -17), m + Vector2(2, -17), Color("#9aa0a6"), 1)
	_draw_ellipse(m + Vector2(-8, -14), Vector2(4, 8), Color(1, 1, 1, 0.08))
	draw_circle(m + Vector2(0, 16), 1.5, Color("#1a73e8"))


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
