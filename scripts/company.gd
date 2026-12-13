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


## Blocks for the Flow Studio app (a small node editor). A flow goes Source -> Transform(s) -> Output.
## "label": what the player picks on the block from a list ("client" for sources, "department" for outputs).
## "sub": the short grey line shown on the block when there is nothing to pick.
const FLOW_BLOCKS := {
	"database": {"name": "Database", "group": "Sources", "label": "client", "tip": "Read tables from a client's database"},
	"api": {"name": "REST API", "group": "Sources", "label": "client", "tip": "Pull records from a client's web API"},
	"csv": {"name": "CSV Import", "group": "Sources", "label": "client", "tip": "Load the spreadsheet file a client uploads"},
	"filter": {"name": "Filter Rows", "group": "Transform", "label": "", "sub": "keep matching rows", "tip": "Keep only the rows that match a rule (e.g. shipped orders)"},
	"map": {"name": "Map Fields", "group": "Transform", "label": "", "sub": "convert to our format", "tip": "Rename and convert the client's fields to our format"},
	"mask": {"name": "Mask PII", "group": "Transform", "label": "", "sub": "hide personal data", "tip": "Hide personal data: names, phones, emails"},
	"aggregate": {"name": "Aggregate", "group": "Transform", "label": "", "sub": "totals per group", "tip": "Build totals and averages, e.g. sales per day"},
	"dedupe": {"name": "Deduplicate", "group": "Transform", "label": "", "sub": "drop duplicates", "tip": "Remove rows that appear twice"},
	"warehouse": {"name": "Data Warehouse", "group": "Outputs", "label": "department", "tip": "Store the result for a department"},
	"dashboard": {"name": "Dashboard", "group": "Outputs", "label": "department", "tip": "Show the result on a department's live dashboard"},
	"email": {"name": "Email Report", "group": "Outputs", "label": "department", "tip": "Send the result to a department as a daily report"},
}

const FLOW_GROUP_COLORS := {
	"Sources": Color("#1a73e8"),
	"Transform": Color("#e37400"),
	"Outputs": Color("#188038"),
}

## Our client companies (all made up). Picked from a list on the Data Source block.
const CLIENTS := ["Petrolink", "Caspian Retail", "BlueRiver Bank", "WareHub", "AdSync", "Medora Clinic", "Tellora Telecom", "Nimbus CRM"]

## Flow ticket scenarios: a source (with client), one or two transforms in order, an output (with department).
const FLOW_SCENARIOS := [
	{"title": "WareHub shipped orders", "department": "Support", "client": "WareHub", "source": "csv",
		"transforms": ["filter"], "output": "dashboard", "why": "Support wants to see only the shipped orders, live."},
	{"title": "Medora Clinic patient visits", "department": "HR", "client": "Medora Clinic", "source": "database",
		"transforms": ["mask"], "output": "warehouse", "why": "We store visit data for HR, but patient names must never be stored."},
	{"title": "Caspian Retail sales feed", "department": "Sales", "client": "Caspian Retail", "source": "api",
		"transforms": ["map"], "output": "warehouse", "why": "Their API uses different field names than our systems."},
	{"title": "AdSync daily ad report", "department": "Marketing", "client": "AdSync", "source": "csv",
		"transforms": ["aggregate"], "output": "email", "why": "Marketing wants the ad spend totals per day in their inbox."},
	{"title": "Nimbus CRM leads cleanup", "department": "Sales", "client": "Nimbus CRM", "source": "api",
		"transforms": ["dedupe"], "output": "dashboard", "why": "The same lead shows up several times on the Sales screen."},
	{"title": "Petrolink import volumes", "department": "Finance", "client": "Petrolink", "source": "database",
		"transforms": ["aggregate"], "output": "dashboard", "why": "Finance needs the monthly import totals."},
	{"title": "BlueRiver Bank customer data", "department": "Marketing", "client": "BlueRiver Bank", "source": "database",
		"transforms": ["mask", "map"], "output": "warehouse", "why": "Hide the customer details first, then convert it to our format."},
	{"title": "Tellora network alarms", "department": "Engineering", "client": "Tellora Telecom", "source": "api",
		"transforms": ["filter", "dedupe"], "output": "email", "why": "Only critical alarms, and each alarm once, please."},
	{"title": "WareHub stock report", "department": "Finance", "client": "WareHub", "source": "csv",
		"transforms": ["dedupe", "aggregate"], "output": "email", "why": "The file has duplicate rows; we need clean totals per warehouse."},
	{"title": "Caspian Retail returns", "department": "Support", "client": "Caspian Retail", "source": "database",
		"transforms": ["filter", "mask"], "output": "dashboard", "why": "Show only returned orders, without customer names."},
]


## The blocks a scenario needs, in order: [block id, client/department ("" = none)].
static func flow_chain(sc: Dictionary) -> Array:
	var chain: Array = [[sc["source"], sc["client"]]]
	for tr in sc["transforms"]:
		chain.append([tr, ""])
	chain.append([sc["output"], sc["department"]])
	return chain


## The lines a customer writes in the ticket, e.g. "Source: Medora Clinic Database".
static func flow_recipe_lines(sc: Dictionary) -> Array:
	var lines: Array = ["Source: %s (%s)" % [FLOW_BLOCKS[sc["source"]]["name"], sc["client"]]]
	for i in sc["transforms"].size():
		lines.append("%s: %s" % ["Transform" if sc["transforms"].size() == 1 else "Transform %d" % (i + 1), FLOW_BLOCKS[sc["transforms"][i]]["name"]])
	lines.append("Output: %s (%s)" % [FLOW_BLOCKS[sc["output"]]["name"], sc["department"]])
	return lines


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
