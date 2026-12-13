## Headless smoke test. Run from the project folder:
##   godot --headless --path . res://tests/smoke_test.tscn
## Exits with code 0 when everything passes, 1 otherwise.
extends Node

const Ticket = preload("res://scripts/ticket.gd")
const Company = preload("res://scripts/company.gd")

var _fails := 0


func _ready() -> void:
	Game.save_path = "user://test_save.json"  # Never touch the real save.
	Game.running = false
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(Game.running, "game scene starts the game clock")
	Game.running = false
	var screen = main.screen
	var hd = screen.helpdesk

	# 1. Account ticket through the UI: auto-reply from the queue, open, create account, reply fast.
	Game.reset()
	Game.seen_tutorials.assign(["desktop", "account", "chart", "flow"])  # Help tested separately below.
	var t = Game.spawn_ticket("account")
	_check(t.status == Ticket.Status.NEW, "new ticket is NEW")
	var auto_btn: Button = hd.auto_reply_button_for(t)
	_check(auto_btn != null and auto_btn.visible, "auto-reply button shows in the queue")
	auto_btn.pressed.emit()
	_check(t.auto_replied and not Game.can_auto_reply(t), "auto-reply sent")
	_check(t.status == Ticket.Status.NEW, "auto-reply alone doesn't start the clock")
	hd.select_ticket(t)
	_check(t.status == Ticket.Status.IN_PROGRESS, "opening starts the ticket")
	_check(hd.reply_btn.visible, "reply button visible once open")
	var admin = screen.admin
	admin.first_edit.text = t.first_name
	admin.last_edit.text = t.last_name
	admin.user_edit.text = "%s.%s" % [t.first_name.to_lower(), t.last_name.to_lower()]
	for i in admin.dept_option.item_count:
		if admin.dept_option.get_item_text(i) == t.department:
			admin.dept_option.select(i)
	admin.create_btn.pressed.emit()
	_check(Game.accounts.size() == 1, "account created via form")
	t.elapsed = 10.0
	hd.reply_btn.pressed.emit()
	_check(t.status == Ticket.Status.SOLVED and t.stars == 5, "fast reply = 5 stars")
	_check(Game.xp == 13, "direct reply: 5 stars x 2 XP x 1.25 = 13 (got %d)" % Game.xp)

	# 2. 4 stars under a minute, 1-3 stars when slow.
	var t2 = Game.spawn_ticket("account")
	Game.send_auto_reply(t2)
	Game.mark_opened(t2)
	Game.create_account(t2.first_name, t2.last_name, t2.expected_email().get_slice("@", 0), t2.department)
	t2.elapsed = 45.0
	Game.reply_to_customer(t2)
	_check(t2.stars == 4, "45 s = 4 stars")
	var t3 = Game.spawn_ticket("account")
	t3.first_name = "Slow"
	t3.last_name = "Poke"
	Game.send_auto_reply(t3)
	Game.mark_opened(t3)
	Game.create_account("Slow", "Poke", "slow.poke", t3.department)
	t3.elapsed = 200.0
	Game.reply_to_customer(t3)
	_check(t3.stars >= 1 and t3.stars <= 3, "slow = 1-3 stars")

	# 3. Wrong reply fails and costs XP.
	var t4 = Game.spawn_ticket("account")
	t4.first_name = "No"
	t4.last_name = "Account"
	Game.send_auto_reply(t4)
	Game.mark_opened(t4)
	var before: int = Game.xp
	Game.reply_to_customer(t4)
	_check(t4.status == Ticket.Status.FAILED, "missing account fails")
	_check(Game.xp == maxi(0, before - 6), "wrong direct reply costs 1.25 x 5 = 6 XP")

	# 4. Mid review: wrong work stays open, correct work closes with 0 XP.
	var t5 = Game.spawn_ticket("chart")
	Game.send_auto_reply(t5)
	Game.mark_opened(t5)
	var said := []
	Game.mid_said.connect(func(text): said.append(text))
	before = Game.xp
	Game.request_mid_review(t5)
	_check(t5.is_open() and t5.reviewed, "Mid review of wrong work keeps ticket open")
	_check(said.size() == 1, "Mid said something")
	_check(screen.mid_bubble.visible, "Mid bubble shown")
	var charts_app = screen.charts
	hd._selected = t5
	hd._show_detail()
	_check(hd.copy_row.visible and hd.copy_values(t5)[0][1] == t5.full_tag(), "chart ticket has a Copy button for source/TAG")
	var acc_t = Game.spawn_ticket("account")
	_check(hd.copy_values(acc_t).size() == 3 and hd.copy_values(acc_t)[2][1] == acc_t.expected_email().split("@")[0], "account ticket copies names and username")
	Game.tickets.erase(acc_t)
	charts_app.tag_edit.text = t5.chart_tag
	charts_app.build_btn.pressed.emit()
	_check(Game.charts.is_empty(), "tag without source is rejected")
	charts_app.tag_edit.text = "%s/%s" % [t5.chart_source.to_upper(), t5.chart_tag.to_lower()]
	charts_app.select_type("Pie" if t5.chart_type != "Pie" else "Bar")
	charts_app.select_period(t5.chart_period)
	charts_app.build_btn.pressed.emit()
	_check(Game.check_ticket(t5).size() == 1, "wrong chart type detected")
	charts_app.select_type(t5.chart_type)
	charts_app.select_period("5 years" if t5.chart_period != "5 years" else "1 hour")
	charts_app.build_btn.pressed.emit()
	_check(Game.check_ticket(t5).size() == 1, "wrong period detected: %s" % [Game.check_ticket(t5)])
	charts_app.select_period(t5.chart_period)
	charts_app.build_btn.pressed.emit()
	_check(Game.xp == before, "Mid review of wrong work costs nothing")
	t5.elapsed = 20.0
	Game.request_mid_review(t5)
	_check(t5.status == Ticket.Status.SOLVED and t5.stars == 5, "Mid-approved ticket solved with stars")
	_check(Game.xp == before + 15, "Mid-approved: 5 stars x 3 XP = 15 (no bonus)")

	# 5. Chart ticket answered directly.
	var t6 = Game.spawn_ticket("chart")
	Game.send_auto_reply(t6)
	Game.mark_opened(t6)
	Game.save_chart(t6.full_tag(), t6.chart_type, t6.chart_period)
	t6.elapsed = 20.0
	before = Game.xp
	Game.reply_to_customer(t6)
	_check(t6.stars == 5 and Game.xp == before + 19, "direct chart reply: 15 x 1.25 = 19 XP")
	_check(Game.save_chart("petrolink/NOPE", "Bar", "Default") != "", "unknown tag rejected")
	_check(Game.save_chart("nosuch/HBO14OIL_IMPORT", "Bar", "Default") != "", "unknown source rejected")

	# 6. Solve clock starts on open; missing the auto-reply halves the XP.
	var t7 = Game.spawn_ticket("account")
	_check(Game.next_ticket_in == Game.TICKET_INTERVAL, "next ticket in 50 s")
	Game.running = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check(t7.elapsed == 0.0, "clock not running before opening")
	Game.mark_opened(t7)
	t7.age = Game.AUTO_REPLY_LIMIT - 0.001
	await get_tree().process_frame
	await get_tree().process_frame
	Game.running = false
	_check(t7.elapsed > 0.0, "clock runs after opening")
	_check(t7.auto_reply_missed and not Game.can_auto_reply(t7), "auto-reply missed after 10 s")
	Game.create_account(t7.first_name, t7.last_name, t7.expected_email().get_slice("@", 0) + "", t7.department)
	t7.elapsed = 5.0
	before = Game.xp
	Game.request_mid_review(t7)
	_check(t7.xp_result == 5, "missed auto-reply halves XP: 10 -> 5 (got %d)" % t7.xp_result)

	# 6b. Every chart type and period draws without errors.
	for ty in Company.CHART_TYPES:
		for p in Company.PERIODS:
			charts_app.chart.show_chart(Company.chart_data("webstat", "WEB03VISITS_UNIQ", p), ty, "x")
			await get_tree().process_frame
	_check(Company.CHART_TYPES.size() >= 9 and Company.PERIODS.size() >= 8, "10 chart types and 8 periods + Default")

	# 7. Wallet and market.
	var market = screen.market
	market.buy_buttons["cat"].pressed.emit()
	_check(not Game.owned_items.has("cat"), "can't buy the cat with no money")
	Game.running = true
	Game.play_time = 59.99
	await get_tree().process_frame
	await get_tree().process_frame
	Game.running = false
	_check(is_equal_approx(Game.money_cents, 0.5), "a minute of play pays 0.5 cent")
	market.buy_buttons["cat"].pressed.emit()
	_check(Game.owned_items.has("cat") and is_zero_approx(Game.money_cents), "bought the cat")
	_check(main.desk_items.views.has("cat"), "cat is on the desk")
	main.desk_items.show_put_away("cat")
	main.desk_items.put_away_btn.pressed.emit()
	await get_tree().process_frame
	_check(not Game.placed_items.has("cat") and Game.owned_items.has("cat"), "put the cat away, still owned")
	market.buy_buttons["cat"].pressed.emit()
	_check(Game.placed_items.has("cat"), "placed the cat again from the Market")

	# 9. Desktop and app switching.
	screen.show_desktop()
	_check(screen.desktop.visible and screen.current_app == "", "desktop shown")
	screen._icons["charts"].pressed.emit()
	_check(screen.current_app == "charts", "desktop icon opens Charts")
	var f1 := InputEventKey.new()
	f1.keycode = KEY_F1
	f1.pressed = true
	screen._input(f1)
	_check(screen.current_app == "helpdesk", "F1 opens Helpdesk")
	var ctab := InputEventKey.new()
	ctab.keycode = KEY_TAB
	ctab.ctrl_pressed = true
	ctab.pressed = true
	screen._input(ctab)
	_check(screen.current_app == "charts", "Ctrl+Tab goes to the next app in taskbar order")
	screen._input(ctab)
	_check(screen.current_app == "", "Ctrl+Tab cycles (to desktop after the last open app)")
	screen._input(ctab)
	_check(screen.current_app == "helpdesk", "Ctrl+Tab cycles to the first open app")
	# Taskbar buttons can be reordered (dragging calls move_task).
	var saved_order: Array[String] = Settings.taskbar_order.duplicate()
	_check(Array(screen.open_apps) == ["helpdesk", "charts"], "taskbar starts in the usual order: %s" % [screen.open_apps])
	screen.move_task("charts", "helpdesk")
	_check(Array(screen.open_apps) == ["charts", "helpdesk"], "taskbar button moved left: %s" % [screen.open_apps])
	_check(screen._task_row.get_child_count() >= 2 and screen._task_row.get_child(screen._task_row.get_child_count() - 2).text.begins_with("Charts"), "taskbar shows the new order")
	screen.open_app("market")
	screen.move_task("market", "charts", true)
	_check(Array(screen.open_apps) == ["charts", "market", "helpdesk"], "drop after another button: %s" % [screen.open_apps])
	var tb = screen._task_buttons["helpdesk"]
	_check(tb._can_drop_data(Vector2.ZERO, {"task_app": "charts"}), "taskbar button accepts a dragged button")
	tb._drop_data(Vector2(tb.size.x, 0), {"task_app": "charts"})
	_check(Array(screen.open_apps) == ["market", "helpdesk", "charts"], "drag and drop reorders: %s" % [screen.open_apps])
	Settings.taskbar_order.assign(saved_order)
	Settings.save_settings()
	screen.close_app("market")
	screen.close_app("charts")
	_check(not screen.open_apps.has("charts") and screen.desktop.visible, "closing an app")

	# 10. Flow tickets: 3 steps. Every scenario can be solved, and wrong steps are caught.
	var flow_app = screen.flows
	for i in Company.FLOW_SCENARIOS.size():
		var sc: Dictionary = Company.FLOW_SCENARIOS[i]
		var ft = Game.spawn_ticket("flow")
		ft.flow_scenario = i
		Game.mark_opened(ft)
		Game.flows.clear()
		flow_app.clear_all()
		_check(Company.CLIENTS.has(sc["client"]) and Company.DEPARTMENTS.has(sc["department"]), "scenario %d names are in the lists" % i)
		for slot in Company.FLOW_SLOTS:
			_check(Company.FLOW_BLOCKS[sc[slot]]["slot"] == slot, "scenario %d block %s fits its step" % [i, slot])
			flow_app.pick_block(sc[slot])
		flow_app.set_client(sc["client"])
		if i == 0:
			flow_app.deploy_btn.pressed.emit()
			_check(Game.flows.is_empty(), "no department: not deployed")
		flow_app.set_department(sc["department"])
		if i == 1:
			flow_app.pick_block("filter")
			flow_app.deploy_btn.pressed.emit()
			var probs: Array = Game.check_ticket(ft)
			_check(probs.size() == 1 and probs[0].begins_with("Step 2"), "wrong step 2 is caught: %s" % [probs])
			flow_app.set_client("WareHub" if sc["client"] != "WareHub" else "AdSync")
			Game.flows.clear()
			flow_app.deploy_btn.pressed.emit()
			_check(Game.check_ticket(ft).size() == 2, "wrong client and step 2 both caught")
			flow_app.set_client(sc["client"])
			flow_app.pick_block(sc["action"])
		flow_app.deploy_btn.pressed.emit()
		_check(Game.check_ticket(ft).is_empty(), "flow scenario %d solvable: %s" % [i, Game.check_ticket(ft)])
		_check(ft.conversation[0]["text"].contains("1. Get data from:") and ft.conversation[0]["text"].contains("3. Send to:"), "ticket lists the 3 steps")
	_check(Company.FLOW_BLOCKS.size() == 14, "14 simple flow blocks")
	flow_app.clear_all()
	_check(flow_app.chosen["source"] == "" and flow_app.client_option.selected == 0, "Clear empties the steps")
	_check(Game.deploy_flow("", "", "", "", "") != "", "empty flow rejected")
	flow_app.pick_block("csv")
	flow_app.pick_block("sensor")
	_check(flow_app.chosen["source"] == "sensor", "clicking another block replaces the step")
	_check(flow_app._slot_card["source"]._can_drop_data(Vector2.ZERO, {"flow_block": "api"}), "a source block can be dropped on step 1")
	_check(not flow_app._slot_card["dest"]._can_drop_data(Vector2.ZERO, {"flow_block": "api"}), "a source block can't go to step 3")
	flow_app._slot_card["source"]._drop_data(Vector2.ZERO, {"flow_block": "api"})
	_check(flow_app.chosen["source"] == "api", "dropping a block fills the step")
	flow_app.clear_slot("source")
	_check(flow_app.chosen["source"] == "", "× empties one step")

	# 11. Pause menu stops the game; save and load keep progress.
	Game.running = true
	main.pause_menu.open()
	_check(get_tree().paused and main.pause_menu.visible, "pause menu pauses the game")
	Game.spawn_ticket("account")
	var paused_t = Game.tickets[-1]
	await get_tree().process_frame
	await get_tree().process_frame
	_check(paused_t.age == 0.0, "ticket timers stop while paused")
	main.pause_menu.close()
	_check(not get_tree().paused, "resume")
	Game.running = false
	Game.xp = 42
	Game.money_cents = 1.5
	Game.save_progress()
	Game.reset()
	_check(Game.continue_game() and Game.xp == 42 and is_equal_approx(Game.money_cents, 1.5) and Game.owned_items.has("cat"), "save and load progress")
	_check(not Game.show_rules_on_start, "continue skips the rules")
	var menu = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	_check(menu.continue_btn.visible, "main menu offers Continue when a save exists")
	Game.running = false
	menu.queue_free()

	# 12. Guided help: arrow to Helpdesk, then steps the first time a ticket type is opened.
	Game.seen_tutorials.clear()
	screen.show_desktop()
	screen.start_desktop_help()
	_check(screen.tutorial.visible and screen.tutorial.tutorial_id == "desktop", "help points at the Helpdesk icon")
	screen._icons["helpdesk"].pressed.emit()
	await get_tree().process_frame
	_check(Game.seen_tutorials.has("desktop"), "opening Helpdesk finishes the desktop help")
	for kind in ["account", "chart", "flow"]:
		var ht = Game.spawn_ticket(kind)
		hd.select_ticket(ht)
		_check(screen.tutorial.visible and screen.tutorial.tutorial_id == kind, "first %s ticket shows help" % kind)
		var shown_apps := {}
		for k in 12:
			if not screen.tutorial.visible:
				break
			await get_tree().process_frame
			var r: Rect2 = screen.tutorial._target_rect()
			_check(r.size != Vector2.ZERO, "%s help step %d points at something" % [kind, screen.tutorial.index + 1])
			shown_apps[screen.current_app] = true
			screen.tutorial._next_btn.pressed.emit()
		_check(Game.seen_tutorials.has(kind) and not screen.tutorial.visible, "%s help finished" % kind)
		hd.select_ticket(Game.spawn_ticket(kind))
		_check(not screen.tutorial.visible, "%s help only shows once" % kind)

	# 8. Duplicate account rejected, XP never below zero.
	Game.create_account("Slow", "Poke", "slow.poke", "HR")
	_check(Game.create_account("Slow", "Poke", "slow.poke", "HR") != "", "duplicate rejected")
	Game.xp = 0
	Game._add_xp(-5)
	_check(Game.xp == 0, "xp clamps at zero")

	print("SMOKE TEST: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		push_error("FAILED: " + what)
	print(("  ok   " if ok else "  FAIL ") + what)
