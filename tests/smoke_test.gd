## Headless smoke test. Run from the project folder:
##   godot --headless --path . res://tests/smoke_test.tscn
## Exits with code 0 when everything passes, 1 otherwise.
extends Node

const Ticket = preload("res://scripts/ticket.gd")

var _fails := 0


func _ready() -> void:
	Game.running = false
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var screen = main.screen
	var hd = screen.helpdesk

	# 1. Account ticket through the UI: open, auto-reply, create account, reply fast = 5 stars.
	Game.reset()
	var t = Game.spawn_ticket("account")
	_check(t.status == Ticket.Status.NEW, "new ticket is NEW")
	hd.select_ticket(t)
	_check(t.status == Ticket.Status.WAITING, "opening marks it WAITING")
	_check(hd.auto_reply_btn.visible and not hd.reply_btn.visible, "only auto-reply before starting")
	hd.auto_reply_btn.pressed.emit()
	_check(t.status == Ticket.Status.IN_PROGRESS, "auto-reply starts the ticket")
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
	Game.create_account(t2.first_name, t2.last_name, t2.expected_email().get_slice("@", 0), t2.department)
	t2.elapsed = 45.0
	Game.reply_to_customer(t2)
	_check(t2.stars == 4, "45 s = 4 stars")
	var t3 = Game.spawn_ticket("account")
	t3.first_name = "Slow"
	t3.last_name = "Poke"
	Game.send_auto_reply(t3)
	Game.create_account("Slow", "Poke", "slow.poke", t3.department)
	t3.elapsed = 200.0
	Game.reply_to_customer(t3)
	_check(t3.stars >= 1 and t3.stars <= 3, "slow = 1-3 stars")

	# 3. Wrong reply fails and costs XP.
	var t4 = Game.spawn_ticket("account")
	t4.first_name = "No"
	t4.last_name = "Account"
	Game.send_auto_reply(t4)
	var before: int = Game.xp
	Game.reply_to_customer(t4)
	_check(t4.status == Ticket.Status.FAILED, "missing account fails")
	_check(Game.xp == maxi(0, before - 6), "wrong direct reply costs 1.25 x 5 = 6 XP")

	# 4. Mid review: wrong work stays open, correct work closes with 0 XP.
	var t5 = Game.spawn_ticket("chart")
	Game.send_auto_reply(t5)
	var said := []
	Game.mid_said.connect(func(text): said.append(text))
	before = Game.xp
	Game.request_mid_review(t5)
	_check(t5.is_open() and t5.reviewed, "Mid review of wrong work keeps ticket open")
	_check(said.size() == 1, "Mid said something")
	_check(screen.mid_bubble.visible, "Mid bubble shown")
	var charts_app = screen.charts
	charts_app.tag_edit.text = t5.chart_tag.to_lower()
	charts_app.select_type("Pie" if t5.chart_type != "Pie" else "Bar")
	charts_app.build_btn.pressed.emit()
	_check(Game.check_ticket(t5).size() == 1, "wrong chart type detected")
	charts_app.select_type(t5.chart_type)
	charts_app.build_btn.pressed.emit()
	_check(Game.xp == before, "Mid review of wrong work costs nothing")
	t5.elapsed = 20.0
	Game.request_mid_review(t5)
	_check(t5.status == Ticket.Status.SOLVED and t5.stars == 5, "Mid-approved ticket solved with stars")
	_check(Game.xp == before + 15, "Mid-approved: 5 stars x 3 XP = 15 (no bonus)")

	# 5. Chart ticket answered directly.
	var t6 = Game.spawn_ticket("chart")
	Game.send_auto_reply(t6)
	Game.save_chart(t6.chart_tag, t6.chart_type)
	t6.elapsed = 20.0
	before = Game.xp
	Game.reply_to_customer(t6)
	_check(t6.stars == 5 and Game.xp == before + 19, "direct chart reply: 15 x 1.25 = 19 XP")
	_check(Game.save_chart("NOPE", "Bar") != "", "unknown tag rejected")

	# 6. Solve clock only runs after auto-reply; spawn interval.
	var t7 = Game.spawn_ticket("account")
	_check(Game.next_ticket_in == Game.TICKET_INTERVAL, "next ticket in 50 s")
	Game.running = true
	await get_tree().process_frame
	await get_tree().process_frame
	_check(t7.elapsed == 0.0, "clock not running before auto-reply")
	Game.send_auto_reply(t7)
	await get_tree().process_frame
	await get_tree().process_frame
	Game.running = false
	_check(t7.elapsed > 0.0, "clock runs after auto-reply")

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
	_check(market.buy_buttons["cat"].disabled, "cat shows as owned")

	# 8. Duplicate account rejected, XP never below zero.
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
