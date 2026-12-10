## Workspace Admin: a Google-Workspace-style console where the player
## creates company accounts and chooses which bookmarks they get.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Company = preload("res://scripts/company.gd")

var first_edit: LineEdit
var last_edit: LineEdit
var user_edit: LineEdit
var dept_option: OptionButton
var bookmark_checks := {}  # app id -> CheckBox
var create_btn: Button
var _status: Label
var _users: ItemList
var _user_detail: Label
var _delete_btn: Button


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# Header with a colourful logo, like a cloud admin console.
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.CARD, 0, UI.BORDER, 0, 8))
	var hrow := HBoxContainer.new()
	var logo := RichTextLabel.new()
	logo.bbcode_enabled = true
	logo.fit_content = true
	logo.autowrap_mode = TextServer.AUTOWRAP_OFF
	logo.custom_minimum_size = Vector2(80, 0)
	logo.add_theme_font_size_override("bold_font_size", 17)
	logo.text = "[b][color=#4285f4]N[/color][color=#ea4335]i[/color][color=#fbbc04]m[/color][color=#4285f4]b[/color][color=#34a853]u[/color][color=#ea4335]s[/color][/b]"
	hrow.add_child(logo)
	hrow.add_child(UI.label("Workspace  ·  Admin console", 16, UI.TEXT_MUTED))
	header.add_child(hrow)
	root.add_child(header)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	root.add_child(margin)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)

	body.add_child(_build_form())
	body.add_child(_build_user_list())

	Game.accounts_changed.connect(_refresh_users)
	_refresh_users()


func _build_form() -> Control:
	var card := UI.card()
	card.custom_minimum_size = Vector2(470, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(UI.label("Add new user", 17))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)

	first_edit = _field(grid, "First name", "e.g. Aysel")
	last_edit = _field(grid, "Last name", "e.g. Mammadov")

	grid.add_child(UI.label("Username"))
	var urow := HBoxContainer.new()
	urow.size_flags_horizontal = SIZE_EXPAND_FILL
	user_edit = LineEdit.new()
	user_edit.placeholder_text = "firstname.lastname"
	user_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	urow.add_child(user_edit)
	urow.add_child(UI.label("@" + Company.DOMAIN, 14, UI.TEXT_MUTED))
	grid.add_child(urow)

	grid.add_child(UI.label("Department"))
	dept_option = OptionButton.new()
	for d in Company.department_list():
		dept_option.add_item(d)
	grid.add_child(dept_option)

	v.add_child(UI.label("Bookmarks saved in the user's browser", 14, UI.TEXT_MUTED))
	var checks := GridContainer.new()
	checks.columns = 2
	checks.add_theme_constant_override("h_separation", 20)
	for app_id in Company.APPS:
		var cb := CheckBox.new()
		cb.text = "★ " + Company.app_name(app_id)
		cb.focus_mode = FOCUS_NONE
		checks.add_child(cb)
		bookmark_checks[app_id] = cb
	v.add_child(checks)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	create_btn = UI.button("Create account")
	create_btn.pressed.connect(_on_create)
	brow.add_child(create_btn)
	var clear_btn := UI.button("Clear", true)
	clear_btn.pressed.connect(clear_form)
	brow.add_child(clear_btn)
	v.add_child(brow)

	_status = UI.label("", 13)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	return card


func _build_user_list() -> Control:
	var card := UI.card()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(UI.label("Users", 17))
	_users = ItemList.new()
	_users.size_flags_vertical = SIZE_EXPAND_FILL
	_users.item_selected.connect(func(_i): _update_user_detail())
	v.add_child(_users)
	_user_detail = UI.label("", 12, UI.TEXT_MUTED)
	_user_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_user_detail.custom_minimum_size = Vector2(0, 48)
	v.add_child(_user_detail)
	_delete_btn = UI.button("Delete user", true)
	_delete_btn.pressed.connect(_on_delete)
	v.add_child(_delete_btn)
	return card


func _field(grid: GridContainer, label_text: String, placeholder: String) -> LineEdit:
	grid.add_child(UI.label(label_text))
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_child(e)
	return e


func clear_form() -> void:
	first_edit.text = ""
	last_edit.text = ""
	user_edit.text = ""
	dept_option.select(0)
	for cb in bookmark_checks.values():
		cb.button_pressed = false
	_status.text = ""


func selected_bookmarks() -> Array:
	var out := []
	for app_id in bookmark_checks:
		if bookmark_checks[app_id].button_pressed:
			out.append(app_id)
	return out


func _on_create() -> void:
	var dept := dept_option.get_item_text(dept_option.selected)
	var err := Game.create_account(first_edit.text, last_edit.text, user_edit.text, dept, selected_bookmarks())
	if err.is_empty():
		var email := "%s@%s" % [user_edit.text.strip_edges().to_lower(), Company.DOMAIN]
		clear_form()
		_status.add_theme_color_override("font_color", UI.GREEN)
		_status.text = "Created %s. Go back to Helpdesk and resolve the ticket." % email
	else:
		_status.add_theme_color_override("font_color", UI.RED)
		_status.text = err


func _refresh_users() -> void:
	_users.clear()
	for a in Game.accounts:
		_users.add_item(a["email"])
	_update_user_detail()


func _selected_account() -> Dictionary:
	var sel := _users.get_selected_items()
	if sel.is_empty() or sel[0] >= Game.accounts.size():
		return {}
	return Game.accounts[sel[0]]


func _update_user_detail() -> void:
	var a := _selected_account()
	_delete_btn.disabled = a.is_empty()
	if a.is_empty():
		_user_detail.text = "%d user(s). Select one to see details." % Game.accounts.size()
	else:
		var marks := Company.app_names(a["bookmarks"]) if not a["bookmarks"].is_empty() else "none"
		_user_detail.text = "%s %s  ·  %s\nBookmarks: %s" % [a["first"], a["last"], a["department"], marks]


func _on_delete() -> void:
	var a := _selected_account()
	if not a.is_empty():
		Game.delete_account(a["email"])
