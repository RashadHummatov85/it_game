## Email app: your work inbox. Messages from your manager and the company... and phishing.
## Look at the sender's address. Fake ones: press "Report phishing" (reward).
## Clicking the button inside a phishing email is a security incident (XP and money lost).
extends Control

const UI = preload("res://scripts/ui_kit.gd")

var _list: VBoxContainer
var _empty: Label
var _detail: VBoxContainer
var _subject: Label
var _from: Label
var _body: RichTextLabel
var action_btn: Button  # The email's own button ("Buy now", "Keep my password"...).
var report_btn: Button
var delete_btn: Button
var _result: Label
var _header: Label
var selected: Dictionary = {}


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(Color("#c5221f"), 0, Color.TRANSPARENT, 0, 8))
	_header = UI.label("", 16, Color.WHITE)
	header.add_child(_header)
	root.add_child(header)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	root.add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(290, 0)
	left.add_child(UI.label("Inbox", 15, UI.TEXT_MUTED))
	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", UI.box(UI.CARD, 4, UI.BORDER, 1, 4))
	list_panel.size_flags_vertical = SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)
	left.add_child(list_panel)
	body.add_child(left)

	var card := UI.card()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(card)
	_empty = UI.label("No email selected.\nNew mail arrives while you're on shift.", 15, UI.TEXT_MUTED)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(_empty)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	card.add_child(_detail)
	_subject = UI.label("", 17)
	_subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_subject)
	_from = UI.label("", 13, UI.TEXT_MUTED)
	_detail.add_child(_from)
	_detail.add_child(HSeparator.new())
	_body = RichTextLabel.new()
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	_body.selection_enabled = true
	_body.context_menu_enabled = true
	_body.add_theme_font_size_override("normal_font_size", 14)
	_detail.add_child(_body)
	_result = UI.label("", 13)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_child(_result)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	action_btn = UI.button("")
	action_btn.pressed.connect(_on_action)
	buttons.add_child(action_btn)
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	buttons.add_child(sp)
	report_btn = UI.button("⚠ Report phishing", true)
	report_btn.tooltip_text = "Looks fake? Report it to Security (reward if you're right)."
	report_btn.pressed.connect(func(): _show_result(Game.report_email(selected)))
	buttons.add_child(report_btn)
	delete_btn = UI.button("Delete", true)
	delete_btn.pressed.connect(func():
		Game.delete_email(selected)
		selected = {}
		_refresh())
	buttons.add_child(delete_btn)
	_detail.add_child(buttons)

	Game.emails_changed.connect(_refresh)
	_refresh()


func select_email(mail: Dictionary) -> void:
	selected = mail
	_result.text = ""
	Game.read_email(mail)
	_refresh()


func _on_action() -> void:
	_show_result(Game.click_email_button(selected))


func _show_result(text: String) -> void:
	var bad := text.begins_with("⚠") or text.begins_with("False")
	_result.add_theme_color_override("font_color", UI.RED if bad else UI.GREEN)
	_result.text = text
	_refresh()


func _refresh() -> void:
	var unread: int = Game.unread_email_count()
	_header.text = "Email  ·  Inbox" + ("  (%d unread)" % unread if unread > 0 else "")
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var shown := Game.emails.filter(func(m): return not m["deleted"])
	shown.reverse()  # Newest on top, like a real inbox.
	for m in shown:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.focus_mode = FOCUS_NONE
		var mark := "●  " if m["state"] == "new" else "⚠  " if m["state"] == "reported" else "    "
		b.text = "%s%s\n      %s" % [mark, m["from_name"], m["subject"]]
		b.add_theme_font_size_override("font_size", 12)
		var sel: bool = not selected.is_empty() and selected["id"] == m["id"]
		b.add_theme_stylebox_override("normal", UI.box(Color("#e8f0fe") if sel else UI.CARD, 3, Color.TRANSPARENT, 0, 5))
		b.add_theme_stylebox_override("hover", UI.box(Color("#f1f3f4"), 3, Color.TRANSPARENT, 0, 5))
		b.add_theme_stylebox_override("pressed", UI.box(Color("#e8f0fe"), 3, Color.TRANSPARENT, 0, 5))
		b.add_theme_color_override("font_color", UI.TEXT if m["state"] == "new" else UI.TEXT_MUTED)
		b.add_theme_color_override("font_hover_color", UI.TEXT)
		b.pressed.connect(select_email.bind(m))
		_list.add_child(b)
	if not selected.is_empty() and selected["deleted"]:
		selected = {}
	_empty.visible = selected.is_empty()
	_detail.visible = not selected.is_empty()
	if selected.is_empty():
		return
	_subject.text = selected["subject"]
	_from.text = "From: %s  <%s>\nTo: you@nimbus-corp.com" % [selected["from_name"], selected["from_addr"]]
	_body.text = selected["body"]
	action_btn.visible = selected["button"] != ""
	action_btn.text = selected["button"]
	report_btn.disabled = selected["state"] in ["reported", "clicked"]
