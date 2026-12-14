## Settings app on the in-game desktop (not the game's own settings menu).
## A list of sections on the left; each section is built by one function, so new ones are easy:
## add an entry to SECTIONS and a _build_<id>() function.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Wallpaper = preload("res://scripts/ui/wallpaper.gd")

const SECTIONS := [
	{"id": "background", "name": "Background"},
	{"id": "about", "name": "About this PC"},
]

var _page: VBoxContainer
var _nav := {}  # section id -> Button
var wallpaper_buttons := {}  # wallpaper id -> Button (used by tests)


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(Color("#5f6368"), 0, Color.TRANSPARENT, 0, 8))
	header.add_child(UI.label("Settings", 16, Color.WHITE))
	root.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	root.add_child(body)
	var nav_bg := PanelContainer.new()
	nav_bg.add_theme_stylebox_override("panel", UI.box(Color("#eceff3"), 0, Color.TRANSPARENT, 0, 10))
	nav_bg.custom_minimum_size = Vector2(170, 0)
	body.add_child(nav_bg)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 4)
	nav_bg.add_child(nav)
	for sec in SECTIONS:
		var b := UI.button(sec["name"], true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var id: String = sec["id"]
		b.pressed.connect(func(): show_section(id))
		nav.add_child(b)
		_nav[id] = b
	var more := UI.label("More settings\ncoming soon...", 11, UI.TEXT_MUTED)
	nav.add_child(more)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	scroll.add_child(margin)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 10)
	margin.add_child(_page)
	show_section("background")


func show_section(id: String) -> void:
	for c in _page.get_children():
		c.queue_free()
	wallpaper_buttons.clear()
	for sid in _nav:
		_nav[sid].add_theme_color_override("font_color", UI.BLUE if sid == id else UI.TEXT)
	call("_build_" + id)


func _build_background() -> void:
	_page.add_child(UI.label("Background", 18))
	for live in [false, true]:
		_page.add_child(UI.label("Live backgrounds  (they move)" if live else "Pictures", 14, UI.TEXT_MUTED))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_page.add_child(grid)
		for wid in Wallpaper.WALLPAPERS:
			var wp: Dictionary = Wallpaper.WALLPAPERS[wid]
			if wp.get("live", false) != live:
				continue
			grid.add_child(_wallpaper_card(wid, wp))


func _wallpaper_card(wid: String, wp: Dictionary) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(176, 122)
	b.focus_mode = FOCUS_NONE
	var chosen: bool = Settings.wallpaper == wid
	b.add_theme_stylebox_override("normal", UI.box(Color.WHITE, 6, UI.BLUE if chosen else UI.BORDER, 3 if chosen else 1, 6))
	b.add_theme_stylebox_override("hover", UI.box(Color("#f1f6fe"), 6, UI.BLUE, 2, 6))
	b.add_theme_stylebox_override("pressed", UI.box(Color("#e8f0fe"), 6, UI.BLUE, 3, 6))
	b.pressed.connect(func():
		Settings.set_wallpaper(wid)
		show_section("background"))
	var pic := Wallpaper.new()
	pic.wallpaper_id = wid
	pic.position = Vector2(8, 8)
	pic.size = Vector2(160, 84)
	b.add_child(pic)
	var name_label := UI.label(wp["name"] + ("   ✓" if chosen else ""), 12)
	name_label.position = Vector2(10, 96)
	name_label.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(name_label)
	if wp.get("live", false):
		var tag := UI.label(" LIVE ", 10, Color.WHITE)
		tag.add_theme_stylebox_override("normal", UI.box(UI.RED, 3, Color.TRANSPARENT, 0, 2))
		tag.position = Vector2(124, 12)
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(tag)
	wallpaper_buttons[wid] = b
	return b


func _build_about() -> void:
	_page.add_child(UI.label("About this PC", 18))
	var info := UI.label("Nimbus Corp workstation\nIT Support desk\n\nOS: NimbusOS 1.0\nSigned in as: you@nimbus-corp.com", 13)
	_page.add_child(info)
