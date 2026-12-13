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


## Blocks for the Flow Studio app (a small node editor), with plain-language names.
## Only a few blocks, to keep it simple. "label": what the player picks on the block from a list
## ("client" = which client company the data comes from, "department" = who gets it, "" = nothing).
const FLOW_BLOCKS := {
	"source": {"name": "Data Source", "group": "Get data from", "label": "client", "tip": "Data from one of our client companies"},
	"filter": {"name": "Keep Only Some", "group": "Do something", "label": "", "tip": "Keep only the rows that matter"},
	"transform": {"name": "Change Format", "group": "Do something", "label": "", "tip": "Change the data to our format"},
	"anonymize": {"name": "Hide Personal Info", "group": "Do something", "label": "", "tip": "Remove names and personal details"},
	"dest": {"name": "Destination", "group": "Send to", "label": "department", "tip": "Send the data to one of our departments"},
}

const FLOW_GROUP_COLORS := {
	"Get data from": Color("#1a73e8"),
	"Do something": Color("#e37400"),
	"Send to": Color("#188038"),
}

## Our client companies (all made up). Picked from a list on the Data Source block.
const CLIENTS := ["Petrolink", "Caspian Retail", "BlueRiver Bank", "WareHub", "AdSync", "Medora Clinic", "Tellora Telecom", "Nimbus CRM"]

## Flow ticket scenarios: Data Source (client) -> action -> Destination (department).
const FLOW_SCENARIOS := [
	{"title": "WareHub orders for Support", "department": "Support", "client": "WareHub", "action": "filter",
		"why": "Support only wants the shipped orders."},
	{"title": "Medora Clinic data for HR", "department": "HR", "client": "Medora Clinic", "action": "anonymize",
		"why": "Patient names must never be stored."},
	{"title": "Tellora sensor data", "department": "Engineering", "client": "Tellora Telecom", "action": "filter",
		"why": "Engineering only needs the too-hot readings."},
	{"title": "Caspian Retail sales data", "department": "Sales", "client": "Caspian Retail", "action": "transform",
		"why": "Their data is in a different format than ours."},
	{"title": "Petrolink data for Finance", "department": "Finance", "client": "Petrolink", "action": "transform",
		"why": "Finance can't read Petrolink's format."},
	{"title": "BlueRiver Bank customers", "department": "Marketing", "client": "BlueRiver Bank", "action": "anonymize",
		"why": "We may not see the bank's customer names."},
	{"title": "AdSync ad numbers", "department": "Marketing", "client": "AdSync", "action": "filter",
		"why": "Marketing only wants this month's ads."},
	{"title": "Nimbus CRM leads", "department": "Sales", "client": "Nimbus CRM", "action": "transform",
		"why": "Sales needs the leads in our format."},
	{"title": "Medora Clinic bills", "department": "Finance", "client": "Medora Clinic", "action": "anonymize",
		"why": "Finance needs the bills without patient names."},
]


## The blocks a scenario needs, in order: [block id, client/department ("" = none)].
static func flow_chain(sc: Dictionary) -> Array:
	return [["source", sc["client"]], [sc["action"], ""], ["dest", sc["department"]]]


## The three lines a customer writes in the ticket.
static func flow_recipe_lines(sc: Dictionary) -> Array:
	return [
		"1. Data Source: %s" % sc["client"],
		"2. %s" % FLOW_BLOCKS[sc["action"]]["name"],
		"3. Destination: %s" % sc["department"],
	]


static func flow_label_options(block_type: String) -> Array:
	match FLOW_BLOCKS[block_type]["label"]:
		"client":
			return CLIENTS
		"department":
			return DEPARTMENTS
	return []


static func flow_step_text(step: Array) -> String:
	var name: String = FLOW_BLOCKS[step[0]]["name"]
	return name if step[1] == "" else "%s (%s)" % [name, step[1]]


static func department_list() -> Array:
	return DEPARTMENTS
