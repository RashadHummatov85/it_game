## A desktop shortcut: a coloured tile with a symbol, a name under it, and an optional badge.
extends Button

var _color := Color.WHITE
var _glyph := ""
var _name := ""
var _key := ""
var _badge := 0


func setup(app_name: String, color: Color, glyph: String, key_hint: String) -> void:
	_name = app_name
	_color = color
	_glyph = glyph
	_key = key_hint
	text = ""
	tooltip_text = "%s (%s)" % [app_name, key_hint]
	flat = true
	focus_mode = FOCUS_NONE
	custom_minimum_size = Vector2(116, 78)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func set_badge(n: int) -> void:
	_badge = n
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	if is_hovered():
		var hl := StyleBoxFlat.new()
		hl.bg_color = Color(1, 1, 1, 0.15)
		hl.set_corner_radius_all(6)
		draw_style_box(hl, Rect2(Vector2.ZERO, size))
	var tile := Rect2(size.x / 2 - 22, 4, 44, 44)
	var sb := StyleBoxFlat.new()
	sb.bg_color = _color
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 3
	draw_style_box(sb, tile)
	draw_string(font, Vector2(tile.position.x, tile.position.y + 31), _glyph, HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, 24, Color.WHITE)
	draw_string(font, Vector2(1, 65), _name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0, 0, 0, 0.6))
	draw_string(font, Vector2(0, 64), _name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color.WHITE)
	if _badge > 0:
		var c := Vector2(tile.end.x - 2, tile.position.y + 4)
		draw_circle(c, 10, Color("#d93025"))
		draw_string(font, c + Vector2(-10, 5), str(_badge), HORIZONTAL_ALIGNMENT_CENTER, 20, 12, Color.WHITE)
