## One customer ticket in the helpdesk queue.
extends RefCounted

const Company = preload("res://scripts/company.gd")

enum Status { OPEN, SOLVED, FAILED, EXPIRED }

var id := 0
var kind := "account_access"  # Only ticket type for now.
var first_name := ""
var last_name := ""
var department := ""
var apps: Array[String] = []  # App ids the customer asked for.
var time_limit := 150.0  # Seconds the player has to solve it.
var time_left := 150.0
var status := Status.OPEN
var conversation: Array[Dictionary] = []  # {"from": String, "text": String}
var unread := true


func requester() -> String:
	return "%s %s" % [first_name, last_name]


func subject() -> String:
	return "Access request: %s" % requester()


func expected_email() -> String:
	return ("%s.%s@%s" % [first_name, last_name, Company.DOMAIN]).to_lower()


func is_open() -> bool:
	return status == Status.OPEN


func status_text() -> String:
	match status:
		Status.OPEN:
			return "Open"
		Status.SOLVED:
			return "Solved"
		Status.FAILED:
			return "Failed"
		Status.EXPIRED:
			return "Expired"
	return "?"


func add_message(from: String, text: String) -> void:
	conversation.append({"from": from, "text": text})


static func format_time(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]
