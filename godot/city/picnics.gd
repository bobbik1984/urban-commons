extends RefCounted
# Parties heading to the lawn share a destination and a departure time. The
# existing visitor model still owns their walking speed and return deadlines.
const Comfort:=preload("res://city/comfort.gd")
const Intent := preload("res://city/intent.gd")
const ENTRIES := [["office","north"],["west","gate"],["subway","plaza"],["south","southwalk"]]
const MAX_GROUPS := 830

static func via(d,entry: Array,spot: Vector2,speed: float) -> Dictionary:
	var trip: Dictionary=d.journey(entry[0],entry[1],d.site.nodes[entry[0]],d.site.nodes[entry[1]],speed)
	var path: PackedVector2Array=trip.path
	path.append(spot)
	var length:=0.0
	for j in range(1,path.size()):length+=path[j].distance_to(path[j-1])
	return {"path":path,"minutes":maxi(1,ceili(length/speed))}

static func populate(d)->Array:
	var lunches:=[]
	var local:Dictionary=d.site.usage.get("bryant_picnics",{})
	if local.is_empty() or d.rain or d.snow or d.date.ice!="off":return lunches
	var rng:=RandomNumberGenerator.new()
	rng.seed=4103+d.day*101
	var preference:=RandomNumberGenerator.new()
	preference.seed=92671+d.day*3517
	var occupied:={}
	for old in d.reservations.get("lawn",[]):
		reserve(occupied,old.point,old.start,old.end,1.0)
	var demand:=int(MAX_GROUPS*(0.55+0.45*d.account.clean/100.0)*(0.55+0.45*d.date.leaves))
	for group in range(demand):
		var wave:=rng.randf()
		var midday:=wave<float(local.lunch_share)
		var at:=rng.randi_range(local.arrivals.x,local.arrivals.y) if midday else (rng.randi_range(775,1080) if wave<0.82 else rng.randi_range(545,1120))
		var duration:=rng.randi_range(33,54) if midday else rng.randi_range(39,83)
		var size:int=[1,1,2,2,2,3,3,4,5][rng.randi_range(0,8)]
		var lead:int=0 if midday and d.date.weekday and rng.randf()<local.office_share else [1,2,3,5][rng.randi_range(0,3)]
		var pressure:float=d.site.exposure(d.date,at,d.rain or d.snow)
		if lead==0 and preference.randf()<Comfort.avoidance(pressure,d.site.usage.meal):
			# Keep each office party intact. The grove planner will admit it
			# only if a shaded table can accommodate everyone on time.
			lunches.append({"at":at,"size":size,"id":10000000+(d.day%365)*5000+group*6,"duration":duration})
			continue
		if not d.capacity("lawn",at) or not d.capacity("lawn",at+duration+8):continue
		if lead!=0 and preference.randf()<Comfort.avoidance(pressure,d.site.usage.exposed):continue
		var origin: Array=ENTRIES[0 if lead==0 else rng.randi_range(1,3)]
		var destination: Array=origin if lead==0 else ENTRIES[rng.randi_range(1,3)]
		var center:=Vector2.ZERO
		var radius:=0.71 if size==1 else (1.47 if size<=3 else 1.66)
		for attempt in range(36):
			var candidate:=Vector2(rng.randf_range(-36,39),rng.randf_range(-22,22))
			# Western lawn curves around the paved fountain approach.
			if candidate.x< -27 and candidate.distance_to(Vector2(-48,1))<21.5:continue
			if available(occupied,candidate,at,at+duration+8,radius):
				center=candidate
				break
		if center==Vector2.ZERO:continue
		var yaw:=rng.randf_range(-PI,PI)
		var party: Array=[]
		var depart:=at+duration+4
		for i in range(size):
			var id:int=10000000+(d.day%365)*5000+group*6+i
			var a:Dictionary=Intent.make(id,lead,d.day,at,origin[0],destination[0],{})
			var radial:=yaw+TAU*i/size+rng.randf_range(-0.2,0.2)
			var spot:=center+Vector2.from_angle(radial)*(rng.randf_range(0.8,1.14) if size>1 else 0.0)
			var into:=via(d,origin,spot,a.speed)
			var back:=via(d,destination,spot,a.speed)
			back.path.reverse()
			depart=mini(depart,a.by-back.minutes)
			party.append([a,into,back,spot,radial])
		reserve(occupied,center,at,depart,radius)
		var start:=depart
		for i in range(size):
			var member:Array=party[i]
			var a:Dictionary=member[0]
			var arrival:int=at+member[1].minutes
			start=mini(start,arrival)
			var stay:={"role":lead,"start":arrival,"end":depart,"action":"lawn","slot":65+group*5+i,
				"point":member[3],"angle":member[4]+PI,"id":a.id,"peer":party[(i+1)%size][0].id if size>1 else -1}
			a.traces.append({"start":at,"end":arrival,"action":"walk","to":"lawn","path":member[1].path})
			a.traces.append(stay)
			a.time=depart+member[2].minutes
			a.traces.append({"start":depart,"end":a.time,"action":"walk","to":a.home,"path":member[2].path})
			a.done=true
			a.visits.append("lawn")
			d.people.append(a)
			if not d.reservations.has("lawn"): d.reservations.lawn=[]
			d.reservations.lawn.append(stay)
			d.guests.lawn=true
			d.metrics.walk+=member[1].minutes+member[2].minutes
			d.metrics.free+=depart-arrival
			d.metrics.completion+=1
		d.picnic_groups+=1
		d.picnic_minutes+=depart-start
		if size>1 and rng.randf()<0.51:
			d.rugs.append({"start":start,"end":depart,"center":center,"yaw":yaw,"size":size,"style":group%7})

	lunches.sort_custom(func(a,b):return a.at<b.at)
	return lunches

# A bay becomes available again once its party has actually left.
static func reserve(grid:Dictionary,p:Vector2,start:int,end:int,r:float):
	var cell:=Vector2i((p/4).floor())
	if not grid.has(cell):grid[cell]=[]
	grid[cell].append([p,start,end,r])

static func available(grid:Dictionary,p:Vector2,start:int,end:int,r:float)->bool:
	var cell:=Vector2i((p/4).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for old in grid.get(cell+Vector2i(x,y),[]):
				if start<old[2] and end>old[1] and p.distance_to(old[0])<old[3]+r:return false
	return true

# Short through-trips use the promenades and stay independent of lawn access.
static func crossings(d):
	if not d.site.usage.has("bryant_picnics"):return
	var rng:=RandomNumberGenerator.new()
	rng.seed=36193+d.day*4741
	var flows:=[["office","subway",["north","plaza"]],["west","office",["plaza","north"]],
		["south","subway",["southwalk","terrace","east","north"]],["west","office",["carousel","southwalk","terrace","east"]]]
	var count:=420 if d.rain or d.snow else (2330 if d.date.weekday else 1930)
	for i in range(count):
		var flow:Array=flows[rng.randi_range(0,flows.size()-1)]
		var start:String=flow[0]
		var home:String=flow[1]
		var at:=rng.randi_range(679,801) if i<count*0.23 else (rng.randi_range(990,1150) if i<count*0.39 else rng.randi_range(425,1220))
		var role:int=0 if d.date.weekday and start=="office" else rng.randi_range(1,5)
		var id:int=20000000+(d.day%365)*4096+i
		var path:=PackedVector2Array([d.site.nodes[start]])
		var prev:=start
		var length:=0.0
		for node in flow[2]+[home]:
			var portion:Dictionary=d.site.route(prev,node)
			path.append_array(portion.points.slice(1))
			length+=portion.length
			prev=node
		if rng.randf()<0.5:
			path.reverse()
			start=flow[1]
			home=flow[0]
		var a:Dictionary=Intent.make(id,role,d.day,at,start,home,{})
		var travel:=ceili(length/a.speed)
		a.time=at+travel
		a.done=true
		a.traces.append({"start":at,"end":a.time,"action":"walk","to":home,"path":path})
		d.people.append(a)
		d.metrics.walk+=travel
		d.metrics.completion+=1
