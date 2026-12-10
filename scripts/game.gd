## Global game state (autoload named "Game").
## Owns the ticket queue, the accounts the player created, and XP.
extends Node

const Company = preload("res://scripts/company.gd")
const Ticket = preload("res://scripts/ticket.gd")

signal ticket_added(ticket)
signal ticket_changed(ticket)
signal accounts_changed
signal xp_changed(xp: int, delta: int)

# --- Tuning (all times in seconds). Change these to make the game easier or harder. ---
const FIRST_TICKET_DELAY := 5.0  # So you don't wait a full minute for the first one.
const TICKET_INTERVAL_MIN := 60.0  # New ticket every 1-2 minutes.
const TICKET_INTERVAL_MAX := 120.0
const SOLVE_TIME_MIN := 120.0  # Each ticket must be solved within 2-3 minutes.
const SOLVE_TIME_MAX := 180.0
const XP_SOLVED := 10
const XP_WRONG := -5
const XP_EXPIRED := -5

## XP needed for each rank. Only "Junior" is playable for now; the others are just labels.
const RANKS := [
	{"name": "Junior", "xp": 0},
	{"name": "Mid", "xp": 100},
	{"name": "Senior", "xp": 300},
]

var xp := 0
var tickets: Array = []  # Array of Ticket, newest last.
var accounts: Array[Dictionary] = []
var running := true
var next_ticket_in := FIRST_TICKET_DELAY
var _next_id := 1001


func _process(delta: float) -> void:
	if not running:
		return
	next_ticket_in -= delta
	if next_ticket_in <= 0.0:
		spawn_ticket()
	for t in tickets:
		if t.is_open():
			t.time_left -= delta
			if t.time_left <= 0.0:
				_expire(t)


# ---------------------------------------------------------------- tickets

func spawn_ticket():
	next_ticket_in = randf_range(TICKET_INTERVAL_MIN, TICKET_INTERVAL_MAX)
	var t := Ticket.new()
	t.id = _next_id
	_next_id += 1
	t.first_name = Company.FIRST_NAMES.pick_random()
	t.last_name = Company.LAST_NAMES.pick_random()
	t.department = Company.department_list().pick_random()
	t.apps = ["mail"]
	var extra: Array = Company.DEPARTMENTS[t.department].duplicate()
	extra.shuffle()
	for i in randi_range(1, mini(2, extra.size())):
		t.apps.append(extra[i])
	t.time_limit = randf_range(SOLVE_TIME_MIN, SOLVE_TIME_MAX)
	t.time_left = t.time_limit
	t.add_message(t.requester(), (
		"Hello IT team,\n\nI'm %s and I just joined the %s team. "
		+ "Could you please create my company account so I can access the apps we use? "
		+ "I will need these saved as bookmarks:\n\n    %s\n\nThank you!"
	) % [t.requester(), t.department, Company.app_names(t.apps)])
	tickets.append(t)
	ticket_added.emit(t)
	return t


func open_ticket_count() -> int:
	var n := 0
	for t in tickets:
		if t.is_open():
			n += 1
	return n


## Returns a list of problems. An empty list means the ticket is solved correctly.
func check_ticket(t) -> Array[String]:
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
	var missing: Array[String] = []
	for app in t.apps:
		if not account["bookmarks"].has(app):
			missing.append(app)
	var extra: Array[String] = []
	for app in account["bookmarks"]:
		if not t.apps.has(app):
			extra.append(app)
	if not missing.is_empty():
		problems.append("I can't find these bookmarks: %s." % Company.app_names(missing))
	if not extra.is_empty():
		problems.append("I got bookmarks I shouldn't have access to: %s." % Company.app_names(extra))
	return problems


func resolve_ticket(t) -> bool:
	if not t.is_open():
		return false
	var problems := check_ticket(t)
	t.add_message("You", "Hi %s, your account %s is ready. Your bookmarks are saved in the browser." % [t.first_name, t.expected_email()])
	if problems.is_empty():
		t.status = Ticket.Status.SOLVED
		t.add_message(t.requester(), "Everything works, thanks a lot!")
		_add_xp(XP_SOLVED)
	else:
		t.status = Ticket.Status.FAILED
		t.add_message(t.requester(), "Hmm, something is wrong:\n- " + "\n- ".join(problems))
		_add_xp(XP_WRONG)
	ticket_changed.emit(t)
	return problems.is_empty()


func _expire(t) -> void:
	t.time_left = 0.0
	t.status = Ticket.Status.EXPIRED
	t.add_message(t.requester(), "Nobody answered in time. I'm escalating this to your manager.")
	_add_xp(XP_EXPIRED)
	ticket_changed.emit(t)


# ---------------------------------------------------------------- accounts

## Creates an account. Returns "" on success, or an error message for the form.
func create_account(first: String, last: String, username: String, department: String, bookmarks: Array) -> String:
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
	var typed: Array[String] = []
	for b in bookmarks:
		typed.append(b)
	accounts.append({
		"first": first,
		"last": last,
		"email": email,
		"department": department,
		"bookmarks": typed,
	})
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


# ---------------------------------------------------------------- XP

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


## Clears everything (used by tests and a future "new shift" button).
func reset() -> void:
	xp = 0
	tickets.clear()
	accounts.clear()
	next_ticket_in = FIRST_TICKET_DELAY
	_next_id = 1001
