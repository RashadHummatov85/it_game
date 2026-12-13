## Flow Studio: move data from a client to one of our teams in 3 simple steps.
##   1. Get data from (a blue block + a client)
##   2. Do something  (an orange block)
##   3. Send to       (a green block + a department)
## Click a block (or drag it) to put it in its step, pick the names, then press Deploy.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Company = preload("res://scripts/company.gd")

var palette: Control        # The block buttons at the bottom.
var recipe: Control         # The three step cards.
var client_option: OptionButton
var dept_option: OptionButton
var deploy_btn: Button
var chosen := {"source": "", "action": "", "dest": ""}

var _slot_name := {}   # slot -> Label showing the chosen block
var _slot_card := {}   # slot -> PanelContainer
var _status: Label


## A block button: click it to put it in its step, or drag it onto the step.
class BlockChip extends Button:
	var block_type := ""
	var _press_pos = null

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_press_pos = event.position if event.pressed else null
		elif event is InputEventMouseMotion and _press_pos != null:
			if event.position.distance_to(_press_pos) > 6.0:
				_press_pos = null
				var preview := Label.new()
				preview.text = "  " + text + "  "
				preview.add_theme_color_override("font_color", Color.WHITE)
				preview.add_theme_stylebox_override("normal", get_theme_stylebox("normal"))
				force_drag({"flow_block": block_type}, preview)


## A step card that accepts dropped blocks of its own kind.
class SlotCard extends PanelContainer:
	var slot := ""
	var on_drop: Callable

	func _can_drop_data(_at: Vector2, data) -> bool:
		return data is Dictionary and data.has("flow_block") and Company.FLOW_BLOCKS[data["flow_block"]]["slot"] == slot

	func _drop_data(_at: Vector2, data) -> void:
		on_drop.call(data["flow_block"])


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.ORANGE, 0, Color.TRANSPARENT, 0, 6))
	header.add_child(UI.label("Flow Studio  ·  Move data from a client to our team in 3 steps", 16, Color.WHITE))
	root.add_child(header)

	var body := VBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	pad.add_child(body)
	# The steps scroll if the window is small; the Deploy bar below always stays visible.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(pad)
	root.add_child(scroll)

	body.add_child(UI.label("Copy the 3 steps from the ticket: click a block to put it in its step.", 13, UI.TEXT_MUTED))
	recipe = _build_recipe()
	body.add_child(recipe)
	palette = _build_palette()
	body.add_child(palette)

	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override("panel", UI.box(UI.CARD, 0, UI.BORDER, 0, 8))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar_panel.add_child(bar)
	_status = UI.label("", 13, UI.TEXT_MUTED)
	_status.size_flags_horizontal = SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(300, 0)  # Keeps the wrapped text from growing tall before layout.
	bar.add_child(_status)
	var clear := UI.button("Clear", true)
	clear.pressed.connect(clear_all)
	bar.add_child(clear)
	deploy_btn = UI.button("Deploy flow")
	deploy_btn.pressed.connect(_on_deploy)
	bar.add_child(deploy_btn)
	root.add_child(bar_panel)
	_refresh()


func _build_recipe() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in Company.FLOW_SLOTS.size():
		var slot: String = Company.FLOW_SLOTS[i]
		if i > 0:
			var arrow := UI.label("➜", 26, UI.TEXT_MUTED)
			arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(arrow)
		var card := SlotCard.new()
		card.slot = slot
		card.on_drop = pick_block
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 118)
		_slot_card[slot] = card
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		v.mouse_filter = MOUSE_FILTER_PASS
		card.add_child(v)
		var top := HBoxContainer.new()
		top.mouse_filter = MOUSE_FILTER_PASS
		var title := UI.label(Company.FLOW_SLOT_TITLES[slot], 14, Company.FLOW_SLOT_COLORS[slot])
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		top.add_child(title)
		var x := UI.button("×", true)
		x.tooltip_text = "Empty this step"
		x.focus_mode = FOCUS_NONE
		x.pressed.connect(func(): clear_slot(slot))
		top.add_child(x)
		v.add_child(top)
		var name_label := UI.label("", 17, UI.TEXT)
		_slot_name[slot] = name_label
		v.add_child(name_label)
		if slot == "source":
			client_option = _make_option("Choose the client...", Company.CLIENTS)
			v.add_child(client_option)
		elif slot == "dest":
			dept_option = _make_option("Choose the department...", Company.department_list())
			v.add_child(dept_option)
		row.add_child(card)
	return row


func _make_option(first: String, items: Array) -> OptionButton:
	var o := OptionButton.new()
	o.add_item(first)
	for it in items:
		o.add_item(it)
	o.item_selected.connect(func(_i): _status.text = "")
	return o


func _build_palette() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for slot in Company.FLOW_SLOTS:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", UI.box(Color("#f1f3f4"), 6, UI.BORDER, 1, 6))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		panel.add_child(col)
		var color: Color = Company.FLOW_SLOT_COLORS[slot]
		col.add_child(UI.label(Company.FLOW_SLOT_TITLES[slot].substr(3).to_upper(), 11, UI.TEXT_MUTED))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		col.add_child(grid)
		for type in Company.flow_blocks_for(slot):
			var b := BlockChip.new()
			b.block_type = type
			b.text = Company.FLOW_BLOCKS[type]["name"]
			b.tooltip_text = Company.FLOW_BLOCKS[type]["tip"]
			b.focus_mode = FOCUS_NONE
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.add_theme_color_override("font_pressed_color", Color.WHITE)
			b.add_theme_stylebox_override("normal", UI.box(color, 5, Color.TRANSPARENT, 0, 5))
			b.add_theme_stylebox_override("hover", UI.box(color.lightened(0.15), 5, Color.TRANSPARENT, 0, 5))
			b.add_theme_stylebox_override("pressed", UI.box(color.darkened(0.15), 5, Color.TRANSPARENT, 0, 5))
			b.pressed.connect(func(): pick_block(type))
			grid.add_child(b)
		row.add_child(panel)
	return row


## Puts a block in its step (replacing what was there).
func pick_block(type: String) -> void:
	chosen[Company.FLOW_BLOCKS[type]["slot"]] = type
	_status.text = ""
	_refresh()


func clear_slot(slot: String) -> void:
	chosen[slot] = ""
	if slot == "source":
		client_option.select(0)
	elif slot == "dest":
		dept_option.select(0)
	_refresh()


func clear_all() -> void:
	for slot in Company.FLOW_SLOTS:
		clear_slot(slot)
	_status.text = ""


## Picks a client / department by name (used by tests too).
func set_client(client_name: String) -> void:
	client_option.select(Company.CLIENTS.find(client_name) + 1)


func set_department(dept: String) -> void:
	dept_option.select(Company.department_list().find(dept) + 1)


func _picked(o: OptionButton) -> String:
	return "" if o.selected <= 0 else o.get_item_text(o.selected)


func _refresh() -> void:
	for slot in Company.FLOW_SLOTS:
		var type: String = chosen[slot]
		var color: Color = Company.FLOW_SLOT_COLORS[slot]
		var label: Label = _slot_name[slot]
		if type == "":
			label.text = "Empty: click a block below"
			label.add_theme_color_override("font_color", UI.TEXT_MUTED)
			_slot_card[slot].add_theme_stylebox_override("panel", UI.box(Color.WHITE, 8, color.lightened(0.5), 2, 10))
		else:
			label.text = Company.FLOW_BLOCKS[type]["name"]
			label.add_theme_color_override("font_color", color.darkened(0.2))
			_slot_card[slot].add_theme_stylebox_override("panel", UI.box(color.lightened(0.88), 8, color, 2, 10))


func _on_deploy() -> void:
	var err := Game.deploy_flow(chosen["source"], _picked(client_option), chosen["action"], chosen["dest"], _picked(dept_option))
	if err.is_empty():
		_status.add_theme_color_override("font_color", UI.GREEN)
		_status.text = "Flow deployed. Go back to Helpdesk and reply to the customer."
	else:
		_status.add_theme_color_override("font_color", UI.RED)
		_status.text = err
