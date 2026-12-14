## Shows the accessories the player placed on the desk.
## Click an accessory to get a "Put away" button (it goes back to the Market, still owned).
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const CatView = preload("res://scripts/accessories/cat_view.gd")
const AccessoryView = preload("res://scripts/accessories/accessory_view.gd")
const GearPreview = preload("res://scripts/accessories/gear_preview.gd")

## Accessory id -> where its top-left corner goes on the 1280x720 desk.
const SPOTS := {
	"cat": Vector2(985, 608),
	"duck": Vector2(782, 548),
	"headphones": Vector2(205, 606),
	"poster": Vector2(32, 272),
	"clock": Vector2(1145, 70),
	"bookshelf": Vector2(1120, 250),
	"mon_webcam": Vector2(236, 1),
	"mon_lightbar": Vector2(490, 0),
	"mon_figure": Vector2(1094, 372),
	"mon_sticky": Vector2(138, 440),
}

var views := {}  # item id -> Control
var put_away_btn: Button
var _btn_item := ""
var _btn_time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	put_away_btn = UI.button("Put away")
	put_away_btn.visible = false
	put_away_btn.pressed.connect(_on_put_away)
	add_child(put_away_btn)
	Game.items_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if _btn_time > 0.0:
		_btn_time -= delta
		if _btn_time <= 0.0:
			put_away_btn.visible = false


static func make_view(item_id: String) -> Control:
	match item_id:
		"cat":
			return CatView.new()
	if Game.MARKET_ITEMS.get(item_id, {}).get("group", "") in ["keyboard", "mouse", "desk"]:
		var g := GearPreview.new()
		g.item = item_id
		g.custom_minimum_size = GearPreview.base_size_for(item_id)
		return g
	if AccessoryView.SIZES.has(item_id):
		var v := AccessoryView.new()
		v.kind = item_id
		v.custom_minimum_size = AccessoryView.base_size(item_id)
		return v
	return null


func _refresh() -> void:
	for id in views.keys():
		if not Game.placed_items.has(id):
			views[id].queue_free()
			views.erase(id)
	for id in Game.placed_items:
		if views.has(id) or not SPOTS.has(id):
			continue
		var v := make_view(id)
		v.position = SPOTS[id]
		v.size = v.custom_minimum_size if v.custom_minimum_size != Vector2.ZERO else Vector2(130, 100)
		v.mouse_filter = MOUSE_FILTER_STOP
		v.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		v.tooltip_text = Game.MARKET_ITEMS[id]["name"] + " (click to put away)"
		v.gui_input.connect(_on_item_input.bind(id))
		add_child(v)
		move_child(put_away_btn, -1)
		views[id] = v
	if not Game.placed_items.has(_btn_item):
		put_away_btn.visible = false


func _on_item_input(event: InputEvent, item_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		show_put_away(item_id)


func show_put_away(item_id: String) -> void:
	_btn_item = item_id
	var v: Control = views[item_id]
	put_away_btn.visible = true
	put_away_btn.reset_size()
	put_away_btn.position = v.position + Vector2((v.size.x - put_away_btn.size.x) / 2, -34)
	_btn_time = 3.0


func _on_put_away() -> void:
	Game.put_away_item(_btn_item)
	put_away_btn.visible = false
