extends RefCounted
const Comfort:=preload("res://city/comfort.gd")
const GreenPark:=preload("res://city/green_park.gd")

const Catalog:=preload("res://city/site_catalog.gd")
const PATHS:=Catalog.PATHS
var profile:Dictionary
var uses:Dictionary
var usage:Dictionary
var bench_shadows:={}

const SCREEN := Vector2(-31,0)
const PING := Vector2(-43.34,59.30)
const PLAYERS := [Vector2(-1.85,0),Vector2(1.85,0),Vector2(-1.4,-2.2),Vector2(-0.5,-2.5),
	Vector2(0.5,-2.2),Vector2(1.4,-2.4),Vector2(-2.7,-1.4),Vector2(2.7,-1.6)]
func cart(index: int) -> Vector2:
	return nodes.food+Vector2(index*5.5-2.75,3.5)

var nodes := {}
var ids := {}
var graph := AStar2D.new()
var cache := {}
var london := false

# Keep the shaded benches and the rented deckchairs clear of the path junctions.
static func deck_position(slot: int) -> Vector2:
	var row := slot/5
	return Vector2(10+(slot%5)*2.3+row*0.7,20.4+row*2.3+0.7*sin(slot*1.71))

func _init(second:=false,blocked:=false,definition:Dictionary={}):
	profile=Catalog.built_in(second) if definition.is_empty() else definition
	london=profile.id==Catalog.GREEN.id
	uses=profile.uses
	usage=profile.get("usage",{})
	var points:Dictionary=profile.points
	for key in points:
		var v: Array = points[key]
		nodes[key] = Vector2(v[0],v[1])
		ids[key] = ids.size()
		graph.add_point(ids[key],nodes[key])
	for line in profile.paths:
		var names = line.split(" ")
		for i in range(1,names.size()):
			var u = names[i-1]
			var v = names[i]
			if blocked and ((u+" "+v) in profile.get("closures",[]) or (v+" "+u) in profile.get("closures",[])):
				continue
			graph.connect_points(ids[u],ids[v])

func local_day(raw:Dictionary)->Dictionary:
	var result:=raw.duplicate()
	if profile.get("calendar")!="bryant":
		result.merge({"ice":"off","shops":"off","stalls":0,"lawn":"open"},true)
	return result

func seat_point(i:int,cluster:bool)->Vector2:
	var config:Dictionary=uses.chairs
	if config.has("anchors"):return config.anchors[i]
	var p:Vector2=nodes.chairs
	if config.has("row"):
		return p+Vector2((i-(config.capacity-1)*0.5)*config.row.x,config.row.y)
	if cluster and usage.get("movable",false):
		return p+Vector2((i/4-1)*3.8,0)+Vector2.from_angle(i*PI/2)*1.02
	return p+Vector2((i%6-2.5)*1.4,(i/6)*1.65)

func sunlight(date:Dictionary)->Array:
	return date.get(usage.get("solar",""),[])

func exposure(date:Dictionary,minute:int,wet:bool)->float:
	if usage.is_empty():return 0.0
	return Comfort.pressure(sunlight(date),minute,usage.altitudes,usage.window,wet)

# Each Places instance belongs to one day and seating layout.
func seat_mask(date:Dictionary,points:Array,cluster:bool,minute:int)->int:
	var i:=Comfort.sample_index(minute)
	if i<0 or i>=sunlight(date).size():return 0
	if profile.get("shade")=="ellipsoids":
		if not bench_shadows.has(i):
			var sun:=Comfort.sun_direction(sunlight(date),minute)
			bench_shadows[i]=GreenPark.bench_mask(points,sun,date.leaves)
		return bench_shadows[i]
	if profile.get("shade")!="movable":return 0
	var masks:Array=date.get("shade",[])
	if i>=masks.size():return 0
	return (int(masks[i])>>(12 if cluster else 0))&0xfff

func route(start: String,end: String) -> Dictionary:
	var key := start+"/"+end
	if not cache.has(key):
		if not ids.has(start) or not ids.has(end):
			return {}
		var path := graph.get_point_path(ids[start],ids[end])
		if path.is_empty():
			return {}
		var distance := 0.0
		for i in range(1,path.size()):
			distance += path[i].distance_to(path[i-1])
		cache[key] = {"points":path,"length":distance}
	return cache[key]
