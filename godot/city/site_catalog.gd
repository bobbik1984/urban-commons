extends RefCounted
# Definitions are immutable. Live graph, occupancy and money belong to the day.
const Intent:=preload("res://city/intent.gd")
const Cinema:=preload("res://city/cinema.gd")
# Local simulation hypotheses, not measured attendance or weather.
# Window = start of ramp, peak start, peak end, end of ramp (civil minutes).
const BRYANT_USE:={
	"solar":"light","altitudes":Vector2(44,62),"window":Vector4(620,685,775,844),
	"break_start":Vector2i(700,750),"exposed":0.53,"meal":1.0,"movable":true,
	"bryant_picnics":{"arrivals":Vector2i(687,785),"office_share":0.58,"lunch_share":0.33,
		"lookahead":12,"walk":4,"circular":true,"size_weight":0.65,"delay_weight":0.12}
}
const GREEN_PARK_USE:={
	"solar":"uk","altitudes":Vector2(44,62),"window":Vector4(655,720,795,865),
	"break_start":Vector2i(720,780),"exposed":0.35,"meal":0.8,"movable":false
}
# Each site owns its geometry, route graph, available uses, and access policy.
const NY = {
	"subway":[-66.4,68.71],"office":[22,68],"nw":[-65,58],"kiosk":[-78,60],
	"sport":[-37,56],"north":[-37,48],"food":[21,70.6],"chairs":[14,38.5],
	"west":[-74,0],"music":[-62,8],"fountain":[-56,1],"plaza":[-55,31],
	"sw":[-62,-32],"south":[-69,-66],"carousel":[-11,-43],"southwalk":[15,-33],
	"terrace":[50,-32],"east":[54,31],"cafe":[61,5],"ne":[77,63],"fifth":[193,64],
	"library":[192,0],"se":[192,-65],"lower":[68,-64],"lawn":[0,0],
	"film":[0,0],"stage":[0,0],"yoga":[0,0],"skate":[-21,0],"market":[-31,19],"gate":[-44,0],
	"film_entry":[-40,13],"film_aisle":[-22,13]}
const ROADS = [
	"subway nw kiosk","nw sport north plaza music fountain west","sport food office",
	"north chairs east ne fifth library se lower south","nw plaza sw south",
	"west sw carousel southwalk terrace east","terrace lower","east cafe terrace",
	"food chairs","food ne","fountain sw","fountain gate","gate plaza","gate sw",
	"gate lawn","gate film_entry film_aisle film","gate stage","gate yoga","gate skate","plaza market"]
# A compact Green Park study in local coordinates. Not a surveyed site.
const LONDON = {"subway":[-60,34],"office":[47,35],"west":[-60,-23],"south":[14,-35],
	"nw":[-32,20],"chairs":[-14,22],"rent":[20,17],"lawn":[0,1],"east":[41,-8],"food":[-40,-12]}
const PATHS = ["subway nw chairs rent office","west food nw","food south east rent","food lawn rent","chairs lawn south"]

# Activity rows hold local capacity, opening interval [from, until), visitor
# price and park income per sale. A missing row grants no access.
const BRYANT:={
	"id":"bryant_park","points":NY,"paths":ROADS,"closures":["chairs east","food chairs"],
	"usage":BRYANT_USE,"shade":"movable","calendar":"bryant","convertible":true,
	"weather":{"seed":0,"wet":0.27,"snow":0.15,"months":[12,1,2]},
	"flows":[["office","south"],["west","office"],["subway","west"],["south","subway"]],
	"commute":["office","subway"],"audience":["subway","south"],"winter_trip":["west","subway"],
	"fields":["chairs","cluster","dining","staff","vans","event","autoplay","stalls","library","blocked"],
	"events":["","film","stage","yoga"],
	"sessions":{"music":[690,715,735,805,830],"film":[840,1020,1200,1320,1410],
		"stage":[720,1020,1140,1260,1380],"yoga":[510,570,600,660,705]},
	"uses":{
		"food":{"capacity":3,"from":540,"until":1200,"price":4,"income":1},
		"library":{"capacity":15,"from":600,"until":1080},
		"sport":{"layout":"ping","capacity":8,"from":540,"until":1160,"dry":true},
		"lawn":{"capacity":65,"dry":true,"exposed":true},"fountain":{"capacity":18},
		"carousel":{"capacity":14,"from":540,"until":1160,"dry":true},
		"music":{"capacity":16,"from":650,"until":1120,"dry":true},
		"chairs":{"capacity":12},"cafe":{"capacity":5,"price":6,"income":1},
		"skate":{"capacity":32,"until":1320,"price":3,"income":1},
		"market":{"capacity":36,"until":1200,"price":3,"income":1},
		"film":{"capacity":Cinema.WALK_INS},"stage":{"capacity":64},"yoga":{"capacity":30}
	}
}
const GREEN:={
	"id":"green_park","points":LONDON,"paths":PATHS,"closures":["chairs rent","chairs lawn"],
	"usage":GREEN_PARK_USE,"shade":"ellipsoids",
	"weather":{"seed":401,"wet":0.34,"snow":0.04,"months":[12,1,2]},
	"flows":[["office","south"],["west","office"],["subway","west"],["south","subway"]],
	"commute":["office","subway"],"fields":["staff","vans","autoplay","blocked"],
	"uses":{
		"food":{"capacity":3,"from":540,"until":1200,"price":4,"income":1},
		"lawn":{"capacity":65,"dry":true,"exposed":true},
		"chairs":{"capacity":8,"row":Vector2(1.85,2.8)},
		"rent":{"layout":"deck","capacity":14,"from":540,"until":1160,"dry":true,"price":4,"income":2}
	}
}

# The legacy selector is retained at the two-site save and menu boundary.
static func built_in(second:bool)->Dictionary:
	return GREEN if second else BRYANT

static func valid(spec:Dictionary)->bool:
	if not spec.get("id") is String or spec.id.is_empty():return false
	if not spec.get("points") is Dictionary or not spec.get("uses") is Dictionary:return false
	if not spec.get("flows") is Array or spec.flows.is_empty() or not spec.get("paths") is Array:return false
	for key in spec.points:
		if not key is String or key.is_empty() or "/" in key or " " in key:return false
		var p=spec.points[key]
		if not p is Array or p.size()!=2:return false
		for n in p:
			if not (n is float or n is int) or not is_finite(n):return false
	var edges:={}
	for line in spec.paths:
		if not line is String:return false
		var stops:PackedStringArray=line.split(" ")
		if stops.size()<2:return false
		for i in stops.size():
			if not spec.points.has(stops[i]):return false
			if i>0:
				if stops[i-1]==stops[i]:return false
				edges[stops[i-1]+" "+stops[i]]=true
				edges[stops[i]+" "+stops[i-1]]=true
	if not spec.get("closures",[]) is Array:return false
	for edge in spec.get("closures",[]):
		if not edges.has(edge):return false
	var pairs:Array=spec.flows.duplicate()
	for name in ["commute","winter_trip","audience"]:
		if spec.has(name):pairs.append(spec[name])
	for endpoints in pairs:
		if not endpoints is Array or endpoints.size()!=2:return false
		for key in endpoints:
			if not spec.points.has(key):return false
	var usage=spec.get("usage",{})
	if not usage is Dictionary:return false
	if not usage.is_empty():
		if not usage.get("altitudes") is Vector2 or not usage.get("window") is Vector4:return false
		for key in ["exposed","meal"]:
			var value=usage.get(key,0)
			if not (value is float or value is int) or not is_finite(value) or value<0 or value>1:return false
	if spec.has("commute"):
		var span=usage.get("break_start")
		if not span is Vector2i or span.x<360 or span.x>span.y or span.y>=1050:return false
	if spec.get("convertible",false) and not (spec.uses.has("chairs") and spec.uses.has("cafe")):return false
	if not spec.get("events",[]) is Array or not spec.get("sessions",{}) is Dictionary:return false
	for event in spec.get("events",[]):
		if event!="" and (not spec.has("sessions") or not spec.sessions.has(event)):return false
	for event in spec.get("sessions",{}):
		if event not in ["music","film","stage","yoga"] or not spec.uses.has(event):return false
		var times=spec.sessions[event]
		if not times is Array or times.size()!=5:return false
		var last:=359
		for stamp in times:
			if not stamp is int or stamp<=last or stamp>1410:return false
			last=stamp
		if times[2]-times[1]<11:return false
	for key in spec.uses:
		if not key in Intent.DWELL or not spec.points.has(key):return false
		var row=spec.uses[key]
		if not row is Dictionary or not row.get("capacity") is int or row.capacity<=0:return false
		for field in ["from","until","price","income"]:
			if not row.get(field,0) is int or row.get(field,0)<0:return false
		if row.get("from",360)>=row.get("until",1410) or row.get("until",1410)>1410:return false
		if row.get("income",0)>row.get("price",0):return false
		if row.get("layout")=="ping" and row.capacity>8:return false
		if row.has("row") and (not row.row is Vector2 or not row.row.is_finite()):return false
		if row.has("anchors"):
			if not row.anchors is Array or row.anchors.size()!=row.capacity:return false
			for anchor in row.anchors:
				if not anchor is Vector2 or not anchor.is_finite():return false
	return true
