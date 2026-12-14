## Global game state (autoload named "Game").
## Owns the ticket queue, the accounts and charts the player made, and XP.
extends Node

const Company = preload("res://scripts/company.gd")
const Ticket = preload("res://scripts/ticket.gd")
const MailData = preload("res://scripts/mail_data.gd")

signal ticket_added(ticket)
signal ticket_changed(ticket)
signal accounts_changed
signal charts_changed
signal xp_changed(xp: int, delta: int)
signal mid_said(text: String)
signal money_changed(cents: float)
signal items_changed
signal shift_changed
signal email_added(mail: Dictionary)
signal emails_changed

# --- Tuning (times in seconds). Change these to make the game easier or harder. ---
const FIRST_TICKET_DELAY := 5.0
const TICKET_INTERVAL := 60.0  # A new ticket every minute. The player never sees this timer.
const MID_NAME := "Farid (Mid)"
const AUTO_REPLY_LIMIT := 30.0  # Send the auto-reply within this many seconds of a ticket arriving...
const MISSED_AUTO_REPLY_FACTOR := 0.5  # ...or the XP you earn from that ticket is halved.
const DIRECT_REPLY_MULTIPLIER := 1.25  # Replying without a Mid review: 1.25x XP won, and 1.25x XP lost if wrong.
const CENTS_PER_MINUTE := 0.5  # Wallet income for time spent playing...
const CENTS_PER_STAR := 1.0  # ...plus this much for every star on a solved ticket (5 stars = 5 cents).

## Things you can buy in the Market app. Bought items appear on the desk.
## Prices are set so the first item takes a few tickets and the whole shop takes about an hour.
const MARKET_ITEMS := {
	"cat": {"name": "Sleeping cat", "description": "A tiny cat that naps next to your keyboard.", "price": 5.0},
	"duck": {"name": "Rubber duck", "description": "Explain the problem to the duck. It always listens.", "price": 10.0},
	"headphones": {"name": "Headphones", "description": "Big comfy headphones resting on the desk.", "price": 15.0},
	"poster": {"name": "Nimbus poster", "description": "A framed company poster for the wall.", "price": 20.0},
	"clock": {"name": "Wall clock", "description": "Shows the real time. Ticks quietly.", "price": 30.0},
	"bookshelf": {"name": "Book shelf", "description": "A little wall shelf with books and a plant.", "price": 45.0},
	"monitor2": {"name": "Second monitor", "description": "A second screen to the right. Move the mouse to the right edge to look at it.", "price": 60.0},
	# Keyboards and mice: only one of each on the desk (placing one puts the other away).
	"rgb_keyboard": {"name": "RGB gaming keyboard", "description": "Mechanical keys glowing in a slow rainbow.", "price": 35.0, "group": "keyboard"},
	"kb_retro": {"name": "Retro typewriter keyboard", "description": "Cream case, round clicky keys like an old typewriter.", "price": 30.0, "group": "keyboard"},
	"kb_compact": {"name": "Compact pastel keyboard", "description": "A small white 60% board with mint, lilac and peach keys.", "price": 25.0, "group": "keyboard"},
	"kb_split": {"name": "Split ergonomic keyboard", "description": "Two halves for straight wrists, with wooden palm rests.", "price": 40.0, "group": "keyboard"},
	"rgb_mouse": {"name": "RGB gaming mouse", "description": "A gaming mouse with a glowing strip and wheel.", "price": 20.0, "group": "mouse"},
	"mouse_vertical": {"name": "Vertical mouse", "description": "Tall ergonomic mouse you hold like a handshake.", "price": 18.0, "group": "mouse"},
	"mouse_trackball": {"name": "Trackball", "description": "Roll the big red ball with your thumb. Very retro.", "price": 22.0, "group": "mouse"},
	"mouse_slim": {"name": "Slim white mouse", "description": "Flat, white and silent, with a touch surface.", "price": 15.0, "group": "mouse"},
	# Desk designs: the table itself. One at a time; putting it away brings back the old wooden desk.
	"desk_white": {"name": "White studio desk", "description": "Clean white top with a thin steel edge.", "price": 40.0, "group": "desk"},
	"desk_walnut": {"name": "Dark walnut desk", "description": "Rich dark wood with a deep grain.", "price": 45.0, "group": "desk"},
	"desk_bamboo": {"name": "Bamboo desk", "description": "Light bamboo strips. Calm and natural.", "price": 35.0, "group": "desk"},
	"desk_glass": {"name": "Glass desk", "description": "Smoked glass top with a soft blue edge light.", "price": 55.0, "group": "desk"},
	"desk_gaming": {"name": "Gaming desk", "description": "Carbon black top with an RGB strip along the front.", "price": 60.0, "group": "desk"},
	"desk_marble": {"name": "Marble desk", "description": "White marble with grey veins. Very fancy.", "price": 70.0, "group": "desk"},
	# Monitor add-ons: they clip onto the monitor's frame.
	"mon_webcam": {"name": "Webcam", "description": "Clips on top of the monitor. The little light blinks.", "price": 12.0, "group": "monitor"},
	"mon_lightbar": {"name": "Monitor light bar", "description": "A lamp on top of the screen that lights your desk.", "price": 28.0, "group": "monitor"},
	"mon_figure": {"name": "Robot figure", "description": "A tiny robot hanging on the side of your monitor.", "price": 10.0, "group": "monitor"},
	"mon_sticky": {"name": "Sticky notes", "description": "A few notes stuck to the monitor's edge.", "price": 3.0, "group": "monitor"},
}
## While developing: everything in the Market costs 0. Set to false for the real prices above.
var dev_free := true

## Music albums for the player in the taskbar tray. Real songs, all CC0 (public domain) from
## OpenGameArt.org, so they are free to use in a Steam game. Sources: audio/music/LICENSES.md.
const ALBUMS := {
	"album_slow": {
		"name": "Lo-Fi and Chill", "genre": "Slow", "artist": "Holizna", "price": 15.0,
		"description": "Soft lo-fi beats for calm, focused work.",
		"tracks": [
			{"title": "First Snow", "file": "res://audio/music/slow_first_snow.ogg", "artist": "Holizna"},
			{"title": "Laundry On The Wire", "file": "res://audio/music/slow_laundry_on_the_wire.ogg", "artist": "Holizna"},
			{"title": "Keeping Cool", "file": "res://audio/music/slow_keeping_cool.ogg", "artist": "Holizna"},
			{"title": "Windows Down", "file": "res://audio/music/slow_windows_down.ogg", "artist": "Holizna"},
			{"title": "2 Hour Delay", "file": "res://audio/music/slow_2_hour_delay.ogg", "artist": "Holizna"},
		],
	},
	"album_generic": {
		"name": "Happy Electronic", "genre": "Generic", "artist": "Holizna", "price": 25.0,
		"description": "Bright, upbeat electronic pop. Good for a busy queue.",
		"tracks": [
			{"title": "Back In The 80s", "file": "res://audio/music/generic_back_in_the_80s.ogg", "artist": "Holizna"},
			{"title": "A Small Town On Pluto", "file": "res://audio/music/generic_small_town_on_pluto.ogg", "artist": "Holizna"},
			{"title": "Happy Dance", "file": "res://audio/music/generic_happy_dance.ogg", "artist": "Holizna"},
			{"title": "Bouncing", "file": "res://audio/music/generic_bouncing.ogg", "artist": "Holizna"},
			{"title": "Love Love Love", "file": "res://audio/music/generic_love_love_love.ogg", "artist": "Holizna"},
		],
	},
	"album_rock": {
		"name": "Server Room Rock", "genre": "Rock", "artist": "Various artists", "price": 40.0,
		"description": "Loud guitars and drums for when the tickets pile up.",
		"tracks": [
			{"title": "Action Track", "file": "res://audio/music/rock_action_track.ogg", "artist": "LushoGames"},
			{"title": "Punk Rock Metal", "file": "res://audio/music/rock_punk_rock_metal.ogg", "artist": "Madworld Games"},
			{"title": "Epic Rock Battle Theme", "file": "res://audio/music/rock_epic_rock_battle.ogg", "artist": "HydroGene"},
			{"title": "Fight for Better Future", "file": "res://audio/music/rock_fight_for_better_future.ogg", "artist": "nene"},
			{"title": "Fast Cheerful Punk Rock", "file": "res://audio/music/rock_fast_cheerful_punk.ogg", "artist": "annandistance"},
		],
	},
}

## Scoring per ticket type. The solve clock starts when you open the ticket.
##   five / four: solved within this many seconds = 5 / 4 stars.
##   slower: the customer gives a random 2-3 stars.
## Ticket clocks stop while a help note is on screen (help_showing).
##   xp_per_star: XP for each star. wrong: XP for a wrong final reply.
##   A Mid-confirmed ticket earns the normal amount; a direct reply earns DIRECT_REPLY_MULTIPLIER times it.
const SCORING := {
	"account": {"five": 60.0, "four": 100.0, "xp_per_star": 2, "wrong": -5},
	"chart": {"five": 75.0, "four": 120.0, "xp_per_star": 3, "wrong": -6},
	"flow": {"five": 120.0, "four": 180.0, "xp_per_star": 4, "wrong": -8},
}

var help_showing := false  # Set by the screen while a help note is shown: ticket clocks stop.
var save_path := "user://save.json"  # Tests use a different file.
const AUTOSAVE_EVERY := 30.0

const AUTO_REPLY := "Thanks for contacting IT support. We will solve your problem and get back to you."

## XP needed for each rank. Only "Junior" is playable for now; the others are just labels.
const RANKS := [
	{"name": "Junior", "xp": 0},
	{"name": "Mid", "xp": 100},
	{"name": "Senior", "xp": 300},
]

var xp := 0
var tickets: Array = []  # Array of Ticket, oldest first.
var accounts: Array[Dictionary] = []
var charts: Array[Dictionary] = []  # {"source", "tag", "type", "period"}
var flows: Array[Dictionary] = []  # Deployed flows: {"nodes": [{id, type, label}], "edges": [[from, to]]}
var money_cents := 0.0
var owned_items: Array[String] = []
var placed_items: Array[String] = []  # Owned items currently on the desk.
var seen_tutorials: Array[String] = []  # Help already shown: "desktop", "account", "chart", "flow".
var play_time := 0.0  # Seconds played; every full minute pays CENTS_PER_MINUTE.
var running := false  # Turned on by the game scene; off in the main menu.

## Work shift. Tickets, ticket clocks and the per-minute pay only run while ON.
## OFF: the game just started, you can look around. BREAK: no new tickets, open tickets wait.
enum Shift { OFF, ON, BREAK }
var shift := Shift.OFF
var shift_time := 0.0  # Seconds worked in this shift (breaks don't count).

## Email inbox. Each mail: {id, kind ("phish"/"work"/"manager"), from_name, from_addr, subject,
## body, button, tell, state ("new"/"read"/"reported"/"clicked"), deleted}
const EMAIL_FIRST := 20.0  # Seconds into the shift for the first email.
const EMAIL_EVERY := Vector2(100.0, 170.0)  # Then one every this many seconds (random).
const FRIEND_CHANCE := 0.4  # Share of emails that are a friend asking you to play.
const PHISH_TICKET_CHANCE := 0.2  # Share of tickets that are phishing (after the first account ticket).
const FRIEND_NAME := "Kamran"
const PHISH_REPORT_XP := 5
const PHISH_REPORT_CENTS := 2.0
var emails: Array[Dictionary] = []
var next_email_in := EMAIL_FIRST
var game_invite := ""  # Friend waiting to play the arcade game with you ("" = nobody).
signal game_invite_changed
## Someone clicked "Play" on a friend's invite: the screen opens the arcade online.
signal play_online_requested(friend: String)
var _mail_id := 1
var _mail_bag: Array = []  # Templates not used yet this game, so mails don't repeat too soon.
var show_rules_on_start := true  # New game: show the rules. Continue: skip them.
var _autosave_in := AUTOSAVE_EVERY
var next_ticket_in := FIRST_TICKET_DELAY
var _next_id := 1001


func _process(delta: float) -> void:
	if not running:
		return
	_autosave_in -= delta
	if _autosave_in <= 0.0:
		_autosave_in = AUTOSAVE_EVERY
		save_progress()
	if shift != Shift.ON:
		return  # Off shift or on a break: nothing comes in and no clock runs.
	shift_time += delta
	play_time += delta
	if play_time >= 60.0:
		play_time -= 60.0
		add_money(CENTS_PER_MINUTE)
	next_ticket_in -= delta
	if next_ticket_in <= 0.0:
		spawn_ticket()
	next_email_in -= delta
	if next_email_in <= 0.0:
		next_email_in = randf_range(EMAIL_EVERY.x, EMAIL_EVERY.y)
		spawn_email()
	if help_showing:
		return  # Reading help doesn't count against the player.
	for t in tickets:
		if not t.is_open():
			continue
		t.age += delta
		if t.status == Ticket.Status.IN_PROGRESS:
			t.elapsed += delta
		if not t.auto_replied and not t.auto_reply_missed and t.age > AUTO_REPLY_LIMIT:
			t.auto_reply_missed = true
			ticket_changed.emit(t)


# ---------------------------------------------------------------- shift

## Starts the shift (first ticket a few seconds later), or comes back from a break.
func start_shift() -> void:
	if shift == Shift.ON:
		return
	if shift == Shift.OFF:
		shift_time = 0.0
		next_ticket_in = FIRST_TICKET_DELAY
		next_email_in = EMAIL_FIRST
		if not emails.any(func(m): return m.get("tag", "") == "welcome"):
			send_manager_mail("welcome")
	shift = Shift.ON
	shift_changed.emit()


func take_break() -> void:
	if shift != Shift.ON:
		return
	shift = Shift.BREAK
	shift_changed.emit()


func on_shift() -> bool:
	return shift == Shift.ON


# ---------------------------------------------------------------- email

## A random new email: phishing or a normal work email. kind "" = random.
func spawn_email(kind := "") -> Dictionary:
	if kind.is_empty():
		kind = "friend" if randf() < FRIEND_CHANCE and game_invite.is_empty() else "work"
	var pool: Array = {"phish": MailData.PHISH, "friend": MailData.FRIEND}.get(kind, MailData.WORK)
	var fresh := pool.filter(func(m): return not _mail_bag.has(m["subject"]))
	if fresh.is_empty():
		for m in pool:
			_mail_bag.erase(m["subject"])
		fresh = pool
	var tpl: Dictionary = fresh.pick_random()
	_mail_bag.append(tpl["subject"])
	var mail := tpl.duplicate()
	mail["kind"] = kind
	if kind == "friend":
		game_invite = FRIEND_NAME
		game_invite_changed.emit()
	return _add_mail(mail)


func send_manager_mail(tag: String) -> Dictionary:
	var tpl: Dictionary = MailData.MANAGER[tag]
	return _add_mail({"kind": "manager", "tag": tag, "from_name": MailData.MANAGER_NAME, "from_addr": MailData.MANAGER_ADDR,
		"subject": tpl["subject"], "body": tpl["body"], "button": ""})


func _add_mail(mail: Dictionary) -> Dictionary:
	mail["id"] = _mail_id
	_mail_id += 1
	mail["state"] = "new"
	mail["deleted"] = false
	if not mail.has("tell"):
		mail["tell"] = ""
	emails.append(mail)
	email_added.emit(mail)
	emails_changed.emit()
	return mail


func unread_email_count() -> int:
	return emails.filter(func(m): return m["state"] == "new" and not m["deleted"]).size()


func read_email(mail: Dictionary) -> void:
	if mail["state"] == "new":
		mail["state"] = "read"
		emails_changed.emit()


## Clicking the button inside an email. Returns what happened (shown to the player).
func click_email_button(mail: Dictionary) -> String:
	read_email(mail)
	if mail["kind"] == "friend":
		play_online_requested.emit(FRIEND_NAME)
		return "Opening Byte Chase..."
	if mail["kind"] != "phish":
		return "Done."
	if mail["state"] == "clicked":
		return "You already clicked it..."
	mail["state"] = "clicked"
	_add_xp(INCIDENT_XP)
	add_money(-INCIDENT_CENTS)
	incident.emit("You clicked a phishing email  (%d XP, -%s)" % [INCIDENT_XP, format_money(INCIDENT_CENTS)])
	emails_changed.emit()
	send_manager_mail("incident")
	return "⚠ That was phishing! Security had to reset your password and scan your PC. %d XP, -%s.\nWhy it was fake: %s" % [
		INCIDENT_XP, format_money(INCIDENT_CENTS), mail["tell"]]


## "Report phishing". Right = reward, wrong (a real email) = small XP loss.
func report_email(mail: Dictionary) -> String:
	read_email(mail)
	if mail["state"] in ["reported", "clicked"]:
		return "Already handled."
	if mail["kind"] == "phish":
		mail["state"] = "reported"
		_add_xp(PHISH_REPORT_XP)
		add_money(PHISH_REPORT_CENTS)
		emails_changed.emit()
		if not emails.any(func(m): return m.get("tag", "") == "good_catch"):
			send_manager_mail("good_catch")
		return "Good catch! Reported to Security. +%d XP, +%s.\nWhat gave it away: %s" % [PHISH_REPORT_XP, format_money(PHISH_REPORT_CENTS), mail["tell"]]
	_add_xp(FALSE_ALARM_XP)
	emails_changed.emit()
	return "False alarm: this email really is from %s. %d XP." % [mail["from_addr"], FALSE_ALARM_XP]


## The friend's game invite was used (or you played with them).
func clear_invite() -> void:
	if not game_invite.is_empty():
		game_invite = ""
		game_invite_changed.emit()


## Clicking the bait button in a phishing ticket ("Buy now with one click"...).
func click_phish_ticket(t) -> void:
	if not t.is_open():
		return
	mark_opened(t)
	_security_incident(t, "You clicked \"%s\" in a phishing message from %s. %s" % [t.phish["button"], t.sender, t.phish["tell"]])
	ticket_changed.emit(t)


func delete_email(mail: Dictionary) -> void:
	read_email(mail)
	mail["deleted"] = true
	emails_changed.emit()


# ---------------------------------------------------------------- tickets

## Fake senders that look a bit like Nimbus Corp (all made up).
const FAKE_DOMAINS := ["nimbus-c0rp.com", "nimbuscorp-support.net", "nimbus-corp.co", "quickmail.example"]
const IMPOSTOR_CHANCE := 0.25  # Share of account requests that are fake (never the very first one).
const HR_SENDER := "hr@nimbus-corp.com"  # Real account requests come through HR.
## Mistakes cost you.
const INCIDENT_XP := -15  # Account created for a stranger, or a phishing link clicked.
const INCIDENT_CENTS := 5.0
const REPORT_XP := 8  # Correctly reporting a fake request.
const REPORT_CENTS := 3.0
const FALSE_ALARM_XP := -3  # Reporting a real request as fake.
const WRONG_DEPT_CENTS := 2.0  # Account in the wrong department = they could see the wrong data.

signal incident(text: String)  # A security incident happened (shown as a red alert).


func spawn_ticket(kind := "", impostor = null):
	next_ticket_in = TICKET_INTERVAL
	if kind.is_empty():
		kind = ["account", "chart", "flow"].pick_random()
		if seen_tutorials.has("account") and randf() < PHISH_TICKET_CHANCE:
			kind = "phish"
	var t := Ticket.new()
	t.id = _next_id
	_next_id += 1
	t.kind = kind
	t.first_name = Company.FIRST_NAMES.pick_random()
	t.last_name = Company.LAST_NAMES.pick_random()
	t.department = Company.department_list().pick_random()
	if kind == "phish":
		var tpl: Dictionary = MailData.PHISH.pick_random()
		t.phish = tpl
		t.impostor = true
		t.first_name = tpl["from_name"]
		t.last_name = ""
		t.department = "Outside"
		t.sender = tpl["from_addr"]
		t.add_message(tpl["from_name"], tpl["body"])
	elif kind == "flow":
		t.flow_scenario = randi() % Company.FLOW_SCENARIOS.size()
		var sc: Dictionary = Company.FLOW_SCENARIOS[t.flow_scenario]
		t.department = sc["department"]
		t.add_message(t.requester(), (
			"Hi IT team,\n\nI'm %s from %s. %s Could you build this pipeline in Flow Studio?\n\n    %s\n\nThanks!"
		) % [t.requester(), t.department, sc["why"], "\n    ".join(Company.flow_recipe_lines(sc))])
	elif kind == "chart":
		var st := Company.random_source_tag()
		t.chart_source = st[0]
		t.chart_tag = st[1]
		t.chart_type = Company.CHART_TYPES.pick_random()
		# About 1 in 3 customers don't mention a period: then "Default" is expected.
		t.chart_period = "Default" if randf() < 0.33 else Company.PERIODS.slice(1).pick_random()
		var details := "    Source: %s\n    Data tag: %s\n    Chart type: %s" % [t.chart_source, t.chart_tag, t.chart_type]
		if t.chart_period != "Default":
			details += "\n    Period: last %s" % t.chart_period
		t.add_message(t.requester(), (
			"Hi IT team,\n\nI'm %s from %s. For my report I need a %s chart. "
			+ "Could you build it in the Charts app?\n\n%s\n\nThanks!"
		) % [t.requester(), t.department, t.chart_type.to_lower(), details])
	else:
		if impostor == null:
			impostor = seen_tutorials.has("account") and randf() < IMPOSTOR_CHANCE
		t.impostor = impostor
		if t.impostor:
			t.sender = "%s.%s@%s" % [t.first_name.to_lower(), t.last_name.to_lower(), FAKE_DOMAINS.pick_random()]
			t.add_message(t.requester(), [
				"Hi!!\n\nI'm %s, new in %s. My manager is travelling so HR can't do it. Please create my account RIGHT NOW, it's very urgent, the CEO is waiting!\n\nThanks",
				"Hello IT,\n\nThis is %s from %s. I lost access and need a new account today. Please skip the usual HR steps, I'm in a hurry.\n\nRegards",
				"Dear helpdesk,\n\nI am %s, I will start in %s soon. Please make my account now and send the password to this email address.\n\nThank you",
			].pick_random() % [t.requester(), t.department])
		else:
			t.sender = HR_SENDER
			t.add_message(t.requester(), (
				"Hello IT team,\n\nI'm %s and I just joined the %s team. "
				+ "Could you please create my company account so I can access the apps we use?\n\nThank you!\n\n(Sent through the HR portal)"
			) % [t.requester(), t.department])
	if t.sender.is_empty():
		t.sender = t.expected_email()
	tickets.append(t)
	ticket_added.emit(t)
	return t


func open_ticket_count() -> int:
	var n := 0
	for t in tickets:
		if t.is_open():
			n += 1
	return n


## Opening a ticket starts its hidden solve clock.
func mark_opened(t) -> void:
	if t.status == Ticket.Status.NEW:
		t.status = Ticket.Status.IN_PROGRESS
		t.elapsed = 0.0
		ticket_changed.emit(t)


func can_auto_reply(t) -> bool:
	return t.is_open() and not t.auto_replied and not t.auto_reply_missed


## Sends the standard auto-reply. Must happen within AUTO_REPLY_LIMIT seconds of the ticket arriving.
func send_auto_reply(t) -> void:
	if not can_auto_reply(t):
		return
	t.auto_replied = true
	t.add_message("You", AUTO_REPLY)
	ticket_changed.emit(t)


## Returns a list of problems. An empty list means the work is correct.
func check_ticket(t) -> Array[String]:
	if t.kind == "chart":
		return _check_chart(t)
	if t.kind == "flow":
		return _check_flow(t)
	return _check_account(t)


func _check_account(t) -> Array[String]:
	var problems: Array[String] = []
	var account := find_account(t.expected_email())
	if account.is_empty():
		var by_name := _find_account_by_name(t.first_name, t.last_name)
		if by_name.is_empty():
			problems.append("I still can't log in. Is my account created?")
			return problems
		problems.append("My login address is wrong. It should be %s, not %s." % [t.expected_email(), by_name["email"]])
		account = by_name
	if account["first"].to_lower() != t.first_name.to_lower() or account["last"].to_lower() != t.last_name.to_lower():
		problems.append("My name on the account is spelled wrong.")
	if account["department"] != t.department:
		problems.append("My account says %s, but I work in %s." % [account["department"], t.department])
	return problems


func _check_chart(t) -> Array[String]:
	var problems: Array[String] = []
	var same_tag: Array = charts.filter(func(c): return c["source"] == t.chart_source and c["tag"] == t.chart_tag)
	if same_tag.is_empty():
		var other_source: Array = charts.filter(func(c): return c["tag"] == t.chart_tag)
		if not other_source.is_empty():
			problems.append("That chart uses source %s, but my data is in %s." % [other_source[-1]["source"], t.chart_source])
		else:
			problems.append("I don't see any chart made from %s." % t.full_tag())
		return problems
	var last: Dictionary = same_tag[-1]
	for c in same_tag:
		if c["type"] == t.chart_type and c["period"] == t.chart_period:
			return problems
	if last["type"] != t.chart_type:
		problems.append("I asked for a %s chart, not a %s chart." % [t.chart_type.to_lower(), last["type"].to_lower()])
	if last["period"] != t.chart_period:
		var wanted: String = "the default period" if t.chart_period == "Default" else "the last " + t.chart_period
		var got: String = "the default period" if last["period"] == "Default" else "the last " + last["period"]
		problems.append("The chart shows %s, but I needed %s." % [got, wanted])
	return problems


## A flow must match exactly what the customer asked: the same blocks (with the same names),
## connected the same way. Extra blocks or connections make it wrong.
func _check_flow(t) -> Array[String]:
	var problems: Array[String] = []
	var chains: Array = [Company.flow_chain(Company.FLOW_SCENARIOS[t.flow_scenario])]
	if flows.is_empty():
		problems.append("I don't see any deployed flow. Did you press Deploy?")
		return problems
	for f in flows:
		if _flow_problems(f, chains).is_empty():
			return problems
	return _flow_problems(flows[-1], chains)


func _flow_key(type: String, label: String) -> String:
	return type + "|" + label.strip_edges().to_lower()


func _flow_problems(f: Dictionary, chains: Array) -> Array[String]:
	var problems: Array[String] = []
	# Required blocks and connections, from the scenario's chains.
	var want_nodes := {}
	var want_edges := {}
	for chain in chains:
		for i in chain.size():
			want_nodes[_flow_key(chain[i][0], chain[i][1])] = chain[i]
			if i > 0:
				want_edges[_flow_key(chain[i - 1][0], chain[i - 1][1]) + ">" + _flow_key(chain[i][0], chain[i][1])] = true
	# What the player deployed.
	var key_of := {}
	var have_nodes := {}
	var extra: Array[String] = []
	for n in f["nodes"]:
		var need: String = Company.FLOW_BLOCKS[n["type"]]["label"]
		var k := _flow_key(n["type"], n["label"] if need != "" else "")
		key_of[n["id"]] = k
		if have_nodes.has(k) or not want_nodes.has(k):
			extra.append(Company.flow_step_text([n["type"], n["label"] if need != "" else ""]))
		have_nodes[k] = true
	var have_edges := {}
	for e in f["edges"]:
		have_edges[key_of.get(e[0], "?") + ">" + key_of.get(e[1], "?")] = true
	var missing: Array[String] = []
	for k in want_nodes:
		if not have_nodes.has(k):
			missing.append(Company.flow_step_text(want_nodes[k]))
	if not missing.is_empty():
		problems.append("These blocks are missing: %s." % ", ".join(missing))
	if not extra.is_empty():
		problems.append("There are blocks I didn't ask for: %s." % ", ".join(extra))
	if missing.is_empty() and extra.is_empty():
		var wrong_links := false
		for k in want_edges:
			if not have_edges.has(k):
				wrong_links = true
		for k in have_edges:
			if not want_edges.has(k):
				wrong_links = true
		if wrong_links:
			problems.append("The blocks are right, but they are not connected in the order I asked for.")
	return problems


## Saves (deploys) a flow from Flow Studio. Returns "" on success, or an error message.
func deploy_flow(nodes: Array, edges: Array) -> String:
	if nodes.is_empty():
		return "The canvas is empty. Drag blocks from the left onto it."
	if edges.is_empty():
		return "Connect the blocks first: drag from a block's right dot to the next block."
	for n in nodes:
		var need: String = Company.FLOW_BLOCKS[n["type"]]["label"]
		if need != "" and String(n["label"]).strip_edges().is_empty():
			return "Pick a %s for the %s block: click it and choose from the list below." % [need, Company.FLOW_BLOCKS[n["type"]]["name"]]
	var copy_nodes: Array = []
	for n in nodes:
		copy_nodes.append({"id": n["id"], "type": n["type"], "label": String(n["label"]).strip_edges()})
	flows.append({"nodes": copy_nodes, "edges": edges.duplicate(true)})
	return ""


## Final reply to the customer. Rated with stars by solve time if correct.
## Without a Mid review the XP (won or lost) is multiplied by DIRECT_REPLY_MULTIPLIER.
func reply_to_customer(t) -> bool:
	if t.status != Ticket.Status.IN_PROGRESS:
		return false
	var rules: Dictionary = SCORING[t.kind]
	var mult := 1.0 if t.reviewed else DIRECT_REPLY_MULTIPLIER
	t.add_message("You", "Hi %s, it's done. Please check and let us know if anything is missing." % t.first_name)
	if t.impostor and not _find_account_by_name(t.first_name, t.last_name).is_empty():
		_security_incident(t, "You made an account for a stranger: the request came from %s, not from Nimbus Corp. Their account was locked by Security." % t.sender)
		ticket_changed.emit(t)
		return false
	var problems := check_ticket(t)
	if problems.is_empty():
		_close_solved(t, mult)
	else:
		t.status = Ticket.Status.FAILED
		t.stars = 1
		t.xp_result = roundi(rules["wrong"] * mult)
		t.add_message(t.requester(), "Hmm, something is wrong:\n- " + "\n- ".join(problems) + "\nMy rating: " + Ticket.stars_text(1))
		_add_xp(t.xp_result)
		if t.kind == "account" and problems.any(func(p): return p.begins_with("My account says")):
			# Wrong department = they could open another team's files until it was fixed.
			t.cents_result = -WRONG_DEPT_CENTS
			add_money(-WRONG_DEPT_CENTS)
			t.add_message("Security", "⚠ Data leak: for a while %s could see another team's files. Fine: %s." % [t.first_name, format_money(WRONG_DEPT_CENTS)])
			incident.emit("Data leak: wrong department on #%d  (-%s)" % [t.id, format_money(WRONG_DEPT_CENTS)])
	ticket_changed.emit(t)
	return problems.is_empty()


## Ask a Mid colleague to double-check. If correct, the Mid closes the ticket and you get the
## normal star XP. If wrong, nothing is lost: the Mid says what to fix and the ticket stays open.
func request_mid_review(t) -> bool:
	if t.status != Ticket.Status.IN_PROGRESS:
		return false
	t.reviewed = true
	if t.impostor:
		var warn := "Stop! #%d came from %s. That's not our company. Report it as fake." % [t.id, t.sender]
		t.add_message(MID_NAME, warn)
		mid_said.emit(warn)
		ticket_changed.emit(t)
		return false
	var problems := check_ticket(t)
	var text: String
	if problems.is_empty():
		_close_solved(t, 1.0)
		text = "Checked #%d, all good! I replied to the customer. %s  +%d XP" % [t.id, Ticket.stars_text(t.stars), t.xp_result]
		t.conversation.insert(t.conversation.size() - 1, {"from": MID_NAME, "text": "Reviewed: correct. Sent to the customer."})
	else:
		text = "#%d is not ready yet: %s Fix it and ask me again." % [t.id, " ".join(problems)]
		t.add_message(MID_NAME, "Review notes: " + " ".join(problems))
	mid_said.emit(text)
	ticket_changed.emit(t)
	return problems.is_empty()


## Report a ticket as a fake request. Right = reward. Wrong = small XP loss, ticket stays open.
func report_suspicious(t) -> bool:
	if not t.is_open():
		return false
	if t.impostor:
		t.status = Ticket.Status.REPORTED
		t.xp_result = REPORT_XP
		t.cents_result = REPORT_CENTS
		t.add_message("Security", "Good catch! %s is not a Nimbus Corp address. Blocked.%s" % [t.sender, ("\nWhat gave it away: " + t.phish["tell"]) if t.kind == "phish" else ""])
		_add_xp(REPORT_XP)
		add_money(REPORT_CENTS)
		ticket_changed.emit(t)
		return true
	mark_opened(t)
	t.add_message("Security", "False alarm: this request came from HR (%s), so it's real. Please handle it." % t.sender)
	_add_xp(FALSE_ALARM_XP)
	ticket_changed.emit(t)
	return false


func _security_incident(t, text: String) -> void:
	t.status = Ticket.Status.FAILED
	t.stars = 0
	t.xp_result = INCIDENT_XP
	t.cents_result = -INCIDENT_CENTS
	t.add_message("Security", "⚠ Security incident! " + text + " Fine: %s." % format_money(INCIDENT_CENTS))
	_add_xp(INCIDENT_XP)
	add_money(-INCIDENT_CENTS)
	incident.emit("Security incident on #%d  (%d XP, -%s)" % [t.id, INCIDENT_XP, format_money(INCIDENT_CENTS)])
	send_manager_mail("incident")


func _close_solved(t, mult: float) -> void:
	var rules: Dictionary = SCORING[t.kind]
	t.status = Ticket.Status.SOLVED
	if t.elapsed <= rules["five"]:
		t.stars = 5
	elif t.elapsed <= rules["four"]:
		t.stars = 4
	else:
		t.stars = randi_range(2, 3)
	if t.auto_reply_missed:
		mult *= MISSED_AUTO_REPLY_FACTOR
	t.xp_result = roundi(t.stars * rules["xp_per_star"] * mult)
	t.cents_result = t.stars * CENTS_PER_STAR
	t.add_message(t.requester(), "Works perfectly, thanks! My rating: %s" % Ticket.stars_text(t.stars))
	_add_xp(t.xp_result)
	add_money(t.cents_result)


# ---------------------------------------------------------------- accounts

## Creates an account. Returns "" on success, or an error message for the form.
func create_account(first: String, last: String, username: String, department: String) -> String:
	first = first.strip_edges()
	last = last.strip_edges()
	username = username.strip_edges().to_lower()
	if first.is_empty() or last.is_empty():
		return "First and last name are required."
	if username.is_empty():
		return "Username is required."
	if username.contains("@") or username.contains(" "):
		return "Username must not contain spaces or @."
	var email := "%s@%s" % [username, Company.DOMAIN]
	if not find_account(email).is_empty():
		return "%s already exists." % email
	accounts.append({"first": first, "last": last, "email": email, "department": department})
	accounts_changed.emit()
	return ""


func delete_account(email: String) -> void:
	for i in accounts.size():
		if accounts[i]["email"] == email:
			accounts.remove_at(i)
			accounts_changed.emit()
			return


func find_account(email: String) -> Dictionary:
	for a in accounts:
		if a["email"] == email.to_lower():
			return a
	return {}


func _find_account_by_name(first: String, last: String) -> Dictionary:
	for a in accounts:
		if a["first"].to_lower() == first.to_lower() and a["last"].to_lower() == last.to_lower():
			return a
	return {}


# ---------------------------------------------------------------- charts

## Saves a chart. full_tag is "source/TAG". Returns "" on success, or an error message.
func save_chart(full_tag: String, type: String, period: String) -> String:
	var st := Company.split_full_tag(full_tag)
	if st.is_empty():
		return "Write the tag as source/TAG, for example petrolink/HBO14OIL_IMPORT."
	if not Company.DATA_SOURCES.has(st[0]):
		return "Unknown data source \"%s\"." % st[0]
	if Company.tag_info(st[0], st[1]).is_empty():
		return "Tag %s not found in source %s." % [st[1], st[0]]
	charts.append({"source": st[0], "tag": st[1], "type": type, "period": period})
	charts_changed.emit()
	return ""


# ---------------------------------------------------------------- wallet and market

func add_money(cents: float) -> void:
	money_cents = maxf(0.0, money_cents + cents)  # Fines never take you below zero.
	money_changed.emit(money_cents)


## Price of a Market item or album.
func price_of(item_id: String) -> float:
	if dev_free:
		return 0.0
	if MARKET_ITEMS.has(item_id):
		return MARKET_ITEMS[item_id]["price"]
	return ALBUMS[item_id]["price"]


## Buys a desk item or a music album. Returns "" on success, or an error message.
func buy_item(item_id: String) -> String:
	if owned_items.has(item_id):
		return "You already own this."
	var price := price_of(item_id)
	if money_cents + 0.0001 < price:
		return "Not enough money yet: you need %s more. Solve tickets to earn %s per star." % [
			format_money(price - money_cents), format_money(CENTS_PER_STAR)]
	money_cents -= price
	owned_items.append(item_id)
	if MARKET_ITEMS.has(item_id):
		_unplace_group(item_id)
		placed_items.append(item_id)  # Albums go to the music player, not the desk.
	money_changed.emit(money_cents)
	items_changed.emit()
	return ""


func place_item(item_id: String) -> void:
	if owned_items.has(item_id) and not placed_items.has(item_id):
		_unplace_group(item_id)
		placed_items.append(item_id)
		items_changed.emit()


## Only one keyboard, mouse and desk at a time: placing one puts the other of its kind away.
func _unplace_group(item_id: String) -> void:
	var group: String = MARKET_ITEMS.get(item_id, {}).get("group", "")
	if group in ["keyboard", "mouse", "desk"]:
		for other in placed_items.duplicate():
			if MARKET_ITEMS.get(other, {}).get("group", "") == group:
				placed_items.erase(other)


## Which keyboard / mouse is on the desk ("" = the standard one).
func placed_in_group(group: String) -> String:
	for id in placed_items:
		if MARKET_ITEMS.get(id, {}).get("group", "") == group:
			return id
	return ""


## Removes an accessory from the desk. You still own it and can place it again from the Market.
func put_away_item(item_id: String) -> void:
	if placed_items.has(item_id):
		placed_items.erase(item_id)
		items_changed.emit()


static func format_money(cents: float) -> String:
	return ("%.1f" % cents).trim_suffix(".0") + "¢"


# ---------------------------------------------------------------- XP

## Progress inside the current rank, 0..1, for the XP bar.
func rank_progress(value: float) -> float:
	var low := 0.0
	var high := -1.0
	for r in RANKS:
		if value >= r["xp"]:
			low = r["xp"]
		elif high < 0.0:
			high = r["xp"]
	if high < 0.0:
		return 1.0
	return clampf((value - low) / (high - low), 0.0, 1.0)


func rank_for(value: float) -> String:
	var name: String = RANKS[0]["name"]
	for r in RANKS:
		if value >= r["xp"]:
			name = r["name"]
	return name



func rank_name() -> String:
	var name: String = RANKS[0]["name"]
	for r in RANKS:
		if xp >= r["xp"]:
			name = r["name"]
	return name


func next_rank_xp() -> int:
	for r in RANKS:
		if xp < r["xp"]:
			return r["xp"]
	return -1


func _add_xp(amount: int) -> void:
	var before := xp
	xp = maxi(0, xp + amount)  # XP never goes below zero.
	xp_changed.emit(xp, xp - before)


# ---------------------------------------------------------------- save / load
# Saved: XP, wallet, accessories and play time. Tickets, accounts, charts and flows are
# part of the current shift and start fresh. (guess)

func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_progress() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"version": 1,
		"xp": xp,
		"money_cents": money_cents,
		"owned_items": owned_items,
		"placed_items": placed_items,
		"play_time": play_time,
		"seen_tutorials": seen_tutorials,
	}, "  "))


func load_progress() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary:
		return false
	reset()
	xp = int(data.get("xp", 0))
	money_cents = float(data.get("money_cents", 0.0))
	owned_items.assign(data.get("owned_items", []))
	placed_items.assign(data.get("placed_items", []))
	play_time = float(data.get("play_time", 0.0))
	seen_tutorials.assign(data.get("seen_tutorials", []))
	items_changed.emit()
	money_changed.emit(money_cents)
	return true


func new_game() -> void:
	reset()
	show_rules_on_start = true
	save_progress()
	items_changed.emit()
	money_changed.emit(money_cents)


func continue_game() -> bool:
	show_rules_on_start = false
	return load_progress()


## Clears everything (used by New Game and tests).
func reset() -> void:
	xp = 0
	tickets.clear()
	accounts.clear()
	charts.clear()
	flows.clear()
	money_cents = 0.0
	owned_items.clear()
	placed_items.clear()
	seen_tutorials.clear()
	play_time = 0.0
	_autosave_in = AUTOSAVE_EVERY
	next_ticket_in = FIRST_TICKET_DELAY
	shift = Shift.OFF
	shift_time = 0.0
	emails.clear()
	game_invite = ""
	game_invite_changed.emit()
	_mail_bag.clear()
	next_email_in = EMAIL_FIRST
	_next_id = 1001
	shift_changed.emit()
