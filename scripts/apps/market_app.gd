## Market app: spend the money you earn on desk accessories and music albums.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const DeskItems = preload("res://scripts/desk_items.gd")
const AlbumArt = preload("res://scripts/ui/album_art.gd")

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
	var title := UI.label("Market  ·  Desk accessories and music", 16, Color.WHITE)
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
	var how := UI.label("You earn %s for every star a customer gives you, plus %s for every minute you play." % [
		Game.format_money(Game.CENTS_PER_STAR), Game.format_money(Game.CENTS_PER_MINUTE)], 13, UI.TEXT_MUTED)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(how)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	list.add_child(UI.label("Music albums", 17))
	list.add_child(UI.label("Your first album unlocks the music player: click ^ on the taskbar to play it.", 12, UI.TEXT_MUTED))
	var albums := _grid()
	list.add_child(albums)
	for album_id in Game.ALBUMS:
		albums.add_child(_album_card(album_id))
	for section in [["", "Desk accessories", "They appear on your desk. Click one there to put it away."],
			["desk", "Desks", "Change the whole table. Put it away to get the old wooden desk back."],
			["keyboard", "Keyboards", "Only one keyboard on the desk at a time: placing one puts the other away."],
			["mouse", "Mice", "Only one mouse at a time, too."],
			["monitor", "Monitor add-ons", "They clip onto your monitor's frame."]]:
		list.add_child(UI.label(section[1], 17))
		list.add_child(UI.label(section[2], 12, UI.TEXT_MUTED))
		var grid := _grid()
		list.add_child(grid)
		for item_id in Game.MARKET_ITEMS:
			if Game.MARKET_ITEMS[item_id].get("group", "") == section[0]:
				grid.add_child(_item_card(item_id))

	_status = UI.label("", 13)
	v.add_child(_status)

	Game.money_changed.connect(func(_c): _refresh())
	Game.items_changed.connect(_refresh)
	Music.settings_changed.connect(_refresh)
	Music.track_changed.connect(_refresh)
	_refresh()


func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	return grid


func _album_card(album_id: String) -> Control:
	var a: Dictionary = Game.ALBUMS[album_id]
	var card := UI.card()
	card.custom_minimum_size = Vector2(200, 0)
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var pic_bg := PanelContainer.new()
	pic_bg.add_theme_stylebox_override("panel", UI.box(Color("#202124"), 6, Color.TRANSPARENT, 0, 4))
	pic_bg.custom_minimum_size = Vector2(0, 104)
	var art := AlbumArt.new()
	art.album_id = album_id
	art.custom_minimum_size = Vector2(96, 96)
	art.size_flags_horizontal = SIZE_SHRINK_CENTER
	art.size_flags_vertical = SIZE_SHRINK_CENTER
	art.mouse_filter = MOUSE_FILTER_IGNORE
	pic_bg.add_child(art)
	v.add_child(pic_bg)
	v.add_child(UI.label("%s  ·  %s" % [a["name"], a["genre"]], 16))
	var d := UI.label("%s %d songs by %s." % [a["description"], a["tracks"].size(), a["artist"].replace("Various artists", "5 different bands")], 12, UI.TEXT_MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(170, 34)
	v.add_child(d)
	var b := UI.button("")
	b.pressed.connect(func(): _on_album_button(album_id))
	v.add_child(b)
	buy_buttons[album_id] = b
	return card


func _on_album_button(album_id: String) -> void:
	if not Game.owned_items.has(album_id):
		var first := not Music.has_music()
		_buy(album_id)
		if first and Game.owned_items.has(album_id):
			_status.text = "Bought %s! Your music player is ready: click ^ on the taskbar." % Game.ALBUMS[album_id]["name"]
	elif Music.album_id == album_id and Music.is_playing():
		Music.pause()
	elif Music.album_id != album_id:
		Music.play_album(album_id)
	else:
		Music.play()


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
		if Game.MARKET_ITEMS.has(item_id):
			_status.text = "Bought %s! Look at your desk." % Game.MARKET_ITEMS[item_id]["name"]
		else:
			_status.text = "Bought %s! Play it from the music player (^ on the taskbar)." % Game.ALBUMS[item_id]["name"]
	else:
		_status.add_theme_color_override("font_color", UI.RED)
		_status.text = err


func _refresh() -> void:
	_wallet.text = "Wallet: " + Game.format_money(Game.money_cents)
	for item_id in buy_buttons:
		var b: Button = buy_buttons[item_id]
		b.disabled = false
		if Game.ALBUMS.has(item_id):
			if not Game.owned_items.has(item_id):
				b.text = "Buy for " + Game.format_money(Game.price_of(item_id))
			elif Music.album_id == item_id and Music.is_playing():
				b.text = "Playing  ·  Pause"
			else:
				b.text = "Owned  ·  Play"
		elif Game.placed_items.has(item_id):
			b.text = "Owned  ·  Put away"
		elif Game.owned_items.has(item_id):
			b.text = "Owned  ·  Place on desk"
		else:
			b.text = "Buy for " + Game.format_money(Game.price_of(item_id))
