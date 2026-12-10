## Static data about the fictional company the player works for.
## Everything here is made up for the game.
extends RefCounted

const NAME := "Nimbus Corp"
const DOMAIN := "nimbus-corp.com"

## Company apps that can be saved as bookmarks on a new account.
## Key = id used in code, value = what the player sees.
const APPS := {
	"mail": {"name": "Nimbus Mail", "url": "mail.nimbus-corp.com"},
	"crm": {"name": "ClientHub CRM", "url": "crm.nimbus-corp.com"},
	"payroll": {"name": "Payroll Portal", "url": "payroll.nimbus-corp.com"},
	"wiki": {"name": "Team Wiki", "url": "wiki.nimbus-corp.com"},
	"tasks": {"name": "TaskBoard", "url": "tasks.nimbus-corp.com"},
	"hr": {"name": "HR Portal", "url": "hr.nimbus-corp.com"},
}

## Which apps each department typically asks for (besides Mail, which everyone gets).
const DEPARTMENTS := {
	"Finance": ["payroll", "crm", "wiki"],
	"Sales": ["crm", "tasks", "wiki"],
	"Marketing": ["crm", "wiki", "tasks"],
	"HR": ["hr", "payroll", "wiki"],
	"Engineering": ["tasks", "wiki"],
	"Support": ["crm", "tasks", "wiki"],
}

const FIRST_NAMES := [
	"Aysel", "Elvin", "Nigar", "Tural", "Leyla", "Kamran", "Sevinj", "Rauf",
	"John", "Maria", "Kenji", "Anna", "Omar", "Sofia", "Lucas", "Emma",
]
const LAST_NAMES := [
	"Mammadov", "Aliyeva", "Huseynov", "Guliyeva", "Hasanov", "Ismayilova",
	"Carter", "Lopez", "Sato", "Novak", "Haddad", "Rossi", "Berg", "Silva",
]


static func app_name(app_id: String) -> String:
	return APPS[app_id]["name"]


static func app_names(app_ids: Array) -> String:
	var names: Array[String] = []
	for id in app_ids:
		names.append(app_name(id))
	return ", ".join(names)


static func department_list() -> Array:
	return DEPARTMENTS.keys()
