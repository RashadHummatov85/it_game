## Credits and licenses, shown from the main menu.
extends PanelContainer

const Style = preload("res://scripts/ui/menu_style.gd")

signal closed


func _ready() -> void:
	custom_minimum_size = Vector2(640, 460)
	add_theme_stylebox_override("panel", Style.panel().get_theme_stylebox("panel"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	v.add_child(Style.title("Credits", 28))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("normal_font_size", 16)
	text.add_theme_font_size_override("bold_font_size", 16)
	text.text = (
		"[b]IT Helpdesk[/b]\nGame idea and design: Rashad\nPrototype built with help from Claude (Anthropic)\n\n"
		+ "[b]Engine[/b]\nMade with Godot Engine (godotengine.org), MIT license.\n"
		+ "Copyright (c) 2014-present Godot Engine contributors; (c) 2007-2014 Juan Linietsky, Ariel Manzur.\n\n"
		+ "[b]Music[/b]\nAll songs are CC0 (public domain) from OpenGameArt.org: Holizna (Lo-Fi and Chill, Happy Electronic), LushoGames, Madworld Games, HydroGene, nene and annandistance. Full list in audio/music/LICENSES.md.\n\n"
		+ "[b]Art[/b]\nAll art is drawn in code with simple shapes for this game.\n\n"
		+ "[b]Names[/b]\nNimbus Corp, its apps, data sources and people are made up. Any resemblance is a coincidence."
	)
	scroll.add_child(text)
	var back := Style.button("Back", true)
	back.pressed.connect(func(): closed.emit())
	v.add_child(back)
