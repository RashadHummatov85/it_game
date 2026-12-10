## One customer ticket in the helpdesk queue.
extends RefCounted

const Company = preload("res://scripts/company.gd")

## NEW: nobody opened it yet. WAITING: opened, auto-reply not sent.
## IN_PROGRESS: auto-reply sent, the hidden solve clock is running.
enum Status { NEW, WAITING, IN_PROGRESS, SOLVED, FAILED }

var id := 0
var kind := "account"  # "account" or "chart"
var first_name := ""
var last_name := ""
var department := ""
var chart_tag := ""  # chart tickets only
var chart_type := ""  # chart tickets only
var status := Status.NEW
var elapsed := 0.0  # Seconds since the auto-reply. Hidden from the player until the end.
var reviewed := false  # True once a Mid reviewed it: no 1.25x bonus for a direct reply after that.
var stars := 0  # Customer rating, 1-5, set when solved.
var xp_result := 0
var conversation: Array[Dictionary] = []  # {"from": String, "text": String}


func requester() -> String:
	return "%s %s" % [first_name, last_name]


func subject() -> String:
	match kind:
		"chart":
			return "%s chart for %s" % [chart_type, chart_tag]
	return "Account request: %s" % requester()


func kind_name() -> String:
	return "Chart request" if kind == "chart" else "Account request"


func expected_email() -> String:
	return ("%s.%s@%s" % [first_name, last_name, Company.DOMAIN]).to_lower()


func is_open() -> bool:
	return status in [Status.NEW, Status.WAITING, Status.IN_PROGRESS]


func status_text() -> String:
	match status:
		Status.NEW:
			return "New"
		Status.WAITING:
			return "Waiting for auto-reply"
		Status.IN_PROGRESS:
			return "In progress" + (" (reviewed)" if reviewed else "")
		Status.SOLVED:
			return "Solved"
		Status.FAILED:
			return "Failed"
	return "?"


func add_message(from: String, text: String) -> void:
	conversation.append({"from": from, "text": text})


static func stars_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


static func format_time(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]
