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
	# Shift: nothing arrives before you press Start shift, or during a break.
	_check(Game.shift == Game.Shift.OFF and hd.shift_btn.text.contains("Start shift"), "game starts off shift")
	Game.running = true
	Game._process(30.0)
	_check(Game.tickets.is_empty() and is_zero_approx(Game.money_cents), "no tickets or pay before the shift")
	hd.shift_btn.pressed.emit()
	_check(Game.on_shift() and screen.shift_status_btn.text.contains("On shift"), "Start shift")
	Game._process(6.0)
	_check(Game.tickets.size() == 1, "first ticket comes soon after starting")
	_check(screen.notif != null and screen.notif.visible and screen.notif_title.text.contains("New ticket"), "new-ticket notification shows")
	screen.show_desktop()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	screen.notif.gui_input.emit(click)
	_check(screen.current_app == "helpdesk" and not screen.notif.visible, "clicking the notification opens the Helpdesk")
	var st = Game.tickets[0]
	Game.mark_opened(st)
	hd.shift_btn.pressed.emit()
	_check(Game.shift == Game.Shift.BREAK and hd.shift_btn.text.contains("Back to work"), "take a break")
	var el: float = st.elapsed
	Game._process(120.0)
	_check(Game.tickets.size() == 1 and st.elapsed == el, "break: no new tickets, clocks paused")
	hd.shift_btn.pressed.emit()
	_check(Game.on_shift(), "back to work")
	Game.running = false
	Game.reset()
	Game.shift = Game.Shift.ON  # The rest of the test plays on shift.
	Game.seen_tutorials.assign(["desktop", "account", "chart", "flow"])  # Help tested separately below.
	var t = Game.spawn_ticket("account", false)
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
	var t2 = Game.spawn_ticket("account", false)
	Game.send_auto_reply(t2)
	Game.mark_opened(t2)
	Game.create_account(t2.first_name, t2.last_name, t2.expected_email().get_slice("@", 0), t2.department)
	t2.elapsed = 80.0
	Game.reply_to_customer(t2)
	_check(t2.stars == 4, "80 s = 4 stars")
	var t3 = Game.spawn_ticket("account", false)
	t3.first_name = "Slow"
	t3.last_name = "Poke"
	Game.send_auto_reply(t3)
	Game.mark_opened(t3)
	Game.create_account("Slow", "Poke", "slow.poke", t3.department)
	t3.elapsed = 200.0
	Game.reply_to_customer(t3)
	_check(t3.stars >= 2 and t3.stars <= 3, "slow = 2-3 stars")

	# 3. Wrong reply fails and costs XP.
	var t4 = Game.spawn_ticket("account", false)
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
	# Ticket text can be selected with the mouse, like a real app (then Ctrl+C). The real mouse drag
	# is checked in a window; here: selection is on, and new tickets don't redraw (and clear) the text.
	hd.select_ticket(t5)
	_check(hd._conversation.selection_enabled, "ticket text can be selected")
	var shown_key: String = hd._shown_key
	Game.tickets.erase(Game.spawn_ticket("account", false))
	_check(hd._shown_key == shown_key, "a new ticket doesn't redraw the open ticket's text")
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
	var t7 = Game.spawn_ticket("account", false)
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
	Game.money_cents = 0.0  # Earlier tests solved tickets, which pays money.
	Game.dev_free = false  # Test the real prices.
	market.buy_buttons["cat"].pressed.emit()
	_check(not Game.owned_items.has("cat"), "can't buy the cat with no money")
	Game.running = true
	Game.play_time = 59.99
	await get_tree().process_frame
	await get_tree().process_frame
	Game.running = false
	_check(is_equal_approx(Game.money_cents, 0.5), "a minute of play pays 0.5 cent")
	market.buy_buttons["cat"].pressed.emit()
	_check(not Game.owned_items.has("cat"), "half a cent is not enough for the cat any more")
	Game.add_money(4.5)
	market.buy_buttons["cat"].pressed.emit()
	_check(Game.owned_items.has("cat") and is_zero_approx(Game.money_cents), "bought the cat")
	# Solved tickets pay 1 cent per star.
	var mt = Game.spawn_ticket("account", false)
	Game.mark_opened(mt)
	Game._close_solved(mt, 1.0)
	_check(mt.stars >= 2 and is_equal_approx(Game.money_cents, mt.stars * Game.CENTS_PER_STAR), "a solved ticket pays a cent per star (%s)" % Game.money_cents)
	Game.tickets.erase(mt)
	Game.money_cents = 0.0
	# Music: off at the start, albums are bought in the Market and unlock the player.
	_check(not Music.is_playing() and not Music.has_music(), "no music before buying an album")
	_check(Game.ALBUMS.size() == 3, "three albums")
	for album_id in Game.ALBUMS:
		var tracks: Array = Game.ALBUMS[album_id]["tracks"]
		_check(tracks.size() == 5, "%s has 5 songs" % album_id)
		for tr in tracks:
			_check(ResourceLoader.exists(tr["file"]), "song file exists: %s" % tr["file"])
	_check(not screen.music_card.visible and screen.music_hint.visible, "tray shows a hint before the first album")
	Game.add_money(15.0)
	market.buy_buttons["album_slow"].pressed.emit()
	_check(Game.owned_items.has("album_slow") and not Game.placed_items.has("album_slow"), "bought the Slow album (not put on the desk)")
	_check(Music.has_music() and Music.album_id == "album_slow" and not Music.is_playing(), "album loaded in the player, still paused")
	_check(screen.music_card.visible and not screen.music_hint.visible, "player shows in the tray after buying")
	screen.music_card.play_btn.pressed.emit()
	await get_tree().process_frame
	_check(Music.is_playing(), "play button starts the music")
	screen.music_card.next_btn.pressed.emit()
	_check(Music.track_index == 1 and Music.is_playing(), "next song")
	screen.music_card.prev_btn.pressed.emit()
	_check(Music.track_index == 0, "previous song")
	screen.music_card.play_btn.pressed.emit()
	_check(not Music.is_playing(), "pause")
	Music.seek(30.0)
	_check(is_equal_approx(Music.position(), 30.0), "seek while paused")
	Game.add_money(25.0)
	market.buy_buttons["album_generic"].pressed.emit()
	_check(Game.owned_items.has("album_generic") and Music.album_id == "album_slow", "second album doesn't switch by itself")
	market.buy_buttons["album_generic"].pressed.emit()
	_check(Music.album_id == "album_generic" and Music.is_playing(), "Play from the Market switches album")
	_check(screen.music_card.album_row.visible, "album buttons show with 2+ albums")
	Music.pause()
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
	# Taskbar buttons can be reordered.
	var saved_order: Array[String] = Settings.taskbar_order.duplicate()
	_check(Array(screen.open_apps) == ["helpdesk", "charts"], "taskbar starts in the usual order: %s" % [screen.open_apps])
	screen.move_task("charts", "helpdesk")
	_check(Array(screen.open_apps) == ["charts", "helpdesk"], "taskbar button moved left: %s" % [screen.open_apps])
	_check(screen._task_buttons["charts"].position.x < screen._task_buttons["helpdesk"].position.x, "taskbar shows the new order")
	screen.open_app("market")
	screen.move_task("market", "charts", true)
	_check(Array(screen.open_apps) == ["charts", "market", "helpdesk"], "drop after another button: %s" % [screen.open_apps])
	# Dragging: the other buttons slide aside live, letting go saves the order.
	await get_tree().process_frame
	var hb = screen._task_buttons["helpdesk"]
	var start_x: float = hb.position.x + 5.0
	screen.begin_task_drag("helpdesk", start_x)
	screen.update_task_drag(start_x - 400.0)
	_check(Array(screen.open_apps) == ["helpdesk", "charts", "market"], "while dragging, others make room: %s" % [screen.open_apps])
	screen._refresh_taskbar()
	_check(screen._task_buttons["helpdesk"] == hb, "taskbar isn't rebuilt under the mouse while dragging")
	screen.end_task_drag()
	_check(Settings.taskbar_order.find("helpdesk") < Settings.taskbar_order.find("charts") and Settings.taskbar_order.find("charts") < Settings.taskbar_order.find("market"), "drag order saved: %s" % [Settings.taskbar_order])
	_check(hb.dragged, "a drag doesn't count as a click")
	hb.pressed.emit()
	_check(screen.current_app == "market", "click after a drag ignored")
	Settings.taskbar_order.assign(saved_order)
	Settings.save_settings()
	# Many open apps: the right side of the taskbar stays on screen, buttons shrink.
	for info in screen.APPS:
		screen.open_app(info["id"])
	await get_tree().process_frame
	await get_tree().process_frame
	var clock_r: Rect2 = screen._clock_label.get_global_rect()
	_check(clock_r.end.x <= screen.get_global_rect().end.x + 1.0 and clock_r.size.x > 0, "clock stays visible with all apps open")
	var last_b = screen._task_buttons[screen.open_apps[-1]]
	_check(last_b.get_global_rect().end.x <= screen.xp_bar.get_global_rect().position.x + 1.0, "app buttons don't run under the XP bar")
	for id in ["helpdesk", "admin", "flows"]:
		screen.close_app(id)
	screen.close_app("market")
	screen.close_app("charts")
	screen.close_app("email")
	screen.close_app("arcade")
	screen.close_app("settings")
	_check(not screen.open_apps.has("charts") and screen.desktop.visible, "closing an app")

	# Tray: quick settings popup with the music player and fullscreen.
	screen.toggle_tray(true)
	_check(screen.tray.visible and screen.music_card.is_visible_in_tree(), "tray opens with the music player")
	screen.music_card.play_btn.pressed.emit()
	_check(Music.is_playing() and screen.now_playing_btn.visible, "play from the tray, ♪ shows on the taskbar")
	screen.music_card.play_btn.pressed.emit()
	_check(not Music.is_playing() and not screen.now_playing_btn.visible, "pause from the tray")
	screen.toggle_tray(false)
	_check(not screen.tray.visible, "tray closes")
	_check(Game.AUTO_REPLY_LIMIT == 30.0 and Music.DEFAULT_VOLUME <= 0.2, "30 s auto-reply, quiet default volume")
	# Ticket clocks stop while help is on screen.
	var ht0 = Game.spawn_ticket("account", false)
	Game.mark_opened(ht0)
	Game.running = true
	Game.help_showing = true
	Game._process(5.0)
	_check(ht0.elapsed == 0.0, "clock stops during help")
	Game.help_showing = false
	Game._process(5.0)
	Game.running = false
	_check(ht0.elapsed > 4.0, "clock runs again after help")
	Game.tickets.erase(ht0)
	# Every Market item can be drawn and has a spot on the desk.
	var DeskItems = load("res://scripts/desk_items.gd")
	_check(Game.MARKET_ITEMS.size() >= 6, "at least 6 market items")
	for item_id in Game.MARKET_ITEMS:
		var view = DeskItems.make_view(item_id)
		_check(view != null and (DeskItems.SPOTS.has(item_id) or item_id == "monitor2" or Game.MARKET_ITEMS[item_id].get("group", "") in ["keyboard", "mouse", "desk"]), "%s has a picture and a desk spot" % item_id)
		view.free()

	# Second monitor: free in the Market, adds a screen you can look at and move windows to.
	Game.dev_free = true  # Back to "everything free while developing".
	market.buy_buttons["monitor2"].pressed.emit()
	await get_tree().process_frame
	_check(main.second_desk != null and screen.screen2 != null and main.edge_right.visible, "second monitor appears after buying it")
	screen.open_app("charts")
	screen._move_btns["charts"].pressed.emit()
	_check(screen.on_screen2 == "charts" and screen.charts.is_visible_in_tree() and main.looking_at == 2, "Charts moved to the second monitor and the view follows")
	screen.open_app("helpdesk")
	_check(screen.current_app == "helpdesk" and screen.charts.is_visible_in_tree(), "Helpdesk on screen 1 while Charts stays on screen 2")
	screen.open_app("charts")
	_check(main.looking_at == 2, "clicking an app on screen 2 looks there")
	main.look_at_monitor(1)
	screen._move_btns["charts"].pressed.emit()
	_check(screen.on_screen2 == "" and screen.current_app == "charts", "moved back to the main monitor")
	screen._move_btns["admin"].pressed.emit()
	market.buy_buttons["monitor2"].pressed.emit()  # Put away.
	await get_tree().process_frame
	_check(main.second_desk == null and screen.on_screen2 == "" and screen._windows["admin"].get_parent() == screen._app_area, "putting the monitor away brings windows back")
	screen.close_app("admin")
	screen.close_app("charts")

	# 10. Flow tickets: every scenario can be solved, and a wrong flow is caught.
	var flow_app = screen.flows
	var ft_text_ok := true
	for i in Company.FLOW_SCENARIOS.size():
		var ft = Game.spawn_ticket("flow")
		ft.flow_scenario = i
		Game.mark_opened(ft)
		ft_text_ok = ft_text_ok and ft.conversation[0]["text"].contains("Source: ")
		flow_app.canvas.clear_all()
		var made := {}
		for chain in [Company.flow_chain(Company.FLOW_SCENARIOS[i])]:
			var prev = null
			for step in chain:
				var key: String = step[0] + "|" + step[1]
				if not made.has(key):
					made[key] = flow_app.add_block_at_free_spot(step[0])
					flow_app.canvas.set_label(made[key], step[1])
					_check(step[1] == "" or Company.flow_label_options(step[0]).has(step[1]), "scenario name %s is in the pick list" % step[1])
				if prev != null:
					flow_app.canvas.connect_blocks(prev, made[key])
				prev = made[key]
		if i == 0:
			Game.flows.clear()
			var wrong_edges: Array = flow_app.canvas.edges.slice(0, 1)
			Game.deploy_flow(flow_app.canvas.nodes, wrong_edges)
			_check(Game.check_ticket(ft).size() == 1, "half-connected flow is wrong")
		flow_app.deploy_btn.pressed.emit()
		_check(Game.check_ticket(ft).is_empty(), "flow scenario %d solvable: %s" % [i, Game.check_ticket(ft)])
		if i == 1:
			# An extra block the customer didn't ask for makes it wrong.
			var extra_block = flow_app.add_block_at_free_spot("aggregate" if not Company.FLOW_SCENARIOS[i]["transforms"].has("aggregate") else "map")
			flow_app.canvas.connect_blocks(made.values()[1], extra_block)
			Game.flows.clear()
			flow_app.deploy_btn.pressed.emit()
			var probs: Array = Game.check_ticket(ft)
			_check(probs.size() == 1 and probs[0].contains("didn't ask for"), "extra block is wrong: %s" % [probs])
			flow_app.canvas.remove_block(extra_block)
	_check(Company.FLOW_BLOCKS.size() == 11, "11 flow blocks")
	_check(Company.FLOW_SCENARIOS.any(func(sc): return sc["transforms"].size() == 2), "some flows need two transforms")
	_check(ft_text_ok, "flow tickets list the 3 steps")
	# Selecting a wire and deleting it.
	flow_app.canvas.clear_all()
	var w1 = flow_app.add_block_at_free_spot("database")
	var w2 = flow_app.add_block_at_free_spot("filter")
	_check(flow_app.canvas.edges.size() == 1, "new block auto-connects to the selected one")
	flow_app.canvas.select_edge(flow_app.canvas.edges[0])
	flow_app.canvas.delete_selected()
	_check(flow_app.canvas.edges.is_empty() and flow_app.canvas.nodes.size() == 2, "a wrong connection can be deleted")
	flow_app.canvas.select(w1)
	flow_app.label_option.select(2)
	flow_app.label_option.item_selected.emit(2)
	_check(w1["label"] == Company.CLIENTS[1], "client picked from the list")
	flow_app.canvas.select(null)
	_check(Game.deploy_flow([], []) != "", "empty flow rejected")
	flow_app.canvas.clear_all()
	var lone = flow_app.add_block_at_free_spot("database")
	var lake = flow_app.add_block_at_free_spot("warehouse")
	_check(not flow_app.canvas.connect_blocks(lake, lone), "can't connect out of a destination")
	flow_app.canvas.connect_blocks(lone, lake)
	_check(Game.deploy_flow(flow_app.canvas.nodes, flow_app.canvas.edges) != "", "unnamed source rejected")

	# 11. Pause menu stops the game; save and load keep progress.
	Game.running = true
	main.pause_menu.open()
	_check(get_tree().paused and main.pause_menu.visible, "pause menu pauses the game")
	Game.spawn_ticket("account", false)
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
	_check(Game.continue_game() and Game.shift == Game.Shift.OFF and Game.xp == 42 and is_equal_approx(Game.money_cents, 1.5) and Game.owned_items.has("cat"), "save and load progress")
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

	# 9. Email: phishing report rewards, clicking costs, impostor tickets.
	Game.xp = 50
	Game.money_cents = 10.0
	var ph: Dictionary = Game.spawn_email("phish")
	_check(Game.unread_email_count() > 0 and screen._icons.has("email"), "phishing email arrives")
	Game.report_email(ph)
	_check(ph["state"] == "reported" and Game.xp == 50 + Game.PHISH_REPORT_XP, "reporting phishing gives XP")
	var ph2: Dictionary = Game.spawn_email("phish")
	Game.click_email_button(ph2)
	_check(ph2["state"] == "clicked" and Game.xp < 50 + Game.PHISH_REPORT_XP, "clicking phishing costs XP")
	var wk: Dictionary = Game.spawn_email("work")
	var xp_before := Game.xp
	Game.report_email(wk)
	_check(Game.xp < xp_before, "reporting a real email is a false alarm")
	screen.open_app("email")
	screen.email.select_email(wk)
	_check(screen.email.is_visible_in_tree(), "email app opens")
	screen.close_app("email")
	var imp = Game.spawn_ticket("account", true)
	_check(imp.impostor and not imp.sender.ends_with("@nimbus-corp.com"), "impostor ticket has a fake sender")
	_check(Game.report_suspicious(imp) and imp.status == Ticket.Status.REPORTED, "reporting an impostor works")
	var real = Game.spawn_ticket("account", false)
	_check(not Game.report_suspicious(real) and real.is_open(), "reporting a real request is a false alarm")

	# 10. Phishing comes as a ticket; friend mail invites you to Byte Chase.
	var ph_t = Game.spawn_ticket("phish")
	_check(ph_t.impostor and not ph_t.phish.is_empty() and not ph_t.sender.ends_with("@nimbus-corp.com"), "phishing ticket")
	hd.select_ticket(ph_t)
	_check(hd.bait_btn.visible and hd.report_btn.visible and not hd.reply_btn.visible, "phishing ticket shows its bait + Report fake")
	xp_before = Game.xp
	hd.bait_btn.pressed.emit()
	_check(ph_t.status == Ticket.Status.FAILED and Game.xp < xp_before, "clicking the phishing button is an incident")
	var ph_t2 = Game.spawn_ticket("phish")
	_check(Game.report_suspicious(ph_t2) and ph_t2.status == Ticket.Status.REPORTED, "reporting a phishing ticket works")
	for i in 20:
		_check(Game.spawn_email()["kind"] != "phish", "no phishing in the inbox") if i == 19 else Game.spawn_email()
	Game.clear_invite()
	var fm: Dictionary = Game.spawn_email("friend")
	_check(Game.game_invite == Game.FRIEND_NAME and screen.arcade.online_btn.text.contains(Game.FRIEND_NAME) and not screen.arcade.online_btn.disabled, "friend invite shows Play online")
	Game.click_email_button(fm)
	_check(screen.current_app == "arcade", "invite button opens Byte Chase")
	screen.arcade.online_btn.pressed.emit()
	_check(screen.arcade.online and screen.arcade.state == "ready" and Game.game_invite.is_empty(), "online game starts")
	var arc = screen.arcade
	arc.state = "play"
	var left: int = arc.packets_left()
	for i in 300:
		arc.step(1.0 / 30.0)
	_check(arc.packets_left() < left and arc.friend_score > 0, "friend robot collects packets")
	arc.start(false)
	arc.state = "play"
	arc.player["want"] = Vector2i.LEFT
	for i in 60:
		arc.step(1.0 / 30.0)
	_check(arc.score > 0 or arc.lives < 3, "player moves and eats packets")
	screen.close_app("arcade")
	Game.buy_item("kb_retro")
	Game.buy_item("mouse_trackball")
	Game.buy_item("mouse_slim")
	_check(Game.placed_in_group("keyboard") == "kb_retro" and Game.placed_in_group("mouse") == "mouse_slim" and not Game.placed_items.has("mouse_trackball"), "one keyboard and one mouse on the desk")
	Game.buy_item("mon_webcam")
	Game.buy_item("mon_sticky")
	await get_tree().process_frame
	_check(main.desk_items.views.has("mon_webcam") and main.desk_items.views.has("mon_sticky"), "monitor add-ons show on the monitor")
	Game.buy_item("desk_marble")
	Game.buy_item("desk_glass")
	_check(Game.placed_in_group("desk") == "desk_glass" and not Game.placed_items.has("desk_marble"), "one desk design at a time")
	screen.open_app("settings")
	screen.settings_app.wallpaper_buttons["aurora"].pressed.emit()
	_check(Settings.wallpaper == "aurora" and screen.wallpaper.current() == "aurora", "Settings app changes the desktop background")
	Settings.set_wallpaper("nimbus")
	screen.close_app("settings")
	_check(Game.price_of("rgb_keyboard") == 0.0 and Game.buy_item("rgb_keyboard") == "" and Game.placed_items.has("rgb_mouse") == false, "RGB keyboard is free while developing")

	print("SMOKE TEST: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		push_error("FAILED: " + what)
	print(("  ok   " if ok else "  FAIL ") + what)
