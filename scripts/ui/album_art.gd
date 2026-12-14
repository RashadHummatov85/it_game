## Album cover drawn in code (no image files). Used by the music player and the Market.
##   album_slow:    dusk sky, moon and soft rain
##   album_generic: bright shapes on teal, like an office poster
##   album_rock:    black cover, red lightning bolt and stripes
extends Control

var album_id := "album_slow":
	set(v):
		album_id = v
		queue_redraw()
var spinning := false  # Small "playing" sparkle in the corner.
var _t := 0.0


func _process(delta: float) -> void:
	if spinning:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var r := Rect2(Vector2.ZERO, Vector2(s, s))
	match album_id:
		"album_slow":
			_gradient(r, Color("#3b2a6b"), Color("#f08a5d"))
			draw_circle(Vector2(s * 0.68, s * 0.32), s * 0.14, Color("#fff4d6"))
			draw_circle(Vector2(s * 0.74, s * 0.28), s * 0.12, Color("#4a3577").lerp(Color("#f08a5d"), 0.2))
			for i in 9:
				var x := fmod(i * s * 0.13 + s * 0.05, s)
				var y := fmod(i * s * 0.27, s * 0.6) + s * 0.08
				draw_line(Vector2(x, y), Vector2(x - s * 0.04, y + s * 0.12), Color(1, 1, 1, 0.35), maxf(1.0, s / 60.0))
			# Low hills.
			var hills := PackedVector2Array([Vector2(0, s), Vector2(0, s * 0.78), Vector2(s * 0.3, s * 0.7),
				Vector2(s * 0.6, s * 0.8), Vector2(s, s * 0.68), Vector2(s, s)])
			draw_colored_polygon(hills, Color("#24194a"))
		"album_generic":
			draw_rect(r, Color("#0f9d8a"))
			draw_circle(Vector2(s * 0.34, s * 0.38), s * 0.24, Color("#ffd166"))
			draw_rect(Rect2(s * 0.45, s * 0.42, s * 0.42, s * 0.42), Color("#ef476f"))
			draw_colored_polygon(PackedVector2Array([Vector2(s * 0.1, s * 0.9), Vector2(s * 0.45, s * 0.9), Vector2(s * 0.27, s * 0.6)]), Color("#118ab2"))
			draw_circle(Vector2(s * 0.66, s * 0.63), s * 0.08, Color("#fdfcdc"))
		"album_rock":
			draw_rect(r, Color("#141414"))
			for i in 5:
				var x0 := -s * 0.2 + i * s * 0.28
				draw_colored_polygon(PackedVector2Array([Vector2(x0, s), Vector2(x0 + s * 0.08, s),
					Vector2(x0 + s * 0.38, 0), Vector2(x0 + s * 0.3, 0)]), Color(1, 1, 1, 0.06))
			var bolt := PackedVector2Array([Vector2(s * 0.58, s * 0.08), Vector2(s * 0.28, s * 0.55), Vector2(s * 0.48, s * 0.55),
				Vector2(s * 0.38, s * 0.92), Vector2(s * 0.74, s * 0.4), Vector2(s * 0.53, s * 0.4)])
			draw_colored_polygon(bolt, Color("#e63946"))
			draw_polyline(bolt + PackedVector2Array([bolt[0]]), Color("#ffb4a2"), maxf(1.0, s / 50.0))
	if spinning:
		# Three little "equalizer" bars bouncing in the corner while music plays.
		for i in 3:
			var h := s * (0.08 + 0.1 * absf(sin(_t * (3.0 + i * 1.3) + i)))
			draw_rect(Rect2(s * (0.74 + i * 0.07), s * 0.94 - h, s * 0.05, h), Color(1, 1, 1, 0.9))
	# Soft frame so covers look like real album covers.
	draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)


func _gradient(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
