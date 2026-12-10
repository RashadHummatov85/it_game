## Helpdesk app: ticket queue on the left, selected ticket on the right.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Ticket = preload("res://scripts/ticket.gd")

signal open_admin_requested

var _list: ItemList
var _empty_label: Label
var _detail: VBoxContainer
var _subject: Label
var _meta: Label
var _timer: Label
var _conversation: RichTextLabel
var _resolve_btn: Button
var _admin_btn: Button
var _hint: Label
var _shown: Array = []  # Tickets in list order.
var _selected = null
var _refresh_acc := 0.0


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# App header bar.
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.BLUE, 0, Color.TRANSPARENT, 0, 8))
	header.add_child(UI.label("Helpdesk  ·  Customer tickets", 16, Color.WHITE))
	root.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	var margin := MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.add_child(body)
	root.add_child(margin)

	# Left: queue.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(270, 0)
	left.add_child(UI.label("Queue", 15, UI.TEXT_MUTED))
	_list = ItemList.new()
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_item_selected)
	left.add_child(_list)
	body.add_child(left)

	# Right: ticket detail.
	var card := UI.card()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(card)

	_empty_label = UI.label("No tickets yet.\nWaiting for customers to write in...", 15, UI.TEXT_MUTED)
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(_empty_label)

	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	card.add_child(_detail)

	var top := HBoxContainer.new()
	_subject = UI.label("", 17)
	_subject.size_flags_horizontal = SIZE_EXPAND_FILL
	_subject.clip_text = true
	top.add_child(_subject)
	_timer = UI.label("", 17)
	top.add_child(_timer)
	_detail.add_child(top)

	_meta = UI.label("", 13, UI.TEXT_MUTED)
	_detail.add_child(_meta)
	_detail.add_child(HSeparator.new())

	_conversation = RichTextLabel.new()
	_conversation.bbcode_enabled = true
	_conversation.size_flags_vertical = SIZE_EXPAND_FILL
	_conversation.scroll_following = true
	_conversation.add_theme_font_size_override("normal_font_size", 14)
	_conversation.add_theme_font_size_override("bold_font_size", 14)
	_detail.add_child(_conversation)

	_hint = UI.label("Create the account in Workspace Admin, then press Resolve.", 12, UI.TEXT_MUTED)
	_detail.add_child(_hint)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	_admin_btn = UI.button("Open Workspace Admin", true)
	_admin_btn.pressed.connect(func(): open_admin_requested.emit())
	buttons.add_child(_admin_btn)
	_resolve_btn = UI.button("Resolve ticket")
	_resolve_btn.pressed.connect(_on_resolve)
	buttons.add_child(_resolve_btn)
	_detail.add_child(buttons)

	Game.ticket_added.connect(func(_t): _rebuild_list())
	Game.ticket_changed.connect(func(_t): _rebuild_list())
	_rebuild_list()


func _process(delta: float) -> void:
	_refresh_acc -= delta
	if _refresh_acc <= 0.0:
		_refresh_acc = 0.25
		_update_list_texts()
		_update_timer()


func select_ticket(t) -> void:
	_selected = t
	if t != null:
		t.unread = false
	_rebuild_list()


func _rebuild_list() -> void:
	# Open tickets first (most urgent on top), then finished ones (newest first).
	var open: Array = []
	var closed: Array = []
	for t in Game.tickets:
		if t.is_open():
			open.append(t)
		else:
			closed.append(t)
	open.sort_custom(func(a, b): return a.time_left < b.time_left)
	closed.reverse()
	_shown = open + closed
	if _selected == null and not open.is_empty():
		_selected = open[0]
		_selected.unread = false

	_list.clear()
	for t in _shown:
		_list.add_item("")
	_update_list_texts()
	var idx := _shown.find(_selected)
	if idx >= 0:
		_list.select(idx)
	_show_detail()


func _update_list_texts() -> void:
	for i in _shown.size():
		var t = _shown[i]
		var line := "%s#%d  %s  ·  " % ["● " if t.unread else "", t.id, t.requester()]
		line += Ticket.format_time(t.time_left) if t.is_open() else t.status_text()
		_list.set_item_text(i, line)
		_list.set_item_custom_fg_color(i, _status_color(t))


func _show_detail() -> void:
	var t = _selected
	_empty_label.visible = t == null
	_detail.visible = t != null
	if t == null:
		return
	_subject.text = "#%d  %s" % [t.id, t.subject()]
	_meta.text = "From: %s   ·   Department: %s   ·   Status: %s" % [t.requester(), t.department, t.status_text()]
	_conversation.clear()
	for m in t.conversation:
		var who: String = m["from"]
		var color := "#1a73e8" if who == "You" else "#202124"
		_conversation.append_text("[b][color=%s]%s[/color][/b]\n" % [color, who])
		_conversation.append_text("%s\n\n" % m["text"])
	_resolve_btn.disabled = not t.is_open()
	_hint.visible = t.is_open()
	_update_timer()


func _update_timer() -> void:
	if _selected == null:
		return
	var t = _selected
	if t.is_open():
		_timer.text = "⏱ " + Ticket.format_time(t.time_left)
		_timer.add_theme_color_override("font_color", UI.RED if t.time_left < 30.0 else UI.TEXT)
	else:
		_timer.text = t.status_text()
		_timer.add_theme_color_override("font_color", _status_color(t))


func _status_color(t) -> Color:
	match t.status:
		Ticket.Status.SOLVED:
			return UI.GREEN
		Ticket.Status.FAILED:
			return UI.RED
		Ticket.Status.EXPIRED:
			return UI.ORANGE
	return UI.RED if t.time_left < 30.0 else UI.TEXT


func _on_item_selected(index: int) -> void:
	select_ticket(_shown[index])


func _on_resolve() -> void:
	if _selected != null:
		Game.resolve_ticket(_selected)
