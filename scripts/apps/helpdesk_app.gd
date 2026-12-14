## Helpdesk app: ticket queue on the left, selected ticket on the right.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Ticket = preload("res://scripts/ticket.gd")

## Asks the screen to switch app: "admin" or "charts".
signal open_app_requested(app_name: String)
## The player opened a ticket (used to show first-time help).
signal ticket_opened(ticket)

var _rows: VBoxContainer
var _row_widgets := []  # [{ "ticket", "button", "auto" }]
var _refresh_acc := 0.0
var _empty_label: Label
var _detail: VBoxContainer
var _subject: Label
var _meta: Label
var _badge: Label
var _conversation: RichTextLabel
var _hint: Label
var open_tool_btn: Button
var mid_btn: Button
var bait_btn: Button  # Phishing tickets: "Buy now with one click" and friends. Don't!
var report_btn: Button  # Account requests: report a fake (not from HR) request.
var reply_btn: Button
var rules_box: Control
var _selected = null
var shift_label: Label
var shift_btn: Button
var _shown_key := ""
var _shown_ticket = null
var _shown_count := 0


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# App header bar.
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.BLUE, 0, Color.TRANSPARENT, 0, 6))
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	var title := UI.label("Helpdesk", 16, Color.WHITE)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	hrow.add_child(title)
	_build_shift_controls(hrow)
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
	left.custom_minimum_size = Vector2(230, 0)
	left.add_child(UI.label("Queue", 15, UI.TEXT_MUTED))
	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", UI.box(UI.CARD, 4, UI.BORDER, 1, 4))
	list_panel.size_flags_vertical = SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 2)
	scroll.add_child(_rows)
	left.add_child(list_panel)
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
	_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_meta)
	_detail.add_child(HSeparator.new())

	_conversation = RichTextLabel.new()
	_conversation.bbcode_enabled = true
	_conversation.size_flags_vertical = SIZE_EXPAND_FILL
	_conversation.add_theme_font_size_override("normal_font_size", 14)
	_conversation.add_theme_font_size_override("bold_font_size", 14)
	# Like a real app: drag over text with the mouse to select it, then Ctrl+C (or right-click > Copy).
	_conversation.selection_enabled = true
	_conversation.focus_mode = FOCUS_CLICK
	_conversation.context_menu_enabled = true
	_detail.add_child(_conversation)

	_hint = UI.label("", 12, UI.TEXT_MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_hint)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	open_tool_btn = UI.button("Open app", true)
	open_tool_btn.pressed.connect(func(): open_app_requested.emit({"chart": "charts", "flow": "flows"}.get(_selected.kind, "admin")))
	buttons.add_child(open_tool_btn)
	# Phishing tickets: their own tempting button. Pressing it is a security incident.
	bait_btn = UI.button("")
	bait_btn.pressed.connect(func(): Game.click_phish_ticket(_selected))
	buttons.add_child(bait_btn)
	report_btn = UI.button("⚠ Report fake", true)
	report_btn.tooltip_text = "Real account requests come from HR (hr@nimbus-corp.com).\nAnything else is fake: report it instead of creating the account."
	report_btn.pressed.connect(func(): Game.report_suspicious(_selected))
	buttons.add_child(report_btn)
	mid_btn = UI.button("Ask Mid", true)
	mid_btn.tooltip_text = "Ask Farid (Mid) to check it first. Safe, normal XP."
	mid_btn.pressed.connect(func(): Game.request_mid_review(_selected))
	buttons.add_child(mid_btn)
	reply_btn = UI.button("Reply to customer")
	reply_btn.pressed.connect(func(): Game.reply_to_customer(_selected))
	buttons.add_child(reply_btn)
	_detail.add_child(buttons)

	_build_rules_box()

	Game.ticket_added.connect(func(_t): _rebuild_list())
	Game.ticket_changed.connect(func(_t): _rebuild_list())
	Game.shift_changed.connect(_refresh_shift)
	_rebuild_list()
	_refresh_shift()


func _build_shift_controls(row: HBoxContainer) -> void:
	shift_label = UI.label("", 13, Color.WHITE)
	shift_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(shift_label)
	shift_btn = UI.button("")
	shift_btn.add_theme_font_size_override("font_size", 12)
	shift_btn.size_flags_vertical = SIZE_SHRINK_CENTER
	shift_btn.pressed.connect(func():
		if Game.on_shift():
			Game.take_break()
		else:
			Game.start_shift())
	row.add_child(shift_btn)


func _refresh_shift() -> void:
	if shift_btn == null:
		return
	match Game.shift:
		Game.Shift.OFF:
			shift_label.text = "Off shift"
			shift_btn.text = "▶ Start shift"
			_style_btn(UI.GREEN)
		Game.Shift.BREAK:
			shift_label.text = "☕ On a break"
			shift_btn.text = "▶ Back to work"
			_style_btn(UI.GREEN)
		_:
			shift_label.text = "● On shift  %s" % Ticket.format_time(Game.shift_time)
			shift_btn.text = "☕ Break"
			_style_btn(UI.ORANGE)
	_empty_label.text = "No tickets yet.\nWaiting for customers to write in..." if Game.on_shift() \
		else "Your shift hasn't started.\nLook around first if you like (Market, desk...).\nWhen you're ready, press  ▶ Start shift  at the top." if Game.shift == Game.Shift.OFF \
		else "☕  You're on a break.\nNo new tickets come in and ticket clocks are paused.\nPress  ▶ Back to work  when you're ready."


func _style_btn(color: Color) -> void:
	shift_btn.add_theme_stylebox_override("normal", UI.box(color, 4, Color.TRANSPARENT, 0, 6))
	shift_btn.add_theme_stylebox_override("hover", UI.box(color.darkened(0.15), 4, Color.TRANSPARENT, 0, 6))
	shift_btn.add_theme_stylebox_override("pressed", UI.box(color.darkened(0.25), 4, Color.TRANSPARENT, 0, 6))


func _build_rules_box() -> void:
	# Full-window overlay in front of the desk (main.gd moves it out of the monitor),
	# with a readable panel: the rules scroll and the OK button always stays visible.
	rules_box = ColorRect.new()
	rules_box.color = Color(0, 0, 0, 0.6)
	rules_box.theme = UI.make_screen_theme()
	rules_box.set_anchors_preset(PRESET_FULL_RECT)
	add_child(rules_box)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 250)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	rules_box.add_child(margin)
	var card := UI.card()
	margin.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var title_row := HBoxContainer.new()
	var title := UI.label("Welcome to the Helpdesk, Junior!", 22)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close := UI.button("X", true)
	close.pressed.connect(func(): rules_box.visible = false)
	title_row.add_child(close)
	v.add_child(title_row)
	# The rules scroll; the OK button below always stays visible.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_font_size_override("normal_font_size", 17)
	text.add_theme_font_size_override("bold_font_size", 17)
	scroll.add_child(text)
	var a: Dictionary = Game.SCORING["account"]
	var c: Dictionary = Game.SCORING["chart"]
	var f: Dictionary = Game.SCORING["flow"]
	text.text = (
		"A new ticket shows an [b]Auto-reply[/b] button in the queue. Press it within [b]%d seconds[/b], or that ticket's XP is halved.\n"
		+ "Your solve time starts when you [b]open[/b] the ticket (it stops while a help note is shown).\n\n"
		+ "[b]Account request[/b] (Workspace Admin)\n"
		+ "  ★★★★★  under %d seconds\n  ★★★★☆  under %d seconds\n  slower: the customer decides (2 or 3 stars)\n  %d XP per star\n\n"
		+ "[b]Chart request[/b] (Charts)\n"
		+ "  ★★★★★  under %d seconds\n  ★★★★☆  under %d seconds\n  slower: the customer decides (2 or 3 stars)\n  %d XP per star\n\n"
		+ "[b]Data flow request[/b] (Flow Studio)\n"
		+ "  ★★★★★  under %d seconds\n  ★★★★☆  under %d seconds\n  slower: the customer decides (2 or 3 stars)\n  %d XP per star\n\n"
		+ "[b]Ask Mid[/b]: safe. If it's right, Farid sends it and you get the normal XP. If not, he tells you what to fix.\n"
		+ "[b]Reply to customer[/b] yourself: risky. Right = [b]%sx XP[/b]. Wrong = the ticket fails and you lose %sx XP.\n\n"
		+ "You also earn %s for every minute you play. Spend it in the [b]Market[/b].\n\n"
		+ "[b]Switching apps[/b]: click the icons on the desktop or the taskbar, or use [b]F1-F8[/b], [b]Ctrl+Tab[/b] to flip between open apps, and [b]Esc[/b] for the desktop."
	) % [Game.AUTO_REPLY_LIMIT, a["five"], a["four"], a["xp_per_star"], c["five"], c["four"], c["xp_per_star"],
		f["five"], f["four"], f["xp_per_star"], Game.DIRECT_REPLY_MULTIPLIER, Game.DIRECT_REPLY_MULTIPLIER, Game.format_money(Game.CENTS_PER_MINUTE)]
	var ok := UI.button("OK, let's start")
	ok.add_theme_font_size_override("font_size", 17)
	ok.size_flags_horizontal = SIZE_SHRINK_END
	ok.pressed.connect(func(): rules_box.visible = false)
	v.add_child(ok)


func select_ticket(t) -> void:
	_selected = t
	if t != null:
		Game.mark_opened(t)
	_rebuild_list()
	if t != null:
		ticket_opened.emit(t)


func _process(delta: float) -> void:
	_refresh_acc -= delta
	if _refresh_acc <= 0.0:
		_refresh_acc = 0.2
		_update_auto_buttons()
		if Game.on_shift():
			shift_label.text = "● On shift  %s" % Ticket.format_time(Game.shift_time)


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

	for c in _rows.get_children():
		c.queue_free()
	_row_widgets.clear()
	for t in open + closed:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.text = _row_text(t)
		var bg := Color("#e8f0fe") if t == _selected else Color.TRANSPARENT
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, UI.box(bg if st == "normal" else Color("#f1f3f4") if t != _selected else bg, 3, Color.TRANSPARENT, 0, 4))
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(c, _status_color(t))
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(select_ticket.bind(t))
		row.add_child(b)
		var auto := UI.button("Auto-reply")
		auto.add_theme_font_size_override("font_size", 11)
		auto.add_theme_stylebox_override("normal", UI.box(UI.ORANGE, 3, Color.TRANSPARENT, 0, 2))
		auto.add_theme_stylebox_override("hover", UI.box(UI.ORANGE.darkened(0.15), 3, Color.TRANSPARENT, 0, 2))
		auto.pressed.connect(func(): Game.send_auto_reply(t))
		row.add_child(auto)
		_rows.add_child(row)
		_row_widgets.append({"ticket": t, "button": b, "auto": auto})
	_update_auto_buttons()
	_show_detail()


func _row_text(t) -> String:
	var line := "%s#%d  %s  ·  " % ["● " if t.status == Ticket.Status.NEW else "", t.id, t.requester()]
	if t.is_open():
		if Game.can_auto_reply(t):
			return line.trim_suffix("  ·  ")  # Leave room for the auto-reply button.
		line += {"chart": "Chart", "flow": "Flow"}.get(t.kind, "Account")
	elif t.status == Ticket.Status.SOLVED:
		line += Ticket.stars_text(t.stars)
	else:
		line += t.status_text()
	return line


func _update_auto_buttons() -> void:
	for w in _row_widgets:
		var t = w["ticket"]
		var auto: Button = w["auto"]
		var was_visible := auto.visible
		auto.visible = Game.can_auto_reply(t)
		if was_visible != auto.visible:
			w["button"].text = _row_text(t)
		if auto.visible:
			auto.text = "Auto-reply %ds" % ceili(Game.AUTO_REPLY_LIMIT - t.age)


## Returns the queue's auto-reply button for a ticket (used by tests).
func auto_reply_button_for(t) -> Button:
	for w in _row_widgets:
		if w["ticket"] == t:
			return w["auto"]
	return null


func _show_detail() -> void:
	var t = _selected
	_empty_label.visible = t == null
	_detail.visible = t != null
	if t == null:
		return
	_subject.text = "#%d  %s" % [t.id, t.subject()]
	_meta.text = "From: %s  <%s>   ·   %s   ·   %s" % [t.requester(), t.sender, t.department, t.status_text()]
	# Only redraw the messages when they change, so a text selection isn't lost when other tickets update.
	var key := "%d:%d" % [t.get_instance_id(), t.conversation.size()]
	if key != _shown_key:
		_shown_key = key
		_fill_conversation(t)

	var working: bool = t.status == Ticket.Status.IN_PROGRESS
	var phish: bool = t.kind == "phish"
	open_tool_btn.visible = working and not phish
	bait_btn.visible = working and phish
	if phish:
		bait_btn.text = t.phish["button"]
	mid_btn.visible = working
	report_btn.visible = working and t.kind in ["account", "phish"]
	reply_btn.visible = working and not phish
	open_tool_btn.text = {"chart": "Open Charts", "flow": "Open Flow Studio"}.get(t.kind, "Open Admin")
	_hint.visible = t.is_open()
	if t.auto_reply_missed and t.is_open():
		_hint.text = "No auto-reply in time: XP from this ticket is halved."
	elif t.kind == "phish":
		_hint.text = "Not from nimbus-corp.com? Don't click anything: Report fake."
	elif t.kind == "chart":
		_hint.text = "Build the chart in Charts, then reply to the customer."
	elif t.kind == "flow":
		_hint.text = "Build and deploy the flow in Flow Studio, then reply to the customer."
	else:
		_hint.text = "Real requests come from hr@nimbus-corp.com. Anything else: Report fake."

	if t.status == Ticket.Status.SOLVED:
		_badge.text = "%s   %s XP   +%s   (%s%s)" % [Ticket.stars_text(t.stars), _signed(t.xp_result), Game.format_money(t.cents_result), Ticket.format_time(t.elapsed), (", Mid checked" if t.reviewed else "") + (", late auto-reply" if t.auto_reply_missed else "")]
	elif t.status == Ticket.Status.REPORTED:
		_badge.text = "Reported   %s XP   +%s" % [_signed(t.xp_result), Game.format_money(t.cents_result)]
	elif t.status == Ticket.Status.FAILED:
		_badge.text = "Failed   %s XP" % _signed(t.xp_result)
	else:
		_badge.text = ""
	_badge.add_theme_color_override("font_color", _status_color(t))


func _fill_conversation(t) -> void:
	var same_ticket: bool = _shown_ticket == t
	var old_count := _shown_count if same_ticket else 0
	_shown_ticket = t
	_shown_count = t.conversation.size()
	_conversation.clear()
	var scroll_para := 0
	for i in t.conversation.size():
		var m: Dictionary = t.conversation[i]
		if same_ticket and i == old_count and m["from"] != "You":
			scroll_para = _conversation.get_paragraph_count() - 1
		_append_message(m)
	# A newly opened ticket starts at the top (the customer's request). In an open ticket, jump to a
	# new answer from the customer, Mid or Security, but not to your own auto-reply.
	_conversation.scroll_to_paragraph.call_deferred(scroll_para)


func _append_message(m: Dictionary) -> void:
	var who: String = m["from"]
	var color := "#1a73e8" if who == "You" else ("#e37400" if who == Game.MID_NAME else "#202124")
	_conversation.append_text("[b][color=%s]%s[/color][/b]\n" % [color, who])
	_conversation.append_text("%s\n\n" % m["text"])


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


