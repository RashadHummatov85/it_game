## Market app: spend the money you earn by playing on desk accessories.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const DeskItems = preload("res://scripts/desk_items.gd")

var buy_buttons := {}  # item id -> Button
var _wallet: Label
var _status: Label


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(Color("#a142f4"), 0, Color.TRANSPARENT, 0, 8))
	var hrow := HBoxContainer.new()
	var title := UI.label("Market  ·  Desk accessories", 16, Color.WHITE)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	hrow.add_child(title)
	_wallet = UI.label("", 16, Color.WHITE)
	hrow.add_child(_wallet)
	header.add_child(hrow)
	root.add_child(header)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	root.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	v.add_child(UI.label("You earn %s for every minute you play. Things you buy appear on your desk (click them there to put them away)." % Game.format_money(Game.CENTS_PER_MINUTE), 13, UI.TEXT_MUTED))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for item_id in Game.MARKET_ITEMS:
		grid.add_child(_item_card(item_id))

	_status = UI.label("", 13)
	v.add_child(_status)

	Game.money_changed.connect(func(_c): _refresh())
	Game.items_changed.connect(_refresh)
	_refresh()


func _item_card(item_id: String) -> Control:
	var item: Dictionary = Game.MARKET_ITEMS[item_id]
	var card := UI.card()
	card.custom_minimum_size = Vector2(200, 0)
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	# The picture is the same drawing that goes on the desk, on a little wooden shelf.
	var pic_bg := PanelContainer.new()
	pic_bg.add_theme_stylebox_override("panel", UI.box(Color("#8a5d36"), 6, Color.TRANSPARENT, 0, 2))
	pic_bg.custom_minimum_size = Vector2(0, 104)
	var pic := DeskItems.make_view(item_id)
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	# Shrink big pictures (shelf, poster) so every card's picture fits the same box.
	var base: Vector2 = pic.custom_minimum_size if pic.custom_minimum_size != Vector2.ZERO else pic.BASE_SIZE
	pic.art_scale = minf(1.0, minf(170.0 / base.x, 96.0 / base.y))
	pic.custom_minimum_size = base * pic.art_scale
	pic.size_flags_horizontal = SIZE_SHRINK_CENTER
	pic.size_flags_vertical = SIZE_SHRINK_CENTER
	pic_bg.add_child(pic)
	v.add_child(pic_bg)
	v.add_child(UI.label(item["name"], 16))
	var d := UI.label(item["description"], 12, UI.TEXT_MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(170, 34)
	v.add_child(d)
	var b := UI.button("")
	b.pressed.connect(func(): _on_item_button(item_id))
	v.add_child(b)
	buy_buttons[item_id] = b
	return card


func _on_item_button(item_id: String) -> void:
	if not Game.owned_items.has(item_id):
		_buy(item_id)
	elif Game.placed_items.has(item_id):
		Game.put_away_item(item_id)
		_status.text = ""
	else:
		Game.place_item(item_id)
		_status.text = ""


func _buy(item_id: String) -> void:
	var err := Game.buy_item(item_id)
	if err.is_empty():
		_status.add_theme_color_override("font_color", UI.GREEN)
		_status.text = "Bought %s! Look at your desk." % Game.MARKET_ITEMS[item_id]["name"]
	else:
		_status.add_theme_color_override("font_color", UI.RED)
		_status.text = err


func _refresh() -> void:
	_wallet.text = "Wallet: " + Game.format_money(Game.money_cents)
	for item_id in buy_buttons:
		var b: Button = buy_buttons[item_id]
		b.disabled = false
		if Game.placed_items.has(item_id):
			b.text = "Owned  ·  Put away"
		elif Game.owned_items.has(item_id):
			b.text = "Owned  ·  Place on desk"
		else:
			b.text = "Buy for " + Game.format_money(Game.MARKET_ITEMS[item_id]["price"])
