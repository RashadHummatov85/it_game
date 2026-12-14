## One customer ticket in the helpdesk queue.
extends RefCounted

const Company = preload("res://scripts/company.gd")

## NEW: nobody opened it yet. IN_PROGRESS: opened, the hidden solve clock is running.
## REPORTED: you reported it as suspicious (a fake request).
enum Status { NEW, IN_PROGRESS, SOLVED, FAILED, REPORTED }

var id := 0
var kind := "account"  # "account" or "chart"
var first_name := ""
var last_name := ""
var department := ""
var chart_source := ""  # chart tickets only, e.g. "petrolink"
var chart_tag := ""  # chart tickets only, e.g. "HBO14OIL_IMPORT"
var chart_type := ""  # chart tickets only
var chart_period := ""  # chart tickets only; "Default" when the customer didn't say
var flow_scenario := -1  # flow tickets only: index in Company.FLOW_SCENARIOS
var status := Status.NEW
var sender := ""  # Email address the request came from.
var phish := {}  # Phishing tickets only: the MailData.PHISH template (button, tell...).
var impostor := false  # Account request from outside the company: report it, don't create it!
var cents_result := 0.0  # Money earned when solved (stars x Game.CENTS_PER_STAR).
var elapsed := 0.0  # Seconds since the ticket was opened. Hidden from the player until the end.
var age := 0.0  # Seconds since the ticket arrived.
var auto_replied := false
var auto_reply_missed := false  # No auto-reply within the time limit: XP from this ticket is halved.
var reviewed := false  # True once a Mid reviewed it: no 1.25x bonus for a direct reply after that.
var stars := 0  # Customer rating, 1-5, set when solved.
var xp_result := 0
var conversation: Array[Dictionary] = []  # {"from": String, "text": String}


func requester() -> String:
	return ("%s %s" % [first_name, last_name]).strip_edges()


func subject() -> String:
	match kind:
		"chart":
			return "%s chart for %s" % [chart_type, chart_tag]
		"flow":
			return "Data flow: " + Company.FLOW_SCENARIOS[flow_scenario]["title"]
		"phish":
			return phish["subject"]
	return "Account request: %s" % requester()


func full_tag() -> String:
	return "%s/%s" % [chart_source, chart_tag]


func kind_name() -> String:
	match kind:
		"chart":
			return "Chart request"
		"flow":
			return "Data flow request"
		"phish":
			return "Message"
	return "Account request"


func expected_email() -> String:
	return ("%s.%s@%s" % [first_name, last_name, Company.DOMAIN]).to_lower()


func is_open() -> bool:
	return status in [Status.NEW, Status.IN_PROGRESS]


func status_text() -> String:
	match status:
		Status.NEW:
			return "New"
		Status.IN_PROGRESS:
			return "In progress" + (" (reviewed)" if reviewed else "")
		Status.SOLVED:
			return "Solved"
		Status.FAILED:
			return "Failed"
		Status.REPORTED:
			return "Reported"
	return "?"


func add_message(from: String, text: String) -> void:
	conversation.append({"from": from, "text": text})


static func stars_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


static func format_time(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]
