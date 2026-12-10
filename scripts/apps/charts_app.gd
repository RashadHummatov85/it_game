## Charts app: type a data tag, pick a chart type, build the chart.
## Built charts are saved, and chart tickets check them.
extends Control

const UI = preload("res://scripts/ui_kit.gd")
const Company = preload("res://scripts/company.gd")
const ChartView = preload("res://scripts/apps/chart_view.gd")

var tag_edit: LineEdit
var type_option: OptionButton
var period_option: OptionButton
var build_btn: Button
var chart: Control
var _status: Label
var _saved: Label


func _ready() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", UI.box(UI.GREEN, 0, Color.TRANSPARENT, 0, 8))
	header.add_child(UI.label("Charts  ·  Build charts from company data tags", 16, Color.WHITE))
	root.add_child(header)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	root.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UI.label("Tag"))
	tag_edit = LineEdit.new()
	tag_edit.placeholder_text = "source/TAG, e.g. petrolink/HBO14OIL_IMPORT"
	tag_edit.custom_minimum_size = Vector2(300, 0)
	tag_edit.text_submitted.connect(func(_t): _on_build())
	row.add_child(tag_edit)
	row.add_child(UI.label("Type"))
	type_option = OptionButton.new()
	for t in Company.CHART_TYPES:
		type_option.add_item(t)
	type_option.custom_minimum_size = Vector2(130, 0)
	row.add_child(type_option)
	row.add_child(UI.label("Period"))
	period_option = OptionButton.new()
	for p in Company.PERIODS:
		period_option.add_item(p)
	row.add_child(period_option)
	build_btn = UI.button("Build chart")
	build_btn.pressed.connect(_on_build)
	row.add_child(build_btn)
	v.add_child(row)

	_status = UI.label("", 13)
	v.add_child(_status)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(UI.CARD, 6, UI.BORDER, 1, 4))
	card.size_flags_vertical = SIZE_EXPAND_FILL
	chart = ChartView.new()
	chart.size_flags_vertical = SIZE_EXPAND_FILL
	card.add_child(chart)
	v.add_child(card)

	_saved = UI.label("", 12, UI.TEXT_MUTED)
	v.add_child(_saved)
	Game.charts_changed.connect(_refresh_saved)
	_refresh_saved()


func select_type(type_name: String) -> void:
	_select(type_option, type_name)


func select_period(period: String) -> void:
	_select(period_option, period)


func _select(option: OptionButton, text: String) -> void:
	for i in option.item_count:
		if option.get_item_text(i) == text:
			option.select(i)


func _on_build() -> void:
	var type := type_option.get_item_text(type_option.selected)
	var period := period_option.get_item_text(period_option.selected)
	var err := Game.save_chart(tag_edit.text, type, period)
	if err.is_empty():
		var st := Company.split_full_tag(tag_edit.text)
		chart.show_chart(Company.chart_data(st[0], st[1], period), type, "%s/%s" % st)
		_status.add_theme_color_override("font_color", UI.GREEN)
		_status.text = "%s chart saved. Go back to Helpdesk and reply to the customer." % type
	else:
		_status.add_theme_color_override("font_color", UI.RED)
		_status.text = err


func _refresh_saved() -> void:
	var parts: Array[String] = []
	for c in Game.charts.slice(-3):
		parts.append("%s/%s (%s, %s)" % [c["source"], c["tag"], c["type"], c["period"]])
	_saved.text = "Saved charts: " + (", ".join(parts) if not parts.is_empty() else "none yet")
