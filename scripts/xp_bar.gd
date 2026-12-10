## Big XP bar in the taskbar. Animates filling up (or draining) when XP changes.
extends Control

const FILL := Color("#fbbc04")
const FILL_LOSS := Color("#ea4335")
const BG := Color("#3c4043")

var shown_xp := 0.0
var _flash := 0.0
var _losing := false


func _ready() -> void:
	custom_minimum_size = Vector2(250, 28)
	shown_xp = Game.xp
	Game.xp_changed.connect(_on_xp_changed)


func _on_xp_changed(_xp: int, delta: int) -> void:
	if delta != 0:
		_flash = 1.0
		_losing = delta < 0


func _process(delta: float) -> void:
	var target := float(Game.xp)
	if not is_equal_approx(shown_xp, target):
		var speed := maxf(15.0, absf(target - shown_xp) * 1.5)  # Takes about 1 second.
		shown_xp = move_toward(shown_xp, target, speed * delta)
		queue_redraw()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.2)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var bg := StyleBoxFlat.new()
	bg.bg_color = BG
	bg.set_corner_radius_all(int(size.y / 2))
	bg.border_color = FILL.lerp(Color.WHITE, _flash) if not _losing else FILL_LOSS
	bg.set_border_width_all(2 if _flash > 0.0 else 1)
	draw_style_box(bg, r)

	var p := Game.rank_progress(shown_xp)
	if p > 0.0:
		var fill := StyleBoxFlat.new()
		var base := FILL_LOSS if (_losing and _flash > 0.0) else FILL
		fill.bg_color = base.lerp(Color.WHITE, _flash * 0.5)
		fill.set_corner_radius_all(int(size.y / 2) - 2)
		var w := maxf(size.y - 4, (size.x - 4) * p)
		draw_style_box(fill, Rect2(2, 2, w, size.y - 4))

	var font := get_theme_default_font()
	var next := Game.next_rank_xp()
	var rank := Game.rank_for(shown_xp).to_upper()
	var value := "%d / %d XP" % [roundi(shown_xp), next] if next > 0 else "%d XP" % roundi(shown_xp)
	var y := size.y / 2 + 5
	_shadow_text(font, Vector2(12, y), rank, HORIZONTAL_ALIGNMENT_LEFT, 14)
	_shadow_text(font, Vector2(0, y), value + "   ", HORIZONTAL_ALIGNMENT_RIGHT, 14)


func _shadow_text(font: Font, pos: Vector2, text: String, align: int, font_size: int) -> void:
	draw_string(font, pos + Vector2(1, 1), text, align, size.x, font_size, Color(0, 0, 0, 0.6))
	draw_string(font, pos, text, align, size.x, font_size, Color.WHITE)
