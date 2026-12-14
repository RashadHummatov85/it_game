## Market picture of a keyboard or mouse: the real desk drawing, zoomed in on that one thing.
extends "res://scripts/desk_art.gd"

const KB_REGION := Rect2(405, 622, 470, 104)
const MOUSE_REGION := Rect2(868, 626, 128, 90)

var item := ""
var art_scale := 1.0


static func base_size_for(item_id: String) -> Vector2:
	return Vector2(170, 64) if Game.MARKET_ITEMS[item_id].get("group", "") == "keyboard" else Vector2(90, 64)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	use_force = true


func _draw() -> void:
	var is_kb: bool = Game.MARKET_ITEMS[item].get("group", "") == "keyboard"
	var region := KB_REGION if is_kb else MOUSE_REGION
	var k := minf(size.x / region.size.x, size.y / region.size.y)
	draw_set_transform((size - region.size * k) / 2.0 - region.position * k, 0.0, Vector2(k, k))
	if is_kb:
		force_kb = item
		_draw_keyboard_and_mouse()
	else:
		_draw_mouse(item)
