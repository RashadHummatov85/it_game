## Small helpers for building the in-monitor UI from code.
extends RefCounted

const BLUE := Color("#1a73e8")
const BLUE_DARK := Color("#1559b8")
const TEXT := Color("#202124")
const TEXT_MUTED := Color("#5f6368")
const BORDER := Color("#dadce0")
const BG := Color("#f1f3f4")
const CARD := Color("#ffffff")
const GREEN := Color("#188038")
const RED := Color("#d93025")
const ORANGE := Color("#e37400")


static func box(color: Color, radius := 4, border_color := Color.TRANSPARENT, border := 0, pad := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	if border > 0:
		s.border_color = border_color
		s.set_border_width_all(border)
	s.content_margin_left = pad + 2
	s.content_margin_right = pad + 2
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


## Light, Google-like theme for everything inside the monitor.
static func make_screen_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 14

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)

	# Primary buttons (blue).
	t.set_stylebox("normal", "Button", box(BLUE, 4, Color.TRANSPARENT, 0, 6))
	t.set_stylebox("hover", "Button", box(BLUE_DARK, 4, Color.TRANSPARENT, 0, 6))
	t.set_stylebox("pressed", "Button", box(BLUE_DARK.darkened(0.2), 4, Color.TRANSPARENT, 0, 6))
	t.set_stylebox("disabled", "Button", box(Color("#c4c7c5"), 4, Color.TRANSPARENT, 0, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#f1f3f4"))

	# Text fields.
	t.set_stylebox("normal", "LineEdit", box(CARD, 4, BORDER, 1, 5))
	t.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, 4, BLUE, 2, 5))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color("#9aa0a6"))
	t.set_color("caret_color", "LineEdit", TEXT)
	t.set_color("selection_color", "LineEdit", Color("#c2dbff"))

	# Dropdowns.
	t.set_stylebox("normal", "OptionButton", box(CARD, 4, BORDER, 1, 5))
	t.set_stylebox("hover", "OptionButton", box(Color("#f8f9fa"), 4, BORDER, 1, 5))
	t.set_stylebox("pressed", "OptionButton", box(Color("#e8eaed"), 4, BORDER, 1, 5))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "OptionButton", TEXT)

	# Check boxes.
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(s, "CheckBox", empty)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "CheckBox", TEXT)

	# Lists.
	t.set_stylebox("panel", "ItemList", box(CARD, 4, BORDER, 1, 4))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("selected", "ItemList", box(Color("#e8f0fe"), 3))
	t.set_stylebox("selected_focus", "ItemList", box(Color("#d2e3fc"), 3))
	t.set_stylebox("hovered", "ItemList", box(Color("#f1f3f4"), 3))
	t.set_stylebox("cursor", "ItemList", empty)
	t.set_stylebox("cursor_unfocused", "ItemList", empty)
	t.set_color("font_color", "ItemList", TEXT)
	t.set_color("font_hovered_color", "ItemList", TEXT)
	t.set_color("font_selected_color", "ItemList", TEXT)
	t.set_constant("v_separation", "ItemList", 6)

	t.set_stylebox("panel", "PanelContainer", box(CARD, 6, BORDER, 1, 10))
	return t


static func label(text: String, size := 14, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, secondary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if secondary:
		b.add_theme_stylebox_override("normal", box(CARD, 4, BORDER, 1, 6))
		b.add_theme_stylebox_override("hover", box(Color("#f8f9fa"), 4, BORDER, 1, 6))
		b.add_theme_stylebox_override("pressed", box(Color("#e8eaed"), 4, BORDER, 1, 6))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, BLUE)
	return b


static func card() -> PanelContainer:
	return PanelContainer.new()
