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


## Blocks for the Flow Studio app. "label": what the player must type on the block
## ("source" = data source name, "department" = who receives it, "" = nothing).
const FLOW_BLOCKS := {
	"database": {"name": "Database", "group": "Sources", "label": "source"},
	"api": {"name": "API", "group": "Sources", "label": "source"},
	"csv": {"name": "CSV File", "group": "Sources", "label": "source"},
	"sensor": {"name": "IoT Sensor", "group": "Sources", "label": "source"},
	"webhook": {"name": "Webhook", "group": "Sources", "label": "source"},
	"schedule": {"name": "Schedule", "group": "Triggers", "label": ""},
	"extract": {"name": "Extract", "group": "Processing", "label": ""},
	"filter": {"name": "Filter", "group": "Processing", "label": ""},
	"transform": {"name": "Transform", "group": "Processing", "label": ""},
	"join": {"name": "Join", "group": "Processing", "label": ""},
	"aggregate": {"name": "Aggregate", "group": "Processing", "label": ""},
	"anonymize": {"name": "Anonymize", "group": "Processing", "label": ""},
	"validate": {"name": "Validate", "group": "Processing", "label": ""},
	"datalake": {"name": "Data Lake", "group": "Destinations", "label": "department"},
	"dashboard": {"name": "Dashboard", "group": "Destinations", "label": "department"},
	"email": {"name": "Email Report", "group": "Destinations", "label": "department"},
	"alert": {"name": "Alert", "group": "Destinations", "label": "department"},
	"archive": {"name": "Archive", "group": "Destinations", "label": ""},
}

const FLOW_GROUP_COLORS := {
	"Sources": Color("#1a73e8"),
	"Triggers": Color("#a142f4"),
	"Processing": Color("#e37400"),
	"Destinations": Color("#188038"),
}

## Flow ticket scenarios. Each chain is a path of blocks that must be connected in this order:
## [block id, required label ("" = any)]. All chains must exist in one deployed flow.
const FLOW_SCENARIOS := [
	{
		"title": "Oil imports to the data lake", "department": "Finance",
		"text": "We need the oil import numbers in our data lake. Please build a flow that takes the data from the [b]petrolink[/b] database, [b]extracts[/b] it and loads it into the [b]Finance data lake[/b].",
		"chains": [[["database", "petrolink"], ["extract", ""], ["datalake", "Finance"]]],
	},
	{
		"title": "Daily leads email", "department": "Sales",
		"text": "Every morning I want an email with a summary of new leads. On a [b]schedule[/b], read the [b]nimbuscrm API[/b], [b]aggregate[/b] the leads and send an [b]email report to Sales[/b].",
		"chains": [[["schedule", ""], ["api", "nimbuscrm"], ["aggregate", ""], ["email", "Sales"]]],
	},
	{
		"title": "Shipped orders dashboard", "department": "Support",
		"text": "Our team gets a [b]CSV file[/b] from [b]warehub[/b] with all orders. Please [b]filter[/b] it to only shipped orders and show it on the [b]Support dashboard[/b].",
		"chains": [[["csv", "warehub"], ["filter", ""], ["dashboard", "Support"]]],
	},
	{
		"title": "Employee data without personal info", "department": "HR",
		"text": "HR needs employee data from the [b]hrcore[/b] database in the [b]HR data lake[/b], but personal information must be hidden first ([b]anonymize[/b] it!).",
		"chains": [[["database", "hrcore"], ["anonymize", ""], ["datalake", "HR"]]],
	},
	{
		"title": "Server room temperature alert", "department": "Engineering",
		"text": "The [b]IoT sensors[/b] in the [b]serverroom[/b] send temperatures. [b]Filter[/b] for readings that are too hot and send an [b]alert to Engineering[/b].",
		"chains": [[["sensor", "serverroom"], ["filter", ""], ["alert", "Engineering"]]],
	},
	{
		"title": "Deals and invoices together", "department": "Finance",
		"text": "Please [b]join[/b] the deals from the [b]nimbuscrm API[/b] with the invoices in the [b]finops[/b] database, and show the result on the [b]Finance dashboard[/b]. (Both sources go into the same Join block.)",
		"chains": [[["api", "nimbuscrm"], ["join", ""]], [["database", "finops"], ["join", ""]], [["join", ""], ["dashboard", "Finance"]]],
	},
	{
		"title": "Website events to the data lake", "department": "Marketing",
		"text": "The [b]webstat[/b] [b]webhook[/b] sends us website events. They must be [b]validated[/b], then [b]transformed[/b] to our format, and stored in the [b]Marketing data lake[/b].",
		"chains": [[["webhook", "webstat"], ["validate", ""], ["transform", ""], ["datalake", "Marketing"]]],
	},
	{
		"title": "Archive old tickets", "department": "Support",
		"text": "Our ticket database is getting full. On a [b]schedule[/b], take the old tickets from the [b]helpdesk[/b] database and move them to the [b]archive[/b].",
		"chains": [[["schedule", ""], ["database", "helpdesk"], ["archive", ""]]],
	},
	{
		"title": "Ad campaign report", "department": "Marketing",
		"text": "Our ad partner sends a [b]CSV file[/b] from [b]adsync[/b]. Please [b]extract[/b] the numbers, [b]aggregate[/b] them per campaign and put them on the [b]Marketing dashboard[/b].",
		"chains": [[["csv", "adsync"], ["extract", ""], ["aggregate", ""], ["dashboard", "Marketing"]]],
	},
]


static func flow_step_text(step: Array) -> String:
	var name: String = FLOW_BLOCKS[step[0]]["name"]
	return name if step[1] == "" else "%s (%s)" % [name, step[1]]


static func department_list() -> Array:
	return DEPARTMENTS
