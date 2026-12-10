## Look of the main menu, pause menu and settings (dark, big, readable).
extends RefCounted

const UI = preload("res://scripts/ui_kit.gd")

const PANEL := Color(0.11, 0.12, 0.15, 0.96)
const ACCENT := Color("#fbbc04")
const TEXT := Color("#e8eaed")
const MUTED := Color("#9aa0a6")


static func theme() -> Theme:
	var t := UI.make_screen_theme()
	t.default_font_size = 18
	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "CheckBox", TEXT)
	return t


static func panel(min_size := Vector2(460, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	p.add_theme_stylebox_override("panel", UI.box(PANEL, 14, Color(1, 1, 1, 0.12), 1, 24))
	return p


static func button(text: String, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 20)
	var base := Color("#1a73e8") if primary else Color("#303134")
	b.add_theme_stylebox_override("normal", UI.box(base, 8, Color.TRANSPARENT, 0, 8))
	b.add_theme_stylebox_override("hover", UI.box(base.lightened(0.15), 8, ACCENT, 2, 8))
	b.add_theme_stylebox_override("pressed", UI.box(base.darkened(0.2), 8, ACCENT, 2, 8))
	b.add_theme_stylebox_override("focus", UI.box(Color.TRANSPARENT, 8, ACCENT, 2, 8))
	b.add_theme_stylebox_override("disabled", UI.box(Color("#26272a"), 8, Color.TRANSPARENT, 0, 8))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, TEXT)
	b.add_theme_color_override("font_disabled_color", Color("#5f6368"))
	return b


static func title(text: String, size := 34) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT)
	return l


## Dark see-through layer that fills the window and centres its content.
static func overlay() -> ColorRect:
	var o := ColorRect.new()
	o.color = Color(0, 0, 0, 0.6)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	return o
