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


## Data sources and their tags. Customers write "Source: petrolink", and in the Charts app
## you type "petrolink/HBO14OIL_IMPORT". All names are made up for the game.
## Each tag: title, unit, base (typical value), default_period (used when the period is "Default").
const DATA_SOURCES := {
	"petrolink": {
		"HBO14OIL_IMPORT": {"title": "Crude oil imports", "unit": "k barrels", "base": 420, "default_period": "1 month"},
		"AZB07GAS_EXPORT": {"title": "Natural gas exports", "unit": "M m3", "base": 310, "default_period": "1 year"},
	},
	"nimbuscrm": {
		"CRM22LEADS_NEW": {"title": "New sales leads", "unit": "leads", "base": 85, "default_period": "1 week"},
		"CRM05DEALS_WON": {"title": "Deals won", "unit": "deals", "base": 24, "default_period": "6 months"},
	},
	"webstat": {
		"WEB03VISITS_UNIQ": {"title": "Unique website visitors", "unit": "k visits", "base": 16, "default_period": "1 week"},
		"WEB11BOUNCE_RATE": {"title": "Website bounce rate", "unit": "%", "base": 42, "default_period": "1 day"},
	},
	"finops": {
		"FIN11CASH_FLOW": {"title": "Operating cash flow", "unit": "k AZN", "base": 650, "default_period": "1 year"},
		"FIN02OPEX_TOTAL": {"title": "Operating expenses", "unit": "k AZN", "base": 380, "default_period": "3 months"},
	},
	"helpdesk": {
		"SUP09TICKETS_OPEN": {"title": "Open support tickets", "unit": "tickets", "base": 120, "default_period": "1 day"},
		"SUP14SLA_BREACH": {"title": "SLA breaches", "unit": "tickets", "base": 9, "default_period": "1 month"},
	},
	"warehub": {
		"WH31STOCK_LEVEL": {"title": "Warehouse stock level", "unit": "pallets", "base": 900, "default_period": "1 month"},
		"WH08ORDERS_SHIPPED": {"title": "Orders shipped", "unit": "orders", "base": 260, "default_period": "1 hour"},
	},
}

const CHART_TYPES := ["Bar", "Horizontal bar", "Line", "Area", "Step line", "Scatter", "Lollipop", "Pie", "Donut", "Radar"]

## "Default" means: use the tag's own default period. Customers who don't mention a period expect "Default".
const PERIODS := ["Default", "1 hour", "1 day", "1 week", "1 month", "3 months", "6 months", "1 year", "5 years"]

const _PERIOD_LABELS := {
	"1 hour": [":00", ":10", ":20", ":30", ":40", ":50"],
	"1 day": ["00h", "03h", "06h", "09h", "12h", "15h", "18h", "21h"],
	"1 week": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
	"1 month": ["Week 1", "Week 2", "Week 3", "Week 4"],
	"3 months": ["Oct", "Nov", "Dec"],
	"6 months": ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
	"1 year": ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
	"5 years": ["2022", "2023", "2024", "2025", "2026"],
}

## How much each period's values scale compared to the tag's base value.
const _PERIOD_SCALE := {
	"1 hour": 0.05, "1 day": 0.3, "1 week": 1.0, "1 month": 1.0,
	"3 months": 3.0, "6 months": 1.0, "1 year": 1.0, "5 years": 12.0,
}


## Splits "source/TAG" into [source, TAG]. Returns [] if the format is wrong.
static func split_full_tag(full: String) -> Array:
	var parts := full.strip_edges().split("/", false)
	if parts.size() != 2:
		return []
	return [parts[0].strip_edges().to_lower(), parts[1].strip_edges().to_upper()]


static func tag_info(source: String, tag: String) -> Dictionary:
	if DATA_SOURCES.has(source) and DATA_SOURCES[source].has(tag):
		return DATA_SOURCES[source][tag]
	return {}


## Returns {title, unit, period, labels, values} for a chart. Same inputs always give the same data.
static func chart_data(source: String, tag: String, period: String) -> Dictionary:
	var info := tag_info(source, tag)
	if info.is_empty():
		return {}
	var real_period: String = info["default_period"] if period == "Default" else period
	var labels: Array = _PERIOD_LABELS[real_period]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(source + "/" + tag + "@" + real_period)
	var base: float = info["base"] * _PERIOD_SCALE[real_period]
	var trend := rng.randf_range(-0.04, 0.06)
	var values: Array = []
	for i in labels.size():
		var v := base * (1.0 + trend * i) * rng.randf_range(0.7, 1.3)
		values.append(maxi(1, roundi(v)) if base >= 5.0 else snappedf(maxf(0.1, v), 0.1))
	return {"title": info["title"], "unit": info["unit"], "period": real_period, "labels": labels, "values": values}


static func random_source_tag() -> Array:
	var source: String = DATA_SOURCES.keys().pick_random()
	var tag: String = DATA_SOURCES[source].keys().pick_random()
	return [source, tag]


static func department_list() -> Array:
	return DEPARTMENTS
