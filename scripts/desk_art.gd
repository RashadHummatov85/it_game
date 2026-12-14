## Draws the room (with an office window), desk, monitor frame, keyboard, mouse and the little cactus.
## Everything is simple shapes drawn in code, so there are no image files yet.
extends Control

const AccessoryView = preload("res://scripts/accessories/accessory_view.gd")

## Where the monitor's screen is, in 1280x720 game coordinates.
const SCREEN_RECT := Rect2(180, 28, 920, 520)
const BEZEL := 14.0
const DESK_TOP := 596.0

var _t := 0.0
## Market previews (gear_preview.gd) force a keyboard / mouse look instead of the desk's.
var use_force := false
var force_kb := ""
var force_mouse := ""


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()  # Only for the mug steam animation.


func _draw() -> void:
	_draw_room()
	_draw_desk()
	_draw_monitor()
	_draw_keyboard_and_mouse()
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
	_draw_office_window(Rect2(24, 56, 138, 196))


## Sky colours through the day: [hour, top colour, bottom colour].
const SKY := [
	[0.0, Color("#070d1f"), Color("#16234a")],
	[5.0, Color("#0d1533"), Color("#2b2a5c")],
	[6.5, Color("#5a4b8c"), Color("#f4a261")],
	[8.0, Color("#5aa9e6"), Color("#bfe3ff")],
	[16.5, Color("#4f9fe0"), Color("#cde8ff")],
	[19.0, Color("#6b3f7a"), Color("#f08a5d")],
	[21.0, Color("#0d1533"), Color("#2b2a5c")],
	[24.0, Color("#070d1f"), Color("#16234a")],
]


## The office window: the sky follows your computer's clock (day, sunset, night with city lights).
func _draw_office_window(r: Rect2) -> void:
	var now := Time.get_time_dict_from_system()
	var h: float = now["hour"] + now["minute"] / 60.0
	var top: Color = SKY[0][1]
	var bottom: Color = SKY[0][2]
	for i in SKY.size() - 1:
		if h >= SKY[i][0] and h < SKY[i + 1][0]:
			var f: float = (h - SKY[i][0]) / (SKY[i + 1][0] - SKY[i][0])
			top = SKY[i][1].lerp(SKY[i + 1][1], f)
			bottom = SKY[i][2].lerp(SKY[i + 1][2], f)
	var glass := r.grow(-8)
	draw_polygon(PackedVector2Array([glass.position, Vector2(glass.end.x, glass.position.y), glass.end, Vector2(glass.position.x, glass.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	var night := h < 6.0 or h >= 20.0
	if night:
		for i in 14:  # Stars
			var p := glass.position + Vector2(fmod(i * 37.3, glass.size.x), fmod(i * 23.7, glass.size.y * 0.55))
			draw_circle(p, 0.9 + 0.6 * absf(sin(_t * 1.5 + i)), Color(1, 1, 1, 0.8))
		draw_circle(glass.position + Vector2(glass.size.x * 0.72, 30), 11, Color("#f5f3ce"))
		draw_circle(glass.position + Vector2(glass.size.x * 0.72 + 5, 27), 9, top)
	elif h >= 7.0 and h < 18.0:
		var sun_x: float = lerpf(glass.position.x + 10, glass.end.x - 10, (h - 7.0) / 11.0)
		draw_circle(Vector2(sun_x, glass.position.y + 30), 13, Color("#ffe07a"))
		for c in 2:  # Drifting clouds
			var cx: float = glass.position.x + fmod(_t * (6.0 + c * 3.0) + c * 70.0, glass.size.x + 60.0) - 30.0
			var cy: float = glass.position.y + 55 + c * 28
			for k in 3:
				draw_circle(Vector2(cx + k * 11, cy - (4 if k == 1 else 0)), 9, Color(1, 1, 1, 0.85))
	else:
		draw_circle(Vector2(glass.position.x + glass.size.x * 0.3, glass.end.y - 52), 15, Color("#ffb36b"))
	# City skyline, with lit windows in the evening and at night.
	var widths := [22, 16, 28, 18, 24, 20]
	var heights := [60, 88, 46, 72, 104, 56]
	var x := glass.position.x
	var city := Color("#1a2238") if night else Color("#3c4a66")
	for i in widths.size():
		var bh: float = heights[i]
		var br := Rect2(x, glass.end.y - bh, widths[i], bh)
		if br.end.x > glass.end.x:
			br.size.x = glass.end.x - br.position.x
		draw_rect(br, city)
		if night or h >= 18.0:
			for wy in range(int(br.position.y) + 6, int(br.end.y) - 4, 9):
				for wx in range(int(br.position.x) + 4, int(br.end.x) - 3, 7):
					if (wx * 7 + wy * 13 + i) % 5 < 2:
						draw_rect(Rect2(wx, wy, 3, 4), Color("#ffd98a"))
		x += widths[i] + 2
	# Frame, cross bars and sill.
	var frame := Color("#e6e1d6")
	draw_rect(r, frame, false, 8.0)
	draw_line(Vector2(r.get_center().x, glass.position.y), Vector2(r.get_center().x, glass.end.y), frame, 5.0)
	draw_line(Vector2(glass.position.x, r.get_center().y - 10), Vector2(glass.end.x, r.get_center().y - 10), frame, 5.0)
	draw_rect(Rect2(r.position.x - 8, r.end.y - 2, r.size.x + 16, 10), Color("#d4cec0"))
	draw_rect(Rect2(r.position.x - 8, r.end.y + 8, r.size.x + 16, 3), Color(0, 0, 0, 0.2))


var force_desk := ""


func _draw_desk() -> void:
	var style: String = force_desk if use_force else Game.placed_in_group("desk")
	var w := 1280.0 if use_force else size.x
	var h := 720.0 - DESK_TOP if use_force else size.y - DESK_TOP
	var top := Rect2(0, DESK_TOP, w, h)
	match style:
		"desk_white":
			draw_rect(top, Color("#eceef1"))
			draw_rect(Rect2(0, DESK_TOP, w, 5), Color("#aab0b8"))
			draw_rect(Rect2(0, DESK_TOP + 5, w, 2), Color("#ffffff"))
			for i in 3:  # Soft light reflections.
				draw_line(Vector2(200 + i * 380, DESK_TOP + 20), Vector2(150 + i * 380, DESK_TOP + h), Color(1, 1, 1, 0.5), 18)
		"desk_walnut":
			draw_rect(top, Color("#4a2c1a"))
			draw_rect(Rect2(0, DESK_TOP, w, 6), Color("#6b4029"))
			for i in 9:
				var y := DESK_TOP + 14 + i * 13
				var pts := PackedVector2Array()
				for k in 33:
					pts.append(Vector2(k * w / 32.0, y + sin(k * 0.7 + i * 1.3) * 3.0))
				draw_polyline(pts, Color(0, 0, 0, 0.18), 2)
			_draw_ellipse(Vector2(340, DESK_TOP + 70), Vector2(26, 9), Color(0, 0, 0, 0.12))
		"desk_bamboo":
			draw_rect(top, Color("#d8b97c"))
			var strip := 0.0
			var i := 0
			while strip < w:
				var sw := 34.0 + (i * 13) % 14
				draw_rect(Rect2(strip, DESK_TOP, sw, h), Color("#d2b070") if i % 2 == 0 else Color("#ddc086"))
				draw_line(Vector2(strip, DESK_TOP), Vector2(strip, DESK_TOP + h), Color(0, 0, 0, 0.1), 1)
				for k in 3:  # Bamboo knots.
					var ky := DESK_TOP + 20 + fmod(i * 37.0 + k * 41.0, h - 20)
					draw_line(Vector2(strip + 2, ky), Vector2(strip + sw - 2, ky), Color(0.45, 0.3, 0.1, 0.25), 2)
				strip += sw
				i += 1
			draw_rect(Rect2(0, DESK_TOP, w, 5), Color("#b8955a"))
		"desk_glass":
			draw_rect(top, Color(0.16, 0.2, 0.26))
			draw_rect(Rect2(0, DESK_TOP, w, 3), Color("#4fc3f7"))
			draw_rect(Rect2(0, DESK_TOP + 3, w, 6), Color(0.3, 0.75, 1.0, 0.25))
			for i in 4:
				draw_line(Vector2(120 + i * 320, DESK_TOP + 10), Vector2(60 + i * 320, DESK_TOP + h), Color(1, 1, 1, 0.07), 26)
		"desk_gaming":
			draw_rect(top, Color("#141518"))
			for x in range(0, int(w), 8):  # Carbon weave.
				for y in range(int(DESK_TOP) + 10, int(DESK_TOP + h), 8):
					if (x / 8 + y / 8) % 2 == 0:
						draw_rect(Rect2(x, y, 8, 8), Color("#1b1c20"))
			for x in range(0, int(w), 10):
				draw_rect(Rect2(x, DESK_TOP, 10, 4), AccessoryView.rgb_at(x / w, _t))
			draw_rect(Rect2(0, DESK_TOP + 4, w, 4), Color(1, 1, 1, 0.04))
		"desk_marble":
			draw_rect(top, Color("#f1efeb"))
			for i in 7:
				var pts := PackedVector2Array()
				var x0 := fmod(i * 233.0, w)
				for k in 12:
					pts.append(Vector2(x0 + k * 22 + sin(k * 1.7 + i) * 14, DESK_TOP + k * (h / 11.0)))
				draw_polyline(pts, Color(0.55, 0.55, 0.58, 0.35), 1.5)
			draw_rect(Rect2(0, DESK_TOP, w, 5), Color("#d6d2ca"))
		_:  # The standard wooden desk.
			draw_rect(top, Color("#7a5230"))
			draw_rect(Rect2(0, DESK_TOP, w, 6), Color("#946740"))
			for i in 6:
				var y := DESK_TOP + 22 + i * 19
				draw_line(Vector2(0, y), Vector2(w, y + 4), Color(0, 0, 0, 0.08), 2)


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


## Keyboard looks from the Market. "" is the standard dark keyboard.
const KB_STYLES := {
	"": {"case": "#16181b", "case2": "#25282c", "side": "#1f2226", "top": "#3a3e45", "accent": "#2f5fb3", "segs": [[0.0, 1.0]]},
	"rgb_keyboard": {"case": "#0d0e10", "case2": "#151619", "side": "", "top": "", "accent": "", "segs": [[0.0, 1.0]]},
	"kb_retro": {"case": "#a8977a", "case2": "#d9cdb4", "side": "#8c7b60", "top": "#f3ecda", "accent": "#c8553d", "segs": [[0.0, 1.0]], "round": true},
	"kb_compact": {"case": "#d7d9de", "case2": "#f4f4f6", "side": "#c9ccd3", "top": "", "accent": "#f28ab2", "segs": [[0.14, 0.86]]},
	"kb_split": {"case": "#2b2d31", "case2": "#3a3d42", "side": "#26282c", "top": "#55595f", "accent": "#20c4b0", "segs": [[0.0, 0.46], [0.54, 1.0]], "rests": true},
}
const PASTELS := ["#a8e6cf", "#d5c6f7", "#ffd3b6", "#ffaaa5", "#bfe3ff", "#fff1a8"]


## Maps a key position (0..1 across the normal keyboard) onto this style's case piece(s).
func _kb_map(u: float, segs: Array) -> Vector2:  # x = mapped u, y = segment index
	if segs.size() == 1:
		return Vector2(segs[0][0] + u * (segs[0][1] - segs[0][0]), 0)
	var i := 0 if u < 0.5 else 1
	var lu := u * 2.0 if i == 0 else (u - 0.5) * 2.0
	return Vector2(segs[i][0] + lu * (segs[i][1] - segs[i][0]), i)


func _draw_keyboard_and_mouse() -> void:
	var kb_id: String = force_kb if use_force else Game.placed_in_group("keyboard")
	var st: Dictionary = KB_STYLES.get(kb_id, KB_STYLES[""])
	var segs: Array = st["segs"]
	var rgb_kb := kb_id == "rgb_keyboard"
	# Soft shadow, then the case piece(s).
	_draw_ellipse(Vector2(640, 712), Vector2(232, 9), Color(0, 0, 0, 0.25))
	if rgb_kb:  # Glow on the desk under the keyboard.
		for i in 3:
			_draw_ellipse(Vector2(640, 708), Vector2(250 - i * 12, 14 - i * 3), AccessoryView.rgb_at(i * 0.1, _t) * Color(1, 1, 1, 0.12))
	for seg in segs:
		draw_colored_polygon(_kb_quad(seg[0] - 0.018, -0.07, seg[1] + 0.018, 1.1), Color(st["case"]))
		draw_colored_polygon(_kb_quad(seg[0] - 0.01, -0.035, seg[1] + 0.01, 1.04), Color(st["case2"]))
		if st.get("rests", false):  # Wooden palm rest in front of each half.
			var a := _kb_point(seg[0] + 0.03, 1.12)
			var b := _kb_point(seg[1] - 0.03, 1.12)
			draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(6, 9), a + Vector2(-6, 9)]), Color("#b07a45"))
	# Keys.
	var rows := KB_ROWS.size()
	for r in rows:
		var v0 := 0.06 + r * (0.88 / rows)
		var v1 := v0 + 0.88 / rows - 0.035
		var u := 0.025
		var k := 0
		for key in KB_ROWS[r]:
			var w: float = key[0] / 15.0 * 0.95
			var accent: bool = key[1] == "a"
			var top: Color
			if rgb_kb:
				top = AccessoryView.rgb_at(u * 0.8 + r * 0.04, _t)
			elif kb_id == "kb_compact":
				top = Color(st["accent"]) if accent else Color(PASTELS[(r + k / 4) % PASTELS.size()])
			else:
				top = Color(st["accent"]) if accent else Color(st["top"])
			var side := top.darkened(0.6) if rgb_kb else (top.darkened(0.25) if kb_id == "kb_compact" else Color(st["side"]))
			# A key that crosses the gap of a split keyboard is drawn in two parts (split space bar).
			var parts := [[u, u + w]]
			if segs.size() == 2 and u < 0.5 and u + w > 0.5:
				parts = [[u, 0.4999], [0.5001, u + w]]
			for part in parts:
				var a0 := _kb_map(part[0], segs).x
				var a1 := _kb_map(part[1], segs).x
				if st.get("round", false):
					var c := _kb_point((a0 + a1) / 2.0, (v0 + v1) / 2.0)
					var rad := minf(_kb_point(a1, v0).x - _kb_point(a0, v0).x, 22.0) * 0.42
					if part[1] - part[0] > 0.1:  # Long keys stay pill-shaped.
						draw_colored_polygon(_kb_quad(a0 + 0.006, v0 + 0.02, a1 - 0.006, v1), side)
						draw_colored_polygon(_kb_quad(a0 + 0.008, v0 + 0.03, a1 - 0.008, v1 - 0.08), top)
					else:
						draw_circle(c + Vector2(0, 2), rad, side)
						draw_circle(c, rad, top)
						draw_arc(c, rad, 0, TAU, 16, Color("#b8a888"), 1.0)
				else:
					draw_colored_polygon(_kb_quad(a0 + 0.003, v0, a1 - 0.003, v1), side)
					draw_colored_polygon(_kb_quad(a0 + 0.007, v0 + 0.01, a1 - 0.007, v1 - 0.07), top)
					draw_line(_kb_point(a0 + 0.009, v0 + 0.02), _kb_point(a1 - 0.009, v0 + 0.02), Color(1, 1, 1, 0.08), 1)
			u += w
			k += 1
	# Status LEDs in the corner.
	var led_u: float = segs[-1][1] - 0.07
	for i in 3:
		draw_circle(_kb_point(led_u + i * 0.018, 0.025), 1.4, Color("#34a853") if i == 0 else Color(0, 0, 0, 0.35))
	if not use_force:
		_draw_mouse(Game.placed_in_group("mouse"))


func _draw_mouse(style: String) -> void:
	# Mouse pad.
	var pad := PackedVector2Array([Vector2(884, 630), Vector2(978, 630), Vector2(990, 712), Vector2(874, 712)])
	draw_colored_polygon(pad, Color("#1e2a3a"))
	draw_polyline(PackedVector2Array([pad[0], pad[1], pad[2], pad[3], pad[0]]), Color("#2f3f55"), 2)
	var m := Vector2(930, 674)
	if style != "mouse_slim":  # The slim mouse is wireless.
		var cable := PackedVector2Array()
		for i in 16:
			var k := i / 15.0
			cable.append(Vector2(930 + sin(k * PI) * 18 - k * 60, 644 - k * 46))
		draw_polyline(cable, Color("#16181b"), 3)
	match style:
		"mouse_vertical":
			# Tall "handshake" mouse seen from the front-left: a fin with thumb buttons.
			_draw_ellipse(m + Vector2(4, 22), Vector2(24, 8), Color(0, 0, 0, 0.3))
			draw_colored_polygon(PackedVector2Array([m + Vector2(-20, 24), m + Vector2(-14, -10), m + Vector2(-2, -30),
				m + Vector2(14, -26), m + Vector2(22, 0), m + Vector2(22, 24)]), Color("#2b2e33"))
			draw_colored_polygon(PackedVector2Array([m + Vector2(-2, -30), m + Vector2(14, -26), m + Vector2(22, 0),
				m + Vector2(12, 2), m + Vector2(6, -22)]), Color("#3c4048"))
			_draw_rounded_rect(Rect2(m + Vector2(-14, -2), Vector2(10, 5)), 2, Color("#5f6368"))
			_draw_rounded_rect(Rect2(m + Vector2(-13, 6), Vector2(10, 5)), 2, Color("#5f6368"))
			draw_circle(m + Vector2(12, 14), 2, Color("#1a73e8"))
		"mouse_trackball":
			_draw_ellipse(m + Vector2(3, 6), Vector2(26, 24), Color(0, 0, 0, 0.3))
			_draw_ellipse(m, Vector2(26, 25), Color("#3a3d42"))
			_draw_ellipse(m + Vector2(0, -2), Vector2(23, 22), Color("#4a4e55"))
			draw_circle(m + Vector2(-3, 0), 14, Color("#b3261e"))
			draw_circle(m + Vector2(-3, 0), 12, Color("#d93025"))
			_draw_ellipse(m + Vector2(-8, -5), Vector2(4, 3), Color(1, 1, 1, 0.45))
			_draw_rounded_rect(Rect2(m + Vector2(14, -14), Vector2(8, 12)), 3, Color("#2b2d31"))
		"mouse_slim":
			_draw_ellipse(m + Vector2(3, 5), Vector2(19, 27), Color(0, 0, 0, 0.25))
			_draw_rounded_rect(Rect2(m - Vector2(18, 27), Vector2(36, 54)), 17, Color("#d5d7db"))
			_draw_rounded_rect(Rect2(m - Vector2(17, 27), Vector2(34, 51)), 16, Color("#f8f9fa"))
			_draw_ellipse(m + Vector2(-7, -14), Vector2(4, 9), Color(1, 1, 1, 0.9))
		_:
			var rgb := style == "rgb_mouse"
			_draw_ellipse(m + Vector2(3, 5), Vector2(20, 27), Color(0, 0, 0, 0.3))
			if rgb:
				_draw_ellipse(m + Vector2(0, 2), Vector2(27, 34), AccessoryView.rgb_at(0.0, _t) * Color(1, 1, 1, 0.25))
				_draw_ellipse(m, Vector2(22, 30), AccessoryView.rgb_at(0.0, _t))
			_draw_ellipse(m, Vector2(20, 28), Color("#16181b"))
			_draw_ellipse(m + Vector2(0, -1), Vector2(18, 26), Color("#2b2e33"))
			_draw_ellipse(m + Vector2(0, 8), Vector2(16, 17), Color("#24272b"))
			draw_line(m + Vector2(0, -26), m + Vector2(0, -6), Color("#16181b"), 2)
			draw_line(m + Vector2(-16, -6), m + Vector2(16, -6), Color(0, 0, 0, 0.35), 1.5)
			_draw_rounded_rect(Rect2(m + Vector2(-2.5, -20), Vector2(5, 10)), 2, AccessoryView.rgb_at(0.3, _t) if rgb else Color("#5f6368"))
			draw_line(m + Vector2(-2, -17), m + Vector2(2, -17), Color("#9aa0a6"), 1)
			_draw_ellipse(m + Vector2(-8, -14), Vector2(4, 8), Color(1, 1, 1, 0.08))
			if rgb:
				draw_line(m + Vector2(-10, 20), m + Vector2(10, 20), AccessoryView.rgb_at(0.6, _t), 3)
			else:
				draw_circle(m + Vector2(0, 16), 1.5, Color("#1a73e8"))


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
