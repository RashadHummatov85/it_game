## The second monitor (bought in the Market). It stands on the desk to the right of the main
## monitor, like an extended display: look right (move the mouse to the right edge) to see it,
## and send any app window there with the ⇄ button in the window's title bar.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const DeskArt = preload("res://scripts/desk_art.gd")

const WIDTH := 980.0  # How much wider the desk gets.
const SCREEN_RECT := Rect2(40, 28, 920, 520)  # Same size as the main screen.
const BAR_H := 30.0

signal back_requested  # "◀ Main screen" was clicked.

var screen: Control  # The display itself (theme, wallpaper, app area, bottom bar).
var app_area: Control  # Windows moved to this display go in here.
var hint: Label


func _ready() -> void:
	size = Vector2(WIDTH, 720)
	mouse_filter = MOUSE_FILTER_IGNORE
	screen = Control.new()
	screen.position = SCREEN_RECT.position
	screen.size = SCREEN_RECT.size
	screen.clip_contents = true
	screen.theme = UI.make_screen_theme()
	add_child(screen)

	var wall := ColorRect.new()
	wall.color = Color("#1f3b57")
	wall.set_anchors_preset(PRESET_FULL_RECT)
	wall.mouse_filter = MOUSE_FILTER_IGNORE
	screen.add_child(wall)
	hint = UI.label("Display 2\n\nSend an app here with the ⇄ button in its title bar\n(or Ctrl+Shift+→ while the app is open).", 15, Color("#c9d7e6"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(PRESET_FULL_RECT)
	hint.offset_bottom = -BAR_H
	screen.add_child(hint)

	app_area = Control.new()
	app_area.set_anchors_preset(PRESET_FULL_RECT)
	app_area.offset_bottom = -BAR_H
	app_area.mouse_filter = MOUSE_FILTER_IGNORE
	screen.add_child(app_area)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.box(Color("#202124"), 0, Color.TRANSPARENT, 0, 3))
	bar.set_anchors_preset(PRESET_BOTTOM_WIDE)
	bar.offset_top = -BAR_H
	screen.add_child(bar)
	var row := HBoxContainer.new()
	bar.add_child(row)
	var back := Button.new()
	back.text = "◀  Main screen"
	back.tooltip_text = "Look back at the main monitor (or move the mouse to the left edge)"
	back.focus_mode = FOCUS_NONE
	back.add_theme_font_size_override("font_size", 12)
	back.add_theme_color_override("font_color", Color("#8ab4f8"))
	back.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 2))
	back.add_theme_stylebox_override("hover", UI.box(Color("#3c4043"), 4, Color.TRANSPARENT, 0, 2))
	back.pressed.connect(func(): back_requested.emit())
	row.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(UI.label("Display 2  ", 12, Color("#9aa0a6")))


func has_window() -> bool:
	return app_area.get_child_count() > 0


func _process(_delta: float) -> void:
	hint.visible = not has_window()


func _draw() -> void:
	# Wall and desk, continuing the main desk to the right.
	var top := Color("#2d3a4b")
	var bottom := Color("#3d4f63")
	for i in 24:
		var y0 := DeskArt.DESK_TOP * i / 24
		draw_rect(Rect2(0, y0, size.x, DeskArt.DESK_TOP / 24 + 1), top.lerp(bottom, i / 24.0))
	draw_rect(Rect2(0, DeskArt.DESK_TOP, size.x, size.y - DeskArt.DESK_TOP), Color("#7a5230"))
	draw_rect(Rect2(0, DeskArt.DESK_TOP, size.x, 6), Color("#946740"))
	for i in 6:
		var y := DeskArt.DESK_TOP + 22 + i * 19
		draw_line(Vector2(0, y), Vector2(size.x, y + 4), Color(0, 0, 0, 0.08), 2)
	# Monitor: stand, bezel, screen, power LED.
	var outer := SCREEN_RECT.grow(DeskArt.BEZEL)
	var cx := SCREEN_RECT.get_center().x
	draw_rect(Rect2(cx - 34, outer.end.y - 4, 68, DeskArt.DESK_TOP - outer.end.y + 18), Color("#2a2d31"))
	_ellipse(Vector2(cx, DeskArt.DESK_TOP + 20), Vector2(130, 16), Color("#202326"))
	_ellipse(Vector2(cx, DeskArt.DESK_TOP + 17), Vector2(124, 12), Color("#2f3338"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1b1d20")
	sb.set_corner_radius_all(10)
	draw_style_box(sb, outer)
	draw_rect(SCREEN_RECT.grow(1), Color.BLACK)
	draw_circle(Vector2(outer.end.x - 22, outer.end.y - 7), 2.5, Color("#34a853"))
	# A cable running back to the main monitor.
	draw_polyline(PackedVector2Array([Vector2(cx - 20, DeskArt.DESK_TOP - 2), Vector2(cx - 300, DeskArt.DESK_TOP + 2),
		Vector2(-40, DeskArt.DESK_TOP)]), Color("#141518"), 3.0)


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)
