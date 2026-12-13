## Flow Studio: build data pipelines by dragging blocks onto a canvas and connecting them.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Company = preload("res://scripts/company.gd")
const FlowCanvas = preload("res://scripts/apps/flow_canvas.gd")

var canvas: Control
var palette: Control
var bottom_bar: Control
var label_option: OptionButton
var deploy_btn: Button
var _selected_label: Label
var _status: Label


## A palette entry you can drag onto the canvas (or click to add).
class PaletteBlock extends Button:
	var block_type := ""
	var _press_pos = null

	func _gui_input(event: InputEvent) -> void:
		# Start the drag ourselves once the mouse moves a few pixels with the button held.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_press_pos = event.position if event.pressed else null
		elif event is InputEventMouseMotion and _press_pos != null:
			if event.position.distance_to(_press_pos) > 6.0:
				_press_pos = null
				force_drag({"flow_block": block_type}, _make_preview())

	func _get_drag_data(_at: Vector2):
		set_drag_preview(_make_preview())
		return {"flow_block": block_type}

	func _make_preview() -> Control:
		var preview := Label.new()
		preview.text = "  " + text + "  "
		preview.add_theme_color_override("font_color", Color.WHITE)
		var sb := StyleBoxFlat.new()
		sb.bg_color = (get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		sb.set_corner_radius_all(6)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		preview.add_theme_stylebox_override("normal", sb)
		return preview


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.ORANGE, 0, Color.TRANSPARENT, 0, 6))
	header.add_child(UI.label("Flow Studio  ·  Data pipelines from our clients to our teams", 16, Color.WHITE))
	root.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)

	palette = _build_palette()
	body.add_child(palette)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 0)
	body.add_child(right)

	canvas = FlowCanvas.new()
	canvas.size_flags_vertical = SIZE_EXPAND_FILL
	canvas.selection_changed.connect(_on_selection_changed)
	right.add_child(canvas)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.box(UI.CARD, 0, UI.BORDER, 0, 5))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	bar.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_selected_label = UI.label("No block selected", 13, UI.TEXT_MUTED)
	_selected_label.custom_minimum_size = Vector2(130, 0)
	row.add_child(_selected_label)
	label_option = OptionButton.new()
	label_option.size_flags_horizontal = SIZE_EXPAND_FILL
	label_option.disabled = true
	label_option.item_selected.connect(_on_label_picked)
	row.add_child(label_option)
	var del := UI.button("Delete", true)
	del.tooltip_text = "Delete the selected block or connection (Delete key)"
	del.pressed.connect(func(): canvas.delete_selected())
	row.add_child(del)
	var clear := UI.button("Clear", true)
	clear.pressed.connect(func():
		canvas.clear_all()
		_status.text = "")
	row.add_child(clear)
	deploy_btn = UI.button("Deploy flow")
	deploy_btn.pressed.connect(_on_deploy)
	row.add_child(deploy_btn)
	v.add_child(row)
	_status = UI.label("Wrong connection? Click the wire, then its red × (or press Delete).", 12, UI.TEXT_MUTED)
	v.add_child(_status)
	right.add_child(bar)
	bottom_bar = bar


func _build_palette() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color("#f1f3f4"), 0, UI.BORDER, 0, 6))
	panel.custom_minimum_size = Vector2(150, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	var group := ""
	for type in Company.FLOW_BLOCKS:
		var info: Dictionary = Company.FLOW_BLOCKS[type]
		if info["group"] != group:
			group = info["group"]
			list.add_child(UI.label(group.to_upper(), 11, UI.TEXT_MUTED))
		var b := PaletteBlock.new()
		b.block_type = type
		b.text = info["name"]
		b.tooltip_text = info["tip"] + "\nDrag onto the canvas, or click to add."
		b.focus_mode = FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_default_cursor_shape = CURSOR_DRAG
		var color: Color = Company.FLOW_GROUP_COLORS[group]
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_stylebox_override("normal", UI.box(color, 5, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("hover", UI.box(color.lightened(0.15), 5, Color.TRANSPARENT, 0, 3))
		b.add_theme_stylebox_override("pressed", UI.box(color.darkened(0.15), 5, Color.TRANSPARENT, 0, 3))
		b.pressed.connect(func(): add_block_at_free_spot(type))
		list.add_child(b)
	return panel


## Clicking a palette block adds it: to the right of the selected block (and connected to it),
## or at the next free spot. Drag and drop also works.
func add_block_at_free_spot(type: String) -> Dictionary:
	var pos: Vector2
	if canvas.selected != null:
		pos = canvas.selected["pos"] + Vector2(175, 0)
		if pos.x + canvas.NODE_SIZE.x > maxf(canvas.size.x, 600.0) - 10:
			pos = Vector2(20, canvas.selected["pos"].y + 75)
	else:
		var i: int = canvas.nodes.size()
		pos = Vector2(20 + (i % 3) * 175, 20 + (i / 3 % 5) * 75)
	return canvas.add_block(type, pos)


func _on_selection_changed(n) -> void:
	label_option.clear()
	if n == null:
		_selected_label.text = "No block selected"
		label_option.disabled = true
		label_option.add_item("click a block")
		return
	var info: Dictionary = Company.FLOW_BLOCKS[n["type"]]
	_selected_label.text = "Selected: " + info["name"]
	var options := Company.flow_label_options(n["type"])
	label_option.disabled = options.is_empty()
	if options.is_empty():
		label_option.add_item(info["tip"])
		return
	label_option.add_item("Choose a %s..." % info["label"])
	for o in options:
		label_option.add_item(o)
	label_option.select(maxi(0, options.find(n["label"]) + 1))
	label_option.tooltip_text = info["tip"]


func _on_label_picked(index: int) -> void:
	if canvas.selected != null and index > 0:
		canvas.set_label(canvas.selected, label_option.get_item_text(index))


func _on_deploy() -> void:
	var err := Game.deploy_flow(canvas.nodes, canvas.edges)
	if err.is_empty():
		_status.add_theme_color_override("font_color", UI.GREEN)
		_status.text = "Flow deployed. Go back to Helpdesk and reply to the customer."
	else:
		_status.add_theme_color_override("font_color", UI.RED)
		_status.text = err
