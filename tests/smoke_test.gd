## Headless smoke test. Run from the project folder:
##   godot --headless res://tests/smoke_test.tscn
## Exits with code 0 when everything passes, 1 otherwise.
extends Node

const Ticket = preload("res://scripts/ticket.gd")

var _fails := 0


func _ready() -> void:
	Game.running = false
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame

	# 1. A correct account solves the ticket and gives XP.
	Game.reset()
	var t = Game.spawn_ticket()
	_check(Game.open_ticket_count() == 1, "ticket spawned")
	_check(t.time_left >= 120.0 and t.time_left <= 180.0, "time limit is 2-3 minutes")
	var admin = main.screen.admin
	admin.first_edit.text = t.first_name
	admin.last_edit.text = t.last_name
	admin.user_edit.text = "%s.%s" % [t.first_name.to_lower(), t.last_name.to_lower()]
	for i in admin.dept_option.item_count:
		if admin.dept_option.get_item_text(i) == t.department:
			admin.dept_option.select(i)
	for app_id in t.apps:
		admin.bookmark_checks[app_id].button_pressed = true
	admin.create_btn.pressed.emit()
	_check(Game.accounts.size() == 1, "account created via form")
	_check(Game.check_ticket(t).is_empty(), "no problems: %s" % [Game.check_ticket(t)])
	main.screen.helpdesk._resolve_btn.pressed.emit()
	_check(t.status == Ticket.Status.SOLVED, "ticket solved")
	_check(Game.xp == Game.XP_SOLVED, "xp gained")

	# 2. Missing bookmark fails and costs XP.
	var t2 = Game.spawn_ticket()
	t2.first_name = "Test"
	t2.last_name = "User"
	Game.create_account("Test", "User", "test.user", t2.department, ["mail"])
	t2.apps.assign(["mail", "crm"])
	var problems = Game.check_ticket(t2)
	_check(problems.size() == 1, "one problem for missing bookmark: %s" % [problems])
	Game.resolve_ticket(t2)
	_check(t2.status == Ticket.Status.FAILED, "ticket failed")
	_check(Game.xp == Game.XP_SOLVED + Game.XP_WRONG, "xp lost")

	# 3. Wrong email is reported.
	var t3 = Game.spawn_ticket()
	t3.first_name = "Leyla"
	t3.last_name = "Rossi"
	Game.create_account("Leyla", "Rossi", "lrossi", t3.department, t3.apps)
	_check(Game.check_ticket(t3).size() == 1, "wrong email detected")

	# 4. Timer expiry.
	var t4 = Game.spawn_ticket()
	Game.running = true
	t4.time_left = 0.01
	await get_tree().process_frame
	await get_tree().process_frame
	Game.running = false
	_check(t4.status == Ticket.Status.EXPIRED, "ticket expired")

	# 5. Duplicate account rejected, XP never below zero.
	_check(Game.create_account("Leyla", "Rossi", "lrossi", "HR", []) != "", "duplicate rejected")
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
