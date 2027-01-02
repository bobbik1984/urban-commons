extends RefCounted
const Catalog:=preload("res://city/site_catalog.gd")
const Day := preload("res://city/day.gd")
const COUNTS := {"chairs":[0,3,6,8,10,12],"staff":[0,1,2],"vans":[0,1,2],"stalls":[0,6,12,18,24,30,36]}
const DEFAULT := {"london":false,"library":true,"blocked":false,"chairs":12,"cluster":true,
	"vans":2,"staff":2,"dining":1,"event":0,"weather":0,"stalls":24}
var settings := DEFAULT.duplicate()
var calendar := []
var today := Day.new()
var book := {}
var report := []
var baseline := {}
var history := false

func _init(days: Array,second := false):
	calendar=days
	reset(second)

func reset(second: bool,campaign := false,generate := true):
	history=campaign
	settings=DEFAULT.duplicate()
	settings.london=second
	if campaign:
		settings.staff=0
		settings.vans=0
		settings.chairs=3
		settings.blocked=true
	if second:
		settings.dining=0
		settings.chairs=Catalog.GREEN.uses.chairs.capacity
	book={"day":21,"balance":500,"memory":{},"contacts":{},"clean":38 if campaign else 88,"wear":0,
		"total_free":0,"total_income":0,"total_cost":0,"total_trips":0,"chapter":0 if campaign else 5}
	report.clear()
	baseline.clear()
	if generate: replan()

func replan():
	today.generate(calendar,book,settings)

func mark_baseline():
	baseline=today.metrics.duplicate()

func switch_date(index: int):
	# Calendar bookmarks open an independent trial. Never carry its cash back into a save.
	if index<0 or index>=calendar.size() or history: return false
	var original := settings.duplicate()
	reset(settings.london,false,false)
	settings=original
	book.day=index
	replan()
	return true

func passed() -> bool:
	match book.chapter:
		0: return settings.staff>0 and today.account.clean>=42
		1: return not settings.blocked and today.metrics.completion==today.people.size() and today.guests.has("chairs")
		2: return settings.chairs>=8 and today.metrics.returns>=15 and today.metrics.meet>=3
		3: return today.activity!="" and today.guests.has(today.activity)
		4: return settings.staff>=1 and today.account.balance>=0 and today.metrics.income>=today.metrics.cost and today.metrics.free>=1000 and today.account.clean>=45
	return false

# Illustrative daily weather, repeatable after save/load. Snow only in cold months.
func weather_for(index: int) -> int:
	var month:=int(calendar[index%calendar.size()].date.substr(5,2))
	var climate:Dictionary=Catalog.built_in(settings.london).weather
	var rng:=RandomNumberGenerator.new()
	rng.seed=92347+index*1627+climate.seed
	var wet:=rng.randf()
	if wet>climate.wet:return 0
	if month in climate.months and wet<climate.snow:return 2
	return 1

func settle(generate_next := true, seasonal_weather := false):
	var m: Dictionary=today.metrics
	report.append([today.date.date,m.income,m.cost,m.free,m.lost,today.activity,book.chapter])
	var win := history and passed()
	book=today.account.duplicate(true)
	if win:
		book.chapter+=1
	settings.event=0
	settings.weather=weather_for(book.day) if seasonal_weather else 0
	baseline.clear()
	if generate_next: replan()

func snapshot() -> Dictionary:
	return {"version":1,"settings":settings.duplicate(),"book":book.duplicate(true),"history":history,
		"report":report.duplicate(true),"baseline":baseline.duplicate()}

func restore(snapshot_data) -> bool:
	if not snapshot_data is Dictionary or snapshot_data.get("version")!=1: return false
	for key in ["settings","book","report","history","baseline"]:
		if typeof(snapshot_data.get(key))!=typeof(get(key)): return false
	for key in DEFAULT:
		if typeof(snapshot_data.settings.get(key))!=typeof(DEFAULT[key]): return false
	for key in book:
		if typeof(snapshot_data.book.get(key))!=typeof(book[key]): return false
	var s: Dictionary=snapshot_data.settings
	# Old version-1 saves keep their existing file names. Do not allow a
	# mismatched city or campaign to silently replace the active slot.
	if s.london!=settings.london or snapshot_data.history!=history:return false
	var profile:=Catalog.built_in(s.london)
	for key in COUNTS:
		if s[key] not in COUNTS[key]: return false
	if s.event not in [0,1,2,3] or s.weather not in [0,1,2] or s.dining not in [0,1,2]: return false
	var b: Dictionary=snapshot_data.book
	if b.day<0 or b.chapter<0 or b.chapter>5 or b.clean<10 or b.clean>100 or b.wear<0 or b.wear>100: return false
	if not snapshot_data.history and b.chapter!=5 or snapshot_data.history and s.london: return false
	if b.balance!=500+b.total_income-b.total_cost: return false
	for id in b.memory:
		if not id is int or not b.memory[id] is Dictionary: return false
		for key in b.memory[id]:
			var value = b.memory[id][key]
			if not key in profile.uses or not value is int or value < -3 or value>5: return false
	for id in b.contacts:
		if not id is int or not b.contacts[id] is Array: return false
		for peer in b.contacts[id]:
			if not peer is int: return false
	for entry in snapshot_data.report:
		if not entry is Array or entry.size()!=7 or not entry[0] is String: return false
		for i in [1,2,3,4,6]:
			if not entry[i] is int: return false
	if not snapshot_data.baseline.is_empty():
		for key in today.metrics:
			if not snapshot_data.baseline.get(key) is int: return false
	var copy: Dictionary=snapshot_data.duplicate(true)
	for key in ["settings","book","report","history","baseline"]:
		set(key,copy[key])
	replan()
	return true
