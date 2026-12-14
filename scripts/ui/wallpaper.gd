## The in-game desktop background. Plain gradients, or "live" ones that move.
## Used by the desktop and, small, as the pictures in the Settings app.
extends Control

const UI = preload("res://scripts/ui_kit.gd")

## id -> name, colours, and live (animated) or not.
const WALLPAPERS := {
	"nimbus": {"name": "Nimbus", "a": "#1e3c72", "b": "#2a9d8f"},
	"sunset": {"name": "Sunset", "a": "#ff7e5f", "b": "#6a3093"},
	"forest": {"name": "Forest", "a": "#134e3a", "b": "#7fb069"},
	"midnight": {"name": "Midnight", "a": "#0f0c29", "b": "#302b63"},
	"mint": {"name": "Mint", "a": "#a8e6cf", "b": "#3d84a8"},
	"aurora": {"name": "Aurora", "a": "#06121f", "b": "#0b2a3a", "live": true},
	"stars": {"name": "Starfield", "a": "#05060f", "b": "#141a3a", "live": true},
	"rain": {"name": "Rainy window", "a": "#2b3a4a", "b": "#4b6278", "live": true},
	"waves": {"name": "Ocean waves", "a": "#023e8a", "b": "#00b4d8", "live": true},
	"lava": {"name": "Lava lamp", "a": "#3a0ca3", "b": "#f72585", "live": true},
}

var wallpaper_id := ""  # "" = follow the player's choice (Settings.wallpaper).
var _t := 0.0
var _stars: Array[Vector3] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 140:
		_stars.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.2, 1.0)))
	Settings.wallpaper_changed.connect(queue_redraw)


func current() -> String:
	var id := wallpaper_id if not wallpaper_id.is_empty() else Settings.wallpaper
	return id if WALLPAPERS.has(id) else "nimbus"


func _process(delta: float) -> void:
	if is_visible_in_tree() and WALLPAPERS[current()].get("live", false):
		_t += delta
		queue_redraw()


func _draw() -> void:
	var wp: Dictionary = WALLPAPERS[current()]
	var a := Color(wp["a"])
	var b := Color(wp["b"])
	# Diagonal gradient in bands.
	var n := 32
	for i in n:
		var c := a.lerp(b, float(i) / (n - 1))
		draw_rect(Rect2(0, size.y * i / n, size.x, size.y / n + 1), c)
	match current():
		"aurora":
			for k in 3:
				var pts := PackedVector2Array()
				var col: Color = [Color(0.2, 1.0, 0.6, 0.16), Color(0.4, 0.6, 1.0, 0.13), Color(0.8, 0.4, 1.0, 0.1)][k]
				for i in 41:
					var x := size.x * i / 40.0
					pts.append(Vector2(x, size.y * (0.25 + k * 0.12) + sin(i * 0.35 + _t * (0.5 + k * 0.2)) * size.y * 0.08))
				for i in range(40, -1, -1):
					var x := size.x * i / 40.0
					pts.append(Vector2(x, size.y * (0.45 + k * 0.12) + sin(i * 0.3 + _t * 0.4 + k) * size.y * 0.06))
				draw_colored_polygon(pts, col)
		"stars":
			for s in _stars:
				var x := fposmod(s.x - _t * 0.02 * s.z, 1.0) * size.x
				var tw := 0.5 + 0.5 * sin(_t * 3.0 * s.z + s.x * 40.0)
				draw_circle(Vector2(x, s.y * size.y), maxf(0.6, s.z * 1.8 * minf(size.x / 900.0, 1.0)), Color(1, 1, 1, 0.3 + 0.6 * tw * s.z))
		"rain":
			for s in _stars:
				var y := fposmod(s.y + _t * 0.5 * s.z, 1.0) * size.y
				var x := s.x * size.x
				draw_line(Vector2(x, y), Vector2(x - 2, y + 12 * s.z), Color(0.8, 0.9, 1.0, 0.25 * s.z), 1.5)
			for i in 14:  # Drops sitting on the glass.
				var s: Vector3 = _stars[i]
				draw_circle(Vector2(s.x * size.x, fposmod(s.y + _t * 0.03 * s.z, 1.0) * size.y), 3.0 * s.z + 1.0, Color(1, 1, 1, 0.12))
		"waves":
			for k in 4:
				var pts := PackedVector2Array()
				var base := size.y * (0.5 + k * 0.13)
				for i in 41:
					var x := size.x * i / 40.0
					pts.append(Vector2(x, base + sin(i * 0.4 + _t * (1.0 + k * 0.3)) * size.y * 0.03))
				pts.append(Vector2(size.x, size.y))
				pts.append(Vector2(0, size.y))
				draw_colored_polygon(pts, Color(1, 1, 1, 0.07 + k * 0.03))
		"lava":
			for k in 6:
				var p := Vector2(size.x * (0.15 + 0.14 * k), size.y * (0.5 + 0.38 * sin(_t * (0.25 + k * 0.05) + k * 1.7)))
				var r := size.y * (0.08 + 0.03 * sin(_t * 0.6 + k))
				draw_circle(p, r * 1.25, Color(1, 0.6, 0.3, 0.12))
				draw_circle(p, r, Color(1.0, 0.45 + 0.05 * k, 0.35, 0.45))
