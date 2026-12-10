## Helpdesk app: ticket queue on the left, selected ticket on the right.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Ticket = preload("res://scripts/ticket.gd")

## Asks the screen to switch app: "admin" or "charts".
signal open_app_requested(app_name: String)

var _list: ItemList
var _empty_label: Label
var _detail: VBoxContainer
var _subject: Label
var _meta: Label
var _badge: Label
var _conversation: RichTextLabel
var _hint: Label
var auto_reply_btn: Button
var open_tool_btn: Button
var mid_btn: Button
var reply_btn: Button
var rules_box: Control
var _shown: Array = []  # Tickets in list order.
var _selected = null


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# App header bar.
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.BLUE, 0, Color.TRANSPARENT, 0, 6))
	var hrow := HBoxContainer.new()
	var title := UI.label("Helpdesk  ·  Customer tickets", 16, Color.WHITE)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	hrow.add_child(title)
	var rules_btn := UI.button("? Rating rules", true)
	rules_btn.add_theme_font_size_override("font_size", 12)
	rules_btn.pressed.connect(func(): rules_box.visible = true)
	hrow.add_child(rules_btn)
	header.add_child(hrow)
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
	_badge = UI.label("", 15)
	top.add_child(_badge)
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

	_hint = UI.label("", 12, UI.TEXT_MUTED)
	_detail.add_child(_hint)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	auto_reply_btn = UI.button("Send auto-reply")
	auto_reply_btn.pressed.connect(func(): Game.send_auto_reply(_selected))
	buttons.add_child(auto_reply_btn)
	open_tool_btn = UI.button("Open app", true)
	open_tool_btn.pressed.connect(func(): open_app_requested.emit("charts" if _selected.kind == "chart" else "admin"))
	buttons.add_child(open_tool_btn)
	mid_btn = UI.button("Ask Mid to review", true)
	mid_btn.pressed.connect(func(): Game.request_mid_review(_selected))
	buttons.add_child(mid_btn)
	reply_btn = UI.button("Reply to customer")
	reply_btn.pressed.connect(func(): Game.reply_to_customer(_selected))
	buttons.add_child(reply_btn)
	_detail.add_child(buttons)

	_build_rules_box()

	Game.ticket_added.connect(func(_t): _rebuild_list())
	Game.ticket_changed.connect(func(_t): _rebuild_list())
	_rebuild_list()


func _build_rules_box() -> void:
	rules_box = ColorRect.new()
	rules_box.color = Color(0, 0, 0, 0.45)
	rules_box.set_anchors_preset(PRESET_FULL_RECT)
	add_child(rules_box)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	rules_box.add_child(center)
	var card := UI.card()
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(UI.label("Welcome to the Helpdesk, Junior!", 18))
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.add_theme_font_size_override("normal_font_size", 14)
	text.add_theme_font_size_override("bold_font_size", 14)
	var a: Dictionary = Game.SCORING["account"]
	var c: Dictionary = Game.SCORING["chart"]
	text.text = (
		"Open a ticket and press [b]Send auto-reply[/b]. Your solve time starts then.\n\n"
		+ "[b]Account request[/b] (Workspace Admin)\n"
		+ "  ★★★★★  under %d seconds\n  ★★★★☆  under %d seconds\n  slower: the customer decides (1 to 3 stars)\n  %d XP per star\n\n"
		+ "[b]Chart request[/b] (Charts)\n"
		+ "  ★★★★★  under %d seconds\n  ★★★★☆  under %d seconds\n  slower: the customer decides (1 to 3 stars)\n  %d XP per star\n\n"
		+ "[b]Ask Mid to review[/b]: safe. If it's right, Farid sends it and you get the normal XP. If not, he tells you what to fix.\n"
		+ "[b]Reply to customer[/b] yourself: risky. Right = [b]%sx XP[/b]. Wrong = the ticket fails and you lose %sx XP.\n\n"
		+ "You also earn %s for every minute you play. Spend it in the [b]Market[/b]."
	) % [a["five"], a["four"], a["xp_per_star"], c["five"], c["four"], c["xp_per_star"],
		Game.DIRECT_REPLY_MULTIPLIER, Game.DIRECT_REPLY_MULTIPLIER, Game.format_money(Game.CENTS_PER_MINUTE)]
	v.add_child(text)
	var ok := UI.button("Got it")
	ok.size_flags_horizontal = SIZE_SHRINK_END
	ok.pressed.connect(func(): rules_box.visible = false)
	v.add_child(ok)


func select_ticket(t) -> void:
	_selected = t
	if t != null:
		Game.mark_opened(t)
	_rebuild_list()


func _rebuild_list() -> void:
	# Open tickets first (oldest on top), then finished ones (newest first).
	var open: Array = []
	var closed: Array = []
	for t in Game.tickets:
		if t.is_open():
			open.append(t)
		else:
			closed.append(t)
	closed.reverse()
	_shown = open + closed

	_list.clear()
	for t in _shown:
		var line := "%s#%d  %s  ·  " % ["● " if t.status == Ticket.Status.NEW else "", t.id, t.requester()]
		if t.is_open():
			line += "Chart" if t.kind == "chart" else "Account"
		elif t.status == Ticket.Status.SOLVED:
			line += Ticket.stars_text(t.stars)
		else:
			line += t.status_text()
		var i := _list.add_item(line)
		_list.set_item_custom_fg_color(i, _status_color(t))
	var idx := _shown.find(_selected)
	if idx >= 0:
		_list.select(idx)
	_show_detail()


func _show_detail() -> void:
	var t = _selected
	_empty_label.visible = t == null
	_detail.visible = t != null
	if t == null:
		return
	_subject.text = "#%d  %s" % [t.id, t.subject()]
	_meta.text = "%s   ·   From: %s   ·   Department: %s   ·   %s" % [t.kind_name(), t.requester(), t.department, t.status_text()]
	_conversation.clear()
	for m in t.conversation:
		var who: String = m["from"]
		var color := "#1a73e8" if who == "You" else ("#e37400" if who == Game.MID_NAME else "#202124")
		_conversation.append_text("[b][color=%s]%s[/color][/b]\n" % [color, who])
		_conversation.append_text("%s\n\n" % m["text"])

	var waiting: bool = t.status == Ticket.Status.NEW or t.status == Ticket.Status.WAITING
	var working: bool = t.status == Ticket.Status.IN_PROGRESS
	auto_reply_btn.visible = waiting
	open_tool_btn.visible = working
	mid_btn.visible = working
	reply_btn.visible = working
	open_tool_btn.text = "Open Charts" if t.kind == "chart" else "Open Workspace Admin"
	_hint.visible = t.is_open()
	if waiting:
		_hint.text = "Send the auto-reply to start working on this ticket."
	elif t.kind == "chart":
		_hint.text = "Build the chart in Charts, then reply to the customer."
	else:
		_hint.text = "Create the account in Workspace Admin, then reply to the customer."

	if t.status == Ticket.Status.SOLVED:
		_badge.text = "%s   %s XP   (%s%s)" % [Ticket.stars_text(t.stars), _signed(t.xp_result), Ticket.format_time(t.elapsed), ", Mid checked" if t.reviewed else ""]
	elif t.status == Ticket.Status.FAILED:
		_badge.text = "Failed   %s XP" % _signed(t.xp_result)
	else:
		_badge.text = ""
	_badge.add_theme_color_override("font_color", _status_color(t))


func _signed(n: int) -> String:
	return "+%d" % n if n > 0 else str(n)


func _status_color(t) -> Color:
	match t.status:
		Ticket.Status.SOLVED:
			return UI.GREEN
		Ticket.Status.FAILED:
			return UI.RED
		Ticket.Status.NEW:
			return UI.BLUE
	return UI.TEXT


func _on_item_selected(index: int) -> void:
	select_ticket(_shown[index])
