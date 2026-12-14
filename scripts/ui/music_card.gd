## The "now playing" music player card shown in the taskbar tray (after you buy an album).
## Cover, song and band, a progress bar you can click to jump, back / play-pause / next,
## volume, and buttons to switch between the albums you own.
extends PanelContainer

const UI = preload("res://scripts/ui_kit.gd")
const AlbumArt = preload("res://scripts/ui/album_art.gd")

const ACCENTS := {
	"album_slow": Color("#7b5ea7"),
	"album_generic": Color("#0f9d8a"),
	"album_rock": Color("#e63946"),
}
const TEXT := Color("#f1f3f4")
const MUTED := Color("#b8bcc2")

var art: Control
var title_label: Label
var artist_label: Label
var progress: HSlider
var elapsed_label: Label
var left_label: Label
var play_btn: Button
var prev_btn: Button
var next_btn: Button
var volume: HSlider
var album_row: HBoxContainer
var _seeking := false


## A round, flat button that draws its own icon (play, pause, back, next, speaker).
class IconButton extends Button:
	var kind := "play"
	var big := false

	func _ready() -> void:
		focus_mode = FOCUS_NONE
		flat = true
		custom_minimum_size = Vector2(44, 44) if big else Vector2(34, 34)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var hover := StyleBoxFlat.new()
		hover.bg_color = Color(1, 1, 1, 0.12)
		hover.set_corner_radius_all(22)
		add_theme_stylebox_override("hover", hover)
		add_theme_stylebox_override("pressed", hover)
		add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	func _draw() -> void:
		var c := size / 2.0
		var u := (9.0 if big else 6.5)
		var col := Color.WHITE
		match kind:
			"play":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-u * 0.7, -u), c + Vector2(u, 0), c + Vector2(-u * 0.7, u)]), col)
			"pause":
				draw_rect(Rect2(c.x - u * 0.8, c.y - u, u * 0.55, u * 2), col)
				draw_rect(Rect2(c.x + u * 0.25, c.y - u, u * 0.55, u * 2), col)
			"next", "prev":
				var d := 1.0 if kind == "next" else -1.0
				for k in 2:
					var ox := (k - 1.0) * u * d + u * 0.1 * d
					draw_colored_polygon(PackedVector2Array([c + Vector2(ox - u * 0.0 * d, -u * 0.8),
						c + Vector2(ox + u * d, 0), c + Vector2(ox, u * 0.8)]), col)


func _init() -> void:
	custom_minimum_size = Vector2(300, 0)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)

	# Cover + song info.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	art = AlbumArt.new()
	art.custom_minimum_size = Vector2(64, 64)
	top.add_child(art)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(info)
	var source := UI.label("Nimbus PC  →  Desk speakers", 11, MUTED)
	info.add_child(source)
	title_label = UI.label("", 17, TEXT)
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(title_label)
	artist_label = UI.label("", 13, MUTED)
	artist_label.clip_text = true
	artist_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(artist_label)

	# Progress: 0:58 ======----- -2:46
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	v.add_child(prow)
	elapsed_label = UI.label("0:00", 11, MUTED)
	elapsed_label.custom_minimum_size = Vector2(32, 0)
	prow.add_child(elapsed_label)
	progress = _slider()
	progress.step = 0.1
	progress.tooltip_text = "Click or drag to jump in the song"
	progress.drag_started.connect(func(): _seeking = true)
	progress.drag_ended.connect(func(_changed):
		_seeking = false
		Music.seek(progress.value))
	progress.value_changed.connect(func(x): if not _seeking: Music.seek(x))
	prow.add_child(progress)
	left_label = UI.label("-0:00", 11, MUTED)
	left_label.custom_minimum_size = Vector2(36, 0)
	left_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prow.add_child(left_label)

	# Back / play-pause / next.
	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 18)
	v.add_child(crow)
	prev_btn = _icon("prev", "Previous song")
	prev_btn.pressed.connect(Music.previous_track)
	crow.add_child(prev_btn)
	play_btn = _icon("play", "Play / pause", true)
	play_btn.pressed.connect(Music.toggle_play)
	crow.add_child(play_btn)
	next_btn = _icon("next", "Next song")
	next_btn.pressed.connect(Music.next_track)
	crow.add_child(next_btn)

	# Volume.
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 8)
	v.add_child(vrow)
	vrow.add_child(_speaker(false))
	volume = _slider()
	volume.max_value = 1.0
	volume.step = 0.02
	volume.tooltip_text = "Music volume"
	volume.value_changed.connect(func(x): Music.set_volume(x))
	vrow.add_child(volume)
	vrow.add_child(_speaker(true))

	# Albums you own: click one to play it.
	album_row = HBoxContainer.new()
	album_row.add_theme_constant_override("separation", 6)
	v.add_child(album_row)

	Music.track_changed.connect(refresh)
	Music.settings_changed.connect(refresh)
	Game.items_changed.connect(refresh)
	refresh()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var length: float = Music.length()
	var pos: float = Music.position()
	if not _seeking:
		progress.max_value = maxf(length, 1.0)
		progress.set_value_no_signal(pos)
	var shown := progress.value if _seeking else pos
	elapsed_label.text = Music.format_time(shown)
	left_label.text = "-" + Music.format_time(maxf(0.0, length - shown))


func refresh() -> void:
	if title_label == null:
		return
	var a: Dictionary = Music.album()
	var t: Dictionary = Music.track()
	var accent: Color = ACCENTS.get(Music.album_id, Color("#5f6368"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = accent.darkened(0.62)
	bg.border_color = accent.darkened(0.2)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(14)
	bg.set_content_margin_all(12)
	add_theme_stylebox_override("panel", bg)
	art.album_id = Music.album_id
	art.spinning = Music.is_playing()
	if a.is_empty():
		title_label.text = "No music yet"
		artist_label.text = "Buy an album in the Market"
	else:
		title_label.text = t["title"]
		artist_label.text = "%s  ·  %s (%d/%d)" % [t.get("artist", a["artist"]), a["name"], Music.track_index + 1, a["tracks"].size()]
	play_btn.kind = "pause" if Music.is_playing() else "play"
	play_btn.queue_redraw()
	volume.set_value_no_signal(Music.volume)
	_build_album_buttons()


func _build_album_buttons() -> void:
	for c in album_row.get_children():
		c.queue_free()
	var owned: Array[String] = Music.owned_albums()
	if owned.size() < 2:
		album_row.visible = false
		return
	album_row.visible = true
	for id in owned:
		var a: Dictionary = Game.ALBUMS[id]
		var b := Button.new()
		b.text = a["genre"]
		b.tooltip_text = "Play the album \"%s\"" % a["name"]
		b.focus_mode = FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		var active: bool = id == Music.album_id
		var accent: Color = ACCENTS[id]
		b.add_theme_stylebox_override("normal", UI.box(accent if active else Color(1, 1, 1, 0.08), 12, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("hover", UI.box(accent.lightened(0.15), 12, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("pressed", UI.box(accent, 12, Color.TRANSPARENT, 0, 3))
		b.add_theme_color_override("font_color", TEXT)
		b.pressed.connect(func(): Music.play_album(id))
		album_row.add_child(b)


func _icon(kind: String, tip: String, big := false) -> Button:
	var b := IconButton.new()
	b.kind = kind
	b.big = big
	b.tooltip_text = tip
	return b


func _slider() -> HSlider:
	var s := HSlider.new()
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.focus_mode = FOCUS_NONE
	s.min_value = 0.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.22)
	track.set_corner_radius_all(3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1, 1, 1, 0.9)
	fill.set_corner_radius_all(3)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _knob_texture()
	s.add_theme_icon_override("grabber", knob)
	s.add_theme_icon_override("grabber_highlight", knob)
	return s


static func _knob_texture() -> Texture2D:
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for x in 12:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(6, 6))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(6.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Little speaker icon (quiet on the left, loud on the right of the volume bar).
func _speaker(loud: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(22 if loud else 14, 18)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var y := c.size.y / 2.0
		var col := Color(1, 1, 1, 0.7)
		c.draw_rect(Rect2(1, y - 3, 4, 6), col)
		c.draw_colored_polygon(PackedVector2Array([Vector2(4, y - 3), Vector2(10, y - 7), Vector2(10, y + 7), Vector2(4, y + 3)]), col)
		if loud:
			c.draw_arc(Vector2(10, y), 5, -0.9, 0.9, 8, col, 1.5)
			c.draw_arc(Vector2(10, y), 9, -0.9, 0.9, 10, col, 1.5))
	return c
