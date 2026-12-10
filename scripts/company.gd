## Static data about the fictional company the player works for.
## Everything here is made up for the game.
extends RefCounted

const NAME := "Nimbus Corp"
const DOMAIN := "nimbus-corp.com"

const DEPARTMENTS := ["Finance", "Sales", "Marketing", "HR", "Engineering", "Support"]

const FIRST_NAMES := [
	"Aysel", "Elvin", "Nigar", "Tural", "Leyla", "Kamran", "Sevinj", "Rauf",
	"John", "Maria", "Kenji", "Anna", "Omar", "Sofia", "Lucas", "Emma",
]
const LAST_NAMES := [
	"Mammadov", "Aliyeva", "Huseynov", "Guliyeva", "Hasanov", "Ismayilova",
	"Carter", "Lopez", "Sato", "Novak", "Haddad", "Rossi", "Berg", "Silva",
]


## Data tags customers can ask to chart. Tag name -> title, labels, values.
const DATA_TAGS := {
	"SALES_Q3_REGIONS": {"title": "Q3 sales by region (k AZN)", "labels": ["Baku", "Ganja", "Sumgait", "Shaki", "Lankaran"], "values": [420, 180, 150, 90, 70]},
	"TICKETS_PER_MONTH": {"title": "Support tickets per month", "labels": ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], "values": [310, 280, 350, 400, 370, 330]},
	"WEB_VISITS_WEEK": {"title": "Website visits this week (k)", "labels": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"], "values": [12, 15, 14, 18, 21, 9, 7]},
	"BUDGET_BY_DEPT": {"title": "Budget by department (%)", "labels": ["Sales", "Eng", "Marketing", "HR", "Finance"], "values": [30, 35, 15, 8, 12]},
	"NEW_CLIENTS_2026": {"title": "New clients per quarter", "labels": ["Q1", "Q2", "Q3", "Q4"], "values": [24, 31, 38, 45]},
	"DEVICE_SHARE": {"title": "Devices used by customers (%)", "labels": ["Windows", "macOS", "Android", "iOS", "Linux"], "values": [41, 18, 22, 15, 4]},
}

const CHART_TYPES := ["Bar", "Line", "Pie"]


static func department_list() -> Array:
	return DEPARTMENTS
