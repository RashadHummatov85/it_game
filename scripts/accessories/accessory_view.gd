## Desk and wall accessories from the Market, drawn with shapes (no image files).
## The same view is used on the desk and as the picture in the Market.
extends Control

## Size of each drawing before scaling.
const SIZES := {
	"duck": Vector2(80, 64),
	"poster": Vector2(116, 156),
	"clock": Vector2(110, 110),
	"bookshelf": Vector2(150, 100),
	"headphones": Vector2(170, 80),
	"monitor2": Vector2(150, 110),
	"mon_webcam": Vector2(44, 24),
	"mon_lightbar": Vector2(300, 70),
	"mon_figure": Vector2(54, 70),
	"mon_sticky": Vector2(48, 78),
}

var kind := ""
var art_scale := 1.0
var _t := 0.0


static func base_size(k: String) -> Vector2:
	return SIZES.get(k, Vector2(100, 100))


func _ready() -> void:
	custom_minimum_size = base_size(kind) * art_scale


func _process(delta: float) -> void:
	_t += delta
	if kind in ["clock", "duck", "mon_webcam", "mon_figure"]:
		queue_redraw()


func _draw() -> void:
	var bs := base_size(kind)
	draw_set_transform((size - bs * art_scale) / 2.0, 0.0, Vector2(art_scale, art_scale))
	match kind:
		"duck":
			_draw_duck()
		"poster":
			_draw_poster()
		"monitor2":
			_draw_monitor2()
		"clock":
			_draw_clock()
		"bookshelf":
			_draw_bookshelf()
		"headphones":
			_draw_headphones()
		"mon_webcam":
			_draw_webcam()
		"mon_lightbar":
			_draw_lightbar()
		"mon_figure":
			_draw_figure()
		"mon_sticky":
			_draw_sticky()


func _ellipse(c: Vector2, r: Vector2, color: Color, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
	draw_colored_polygon(pts, color)


func _rrect(r: Rect2, radius: int, color: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


## A rubber duck: every helpdesk needs one to explain problems to. It bobs a little.
func _draw_duck() -> void:
	var bob := sin(_t * 2.0) * 1.2
	var yellow := Color("#ffd23f")
	var shade := Color("#e8b100")
	_ellipse(Vector2(40, 58), Vector2(30, 5), Color(0, 0, 0, 0.25))
	_ellipse(Vector2(38, 42 + bob), Vector2(30, 17), shade)
	_ellipse(Vector2(38, 40 + bob), Vector2(28, 15), yellow)
	# Tail.
	draw_colored_polygon(PackedVector2Array([Vector2(10, 34 + bob), Vector2(2, 24 + bob), Vector2(16, 30 + bob)]), yellow)
	# Wing.
	_ellipse(Vector2(34, 42 + bob), Vector2(12, 7), shade, -0.3)
	# Head.
	draw_circle(Vector2(56, 22 + bob), 14, yellow)
	draw_circle(Vector2(52, 18 + bob), 4, Color(1, 1, 1, 0.35))
	draw_circle(Vector2(60, 18 + bob), 2.6, Color("#202124"))
	draw_circle(Vector2(60.8, 17.2 + bob), 0.9, Color.WHITE)
	# Beak.
	_ellipse(Vector2(72, 25 + bob), Vector2(8, 3.5), Color("#ff8a00"))
	_ellipse(Vector2(71, 27.5 + bob), Vector2(6, 2.2), Color("#e86f00"))


## A framed poster of the (made-up) company: cloud logo over mountains.
func _draw_poster() -> void:
	_rrect(Rect2(0, 0, 116, 156), 3, Color("#3b2a1a"))
	draw_rect(Rect2(6, 6, 104, 144), Color("#f7f3e8"))
	# Sky and sun.
	draw_rect(Rect2(10, 10, 96, 84), Color("#8ec5ff"))
	draw_circle(Vector2(80, 32), 12, Color("#ffd23f"))
	# Mountains.
	draw_colored_polygon(PackedVector2Array([Vector2(10, 94), Vector2(42, 46), Vector2(70, 94)]), Color("#4a6fa5"))
	draw_colored_polygon(PackedVector2Array([Vector2(46, 94), Vector2(76, 56), Vector2(106, 94)]), Color("#2f4f7f"))
	draw_colored_polygon(PackedVector2Array([Vector2(36, 55), Vector2(42, 46), Vector2(48, 55)]), Color.WHITE)
	# Cloud logo.
	for c in [Vector2(30, 28), Vector2(40, 22), Vector2(50, 28)]:
		draw_circle(c, 9, Color.WHITE)
	draw_rect(Rect2(24, 28, 32, 8), Color.WHITE)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(10, 116), "NIMBUS", HORIZONTAL_ALIGNMENT_CENTER, 96, 18, Color("#202124"))
	draw_string(font, Vector2(10, 134), "we keep it running", HORIZONTAL_ALIGNMENT_CENTER, 96, 9, Color("#5f6368"))


## A wall clock that shows the real time.
func _draw_clock() -> void:
	var c := Vector2(55, 55)
	draw_circle(c + Vector2(2, 3), 52, Color(0, 0, 0, 0.25))
	draw_circle(c, 52, Color("#263238"))
	draw_circle(c, 46, Color("#fafafa"))
	for i in 12:
		var a := i * TAU / 12
		var d := Vector2(sin(a), -cos(a))
		draw_line(c + d * (36 if i % 3 else 33), c + d * 42, Color("#37474f"), 3 if i % 3 == 0 else 1.5)
	var tm := Time.get_time_dict_from_system()
	var sec: float = tm["second"]
	var mins: float = tm["minute"] + sec / 60.0
	var hrs: float = fmod(tm["hour"], 12.0) + mins / 60.0
	_hand(c, hrs / 12.0, 22, 4, Color("#263238"))
	_hand(c, mins / 60.0, 32, 3, Color("#263238"))
	_hand(c, sec / 60.0, 36, 1.5, Color("#ea4335"))
	draw_circle(c, 3.5, Color("#ea4335"))


func _hand(c: Vector2, turn: float, length: float, width: float, color: Color) -> void:
	var a := turn * TAU
	draw_line(c - Vector2(sin(a), -cos(a)) * 6, c + Vector2(sin(a), -cos(a)) * length, color, width)


## A small wall shelf with books and a tiny plant.
func _draw_bookshelf() -> void:
	# Brackets and board.
	draw_rect(Rect2(18, 82, 6, 16), Color("#5d4037"))
	draw_rect(Rect2(126, 82, 6, 16), Color("#5d4037"))
	_rrect(Rect2(0, 74, 150, 10), 2, Color("#8d6e63"))
	draw_rect(Rect2(0, 82, 150, 2), Color("#5d4037"))
	var books := [[Color("#1a73e8"), 16, 56], [Color("#e37400"), 12, 50], [Color("#188038"), 18, 60],
		[Color("#a142f4"), 11, 46], [Color("#d93025"), 15, 54]]
	var x := 8.0
	for b in books:
		var h: float = b[2]
		draw_rect(Rect2(x, 74 - h, b[1], h), b[0])
		draw_rect(Rect2(x + 2, 74 - h + 8, b[1] - 4, 3), Color(1, 1, 1, 0.5))
		draw_rect(Rect2(x, 74 - h, 2, h), Color(0, 0, 0, 0.15))
		x += b[1] + 1
	# A leaning book.
	var base := Vector2(x + 2, 74)
	var pts := PackedVector2Array()
	for p in [Vector2(0, 0), Vector2(13, 0), Vector2(13, -48), Vector2(0, -48)]:
		pts.append(base + p.rotated(-0.35))
	draw_colored_polygon(pts, Color("#fbbc04"))
	# Little plant pot.
	draw_colored_polygon(PackedVector2Array([Vector2(116, 56), Vector2(140, 56), Vector2(136, 74), Vector2(120, 74)]), Color("#c8693a"))
	for i in 5:
		var a := -PI / 2 + (i - 2) * 0.45
		_ellipse(Vector2(128, 50) + Vector2(cos(a), sin(a)) * 9, Vector2(8, 3.5), Color("#43a047"), a)


## Over-ear headphones lying on the desk.
func _draw_headphones() -> void:
	_ellipse(Vector2(85, 70), Vector2(78, 8), Color(0, 0, 0, 0.22))
	# Headband (thick arc).
	draw_arc(Vector2(85, 64), 58, PI * 1.08, PI * 1.92, 32, Color("#2b2e33"), 10)
	draw_arc(Vector2(85, 64), 58, PI * 1.15, PI * 1.85, 32, Color("#4a4e54"), 3)
	# Ear cups.
	for cx in [30.0, 140.0]:
		_rrect(Rect2(cx - 20, 34, 40, 36), 14, Color("#1c1e21"))
		_rrect(Rect2(cx - 16, 38, 32, 28), 11, Color("#3c4043"))
		_ellipse(Vector2(cx, 52), Vector2(9, 8), Color("#1a73e8"))
		_ellipse(Vector2(cx - 2, 50), Vector2(3, 2.5), Color(1, 1, 1, 0.35))


func _draw_monitor2() -> void:
	# A small monitor with a stand, showing a blue "Display 2" screen.
	draw_rect(Rect2(66, 80, 18, 18), Color("#2a2d31"))
	draw_rect(Rect2(40, 96, 70, 8), Color("#202326"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1b1d20")
	sb.set_corner_radius_all(6)
	draw_style_box(sb, Rect2(4, 4, 142, 80))
	draw_rect(Rect2(10, 10, 130, 68), Color("#1f3b57"))
	draw_string(ThemeDB.fallback_font, Vector2(10, 50), "2", HORIZONTAL_ALIGNMENT_CENTER, 130, 26, Color("#c9d7e6"))
	draw_circle(Vector2(136, 80), 1.6, Color("#34a853"))


## Rainbow colour that flows over time: the same wave as the real one on the desk.
static func rgb_at(x: float, t: float) -> Color:
	return Color.from_hsv(fposmod(x - t * 0.25, 1.0), 0.75, 1.0)


## Webcam clipped on top of the monitor. Its little light blinks now and then.
func _draw_webcam() -> void:
	_rrect(Rect2(2, 2, 40, 16), 7, Color("#1b1c1f"))
	draw_circle(Vector2(22, 10), 6, Color("#2d3036"))
	draw_circle(Vector2(22, 10), 3.5, Color("#0b1a33"))
	draw_circle(Vector2(20.5, 8.5), 1.2, Color(1, 1, 1, 0.6))
	draw_circle(Vector2(34, 10), 1.6, Color("#34a853") if fmod(_t, 3.0) < 2.6 else Color("#1b1c1f"))
	_rrect(Rect2(14, 16, 16, 7), 2, Color("#141518"))


## Light bar lamp on top of the screen, with a soft cone of light below it.
func _draw_lightbar() -> void:
	for i in 8:
		var a := 0.05 - i * 0.006
		draw_colored_polygon(PackedVector2Array([Vector2(30 - i * 6, 14), Vector2(270 + i * 6, 14),
			Vector2(285 + i * 6, 30 + i * 5), Vector2(15 - i * 6, 30 + i * 5)]), Color(1.0, 0.95, 0.8, a))
	_rrect(Rect2(20, 4, 260, 11), 5, Color("#2a2c30"))
	_rrect(Rect2(26, 12, 248, 3), 1, Color("#fff4d6"))
	_rrect(Rect2(262, 6, 10, 7), 2, Color("#3c4048"))


## A tiny robot hanging on to the side of the monitor, swinging its legs.
func _draw_figure() -> void:
	var swing := sin(_t * 2.2) * 3.0
	draw_line(Vector2(20, 46), Vector2(16 + swing, 64), Color("#7a8290"), 3)
	draw_line(Vector2(32, 46), Vector2(36 + swing, 64), Color("#7a8290"), 3)
	_rrect(Rect2(10, 22, 32, 26), 6, Color("#4dabf7"))
	_rrect(Rect2(14, 2, 24, 22), 6, Color("#74c0fc"))
	draw_circle(Vector2(21, 13), 3, Color.WHITE)
	draw_circle(Vector2(31, 13), 3, Color.WHITE)
	draw_circle(Vector2(21.5, 13.5), 1.4, Color("#111"))
	draw_circle(Vector2(31.5, 13.5), 1.4, Color("#111"))
	draw_line(Vector2(42, 28), Vector2(50, 24), Color("#7a8290"), 3)  # Arm holding the monitor edge.
	draw_line(Vector2(10, 28), Vector2(4, 36), Color("#7a8290"), 3)
	draw_circle(Vector2(26, 0), 2.5, Color("#ffe066"))


## Three sticky notes on the monitor's edge.
func _draw_sticky() -> void:
	var notes := [[Vector2(4, 4), Color("#fff176"), -0.08, "call HR"], [Vector2(8, 28), Color("#ffab91"), 0.06, "lunch!"], [Vector2(2, 52), Color("#a5d6a7"), -0.03, "backup"]]
	var f := ThemeDB.fallback_font
	var off := (size - base_size(kind) * art_scale) / 2.0
	for n in notes:
		draw_set_transform(off + (n[0] + Vector2(20, 12)) * art_scale, n[2], Vector2(art_scale, art_scale))
		_rrect(Rect2(-20, -12, 40, 24), 1, n[1])
		draw_rect(Rect2(-20, -12, 40, 5), Color(0, 0, 0, 0.06))
		draw_string(f, Vector2(-17, 6), n[3], HORIZONTAL_ALIGNMENT_LEFT, 36, 9, Color("#4a4a4a"))
	draw_set_transform(off, 0.0, Vector2(art_scale, art_scale))
