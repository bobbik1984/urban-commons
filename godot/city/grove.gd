extends RefCounted
const Comfort:=preload("res://city/comfort.gd")
const Intent := preload("res://city/intent.gd")

# Paved pockets between the mapped plane trees, clear of the movable chair trial.
# Each entry is x, northing, orientation and number of public seats.
const TABLES := [
	[-16.5,46.4,0.91,4],[-12,45.8,0.18,5],[-8.3,43.6,0.63,4],[-3.8,43.1,0.59,4],
	[-1.1,47.3,0.46,5],[1.7,44,0.97,5],[6.6,42.6,-0.73,4],[6.6,46,0.71,3],
	[9.9,43.4,-0.05,5],[13.6,45,0.17,5],
	[-15.1,-46.1,1.17,4],[-12.2,-42.7,0.61,4],[-9.2,-40.6,0.78,5],
	[1.6,-41,0.96,5],[4.4,-44.9,-0.57,5],[7.2,-40.2,1.19,4],
	[10.6,-42.2,-0.11,4],[14,-45.8,0.91,4],[14,-42.5,0.95,4]
]

# The existing Seats layer, chairs 72..125, three seats per lawn-edge table.
const EDGE_X:=[-33,-24,-15,-6,5,13,24,33,40]
const EDGE_OFFSETS:=[Vector2(0.78,0.23),Vector2(-0.59,0.56),Vector2(-0.19,-0.79)]

static func center(t: Array) -> Vector2:
	return Vector2(t[0],t[1])

static func seat(t: Array,i: int) -> Vector2:
	if t.size()>4:return center(t)+EDGE_OFFSETS[i]
	var angle:float=t[2]+TAU*i/t[3]+0.16*sin(t[0]+i)
	return center(t)+Vector2.from_angle(angle)*(0.86+0.07*sin(3*i+t[1]))

static func furnish(park):
	for t in TABLES:
		var table:=preload("res://runtime/table.glb").instantiate() as Node3D
		park.city.add_child(table)
		table.position=park.point(center(t),0.017)
		for i in t[3]:
			var p:=seat(t,i)
			var chair:=park.chair_model.instantiate() as Node3D
			park.city.add_child(chair)
			chair.position=park.point(p,0.017)
			chair.rotation.y=(center(t)-p).angle()-PI/2

static func path_to(d,gate:String,p:Vector2,t:Array,speed:float) -> Dictionary:
	var north:bool=t[1]>0
	var lane:=40.2 if north else -37.7
	var route:=PackedVector2Array()
	if gate=="office":
		# Enter between the northern beds. Stay west of the fountain
		# approach for southbound lunches, clear of the event lawn.
		route.append_array(d.site.route("office","food").points)
		route.append(Vector2(-14.7,70.6))
		route.append(Vector2(-14.7,52.5))
		var cross_x:float=-22.1 if north else -49.0
		route.append(Vector2(cross_x,52.5))
		route.append(Vector2(cross_x,lane))
	elif north:
		route.append_array(d.site.route(gate,"sport").points)
		route.append(Vector2(-37,52.5))
		route.append(Vector2(-22.1,52.5))
		route.append(Vector2(-22.1,lane))
	else:
		route.append_array(d.site.route(gate,"sw").points)
		route.append(Vector2(-50,lane))
	if t.size()>4:
		if not north:route.append(Vector2(-22.1,lane))
		route.append(Vector2(-22.1,28.6 if north else -30.8))
		lane=route[-1].y
	# Step up to the seat on its outer side, not through the tabletop.
	var side:=signf(p.x-t[0])
	var x:float=t[0]+1.32*side
	route.append(Vector2(x,lane))
	route.append(Vector2(x,p.y))
	route.append(p)
	var length:=0.0
	for i in range(1,route.size()):length+=route[i-1].distance_to(route[i])
	return {"path":route,"minutes":maxi(1,ceili(length/speed))}

# Same 42-vertex lobes and effective radius as tools/north.cjs. Keep only
# nearby crowns for each table. No geometry queries in the draw loop.
static var canopy: Array=[]
const STRIDE:=5

static func index_crowns(layers:Dictionary):
	if not canopy.is_empty():return
	var xyz:=Marshalls.base64_to_raw(layers["Summer.Crowns"][0]).to_float32_array()
	var vertices:=PackedVector3Array()
	for index in range(0,xyz.size(),3):
		vertices.append(Vector3(xyz[index],xyz[index+1],xyz[index+2]))
	assert(vertices.size()%42==0)
	for t in TABLES:canopy.append([])
	for start in range(0,vertices.size(),42):
		var c:=Vector3.ZERO
		for i in 42:c+=vertices[start+i]
		c/=42.0
		var r:=0.0
		for i in 42:r+=vertices[start+i].distance_to(c)
		r*=0.78/42
		var ground:=Vector2(c.x,-c.z)
		var reach:=c.y+r*2+2
		for j in TABLES.size():
			if center(TABLES[j]).distance_squared_to(ground)<reach*reach:
				canopy[j].append([c,r*r])

static func shadow_mask(d,j:int,minute:int)->int:
	if d.date.leaves<0.25:return 0
	var sun:=Comfort.sun_direction(d.site.sunlight(d.date),minute)
	if sun==Vector3.ZERO:return 0
	var mask:=0
	for i in TABLES[j][3]:
		var p:=seat(TABLES[j],i)
		var eye:=Vector3(p.x,1.0,-p.y)
		for lobe in canopy[j]:
			var ray:Vector3=lobe[0]-eye
			var along:=ray.dot(sun)
			if along>0 and ray.length_squared()-along*along<lobe[1]:
				mask|=1<<i
				break
	return mask

# Admit an intact party near its own arrival. Prefer seats shaded at both
# ends of the break, with at least a majority covered at the first sample.
static func match_party(d,j:int,at:int,requests:Array)->Dictionary:
	var local:Dictionary=d.site.usage.bryant_picnics
	var capacity:int=TABLES[j][3]
	var chosen:={}
	var rank:=-INF
	var index:=-1
	for q in range(requests.size()):
		var group:Dictionary=requests[q]
		if group.at>at+local.lookahead:break
		if group.at<at or group.size>capacity:continue
		var early:=shadow_mask(d,j,group.at+local.walk)
		if early==0:continue
		var late:=shadow_mask(d,j,group.at+group.duration)
		# This scheduler offers a whole table only after the previous group leaves.
		var fit:=Comfort.party_fit(capacity,group.size,(1<<capacity)-1,early,late,local.circular)
		if fit.is_empty():continue
		var score:float=fit.shade+local.size_weight*group.size-local.delay_weight*(group.at-at)
		if score>rank:
			rank=score
			index=q
			chosen=group.duplicate()
			chosen.first=fit.slots[0]
	if index>=0:requests.remove_at(index)
	return chosen

static func populate(d,lunches:Array):
	var local:Dictionary=d.site.usage.get("bryant_picnics",{})
	if local.is_empty() or d.policy.blocked or d.account.chapter==0 or d.snow:return
	if not lunches.is_empty() and canopy.is_empty():
		index_crowns(JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).layers)
	var rng:=RandomNumberGenerator.new()
	rng.seed=70439+d.day*293
	var demand:float=(0.10 if d.rain else 0.42+0.58*d.date.leaves)*clampf(d.account.clean/70.0,0.4,1.0)
	var tables:=TABLES.duplicate()
	for y in [-28.77,30.85]:
		for x in EDGE_X:tables.append([x,y,0,3,true])
	for j in tables.size():
		var t:Array=tables[j]
		var action:="grove" if j<TABLES.size() else "edge"
		var stays:Array=d.reservations.get(action,[])
		var at:=rng.randi_range(470,578)
		var closing:=1320 if d.activity=="film" else 1150
		while at<closing:
			var busy:=at>=674 and (at<950 or closing==1320)
			var role:int=rng.randi_range(1,5)
			var gate: String="subway" if t[1]>0 else "south"
			var lunch:={}
			if action=="grove" and at>=local.arrivals.x-local.lookahead and at<=local.arrivals.y and not lunches.is_empty():
				lunch=match_party(d,j,at,lunches)
			var id:int=30000000+(d.day%365)*64000+j*2000+at
			if lunch.is_empty() and rng.randf()>demand*(0.96 if busy else 0.39):
				at+=rng.randi_range(15,43)
				continue
			var n:int=rng.randi_range(2,t[3]) if rng.randf()<(0.37 if role==4 else 0.66) else 1
			var first:int=rng.randi_range(0,t[3]-1)
			var depart:int=at+rng.randi_range(21,48)
			if not lunch.is_empty():
				role=0
				gate="office"
				at=lunch.at
				id=lunch.id
				n=lunch.size
				first=lunch.first
				depart=at+lunch.duration
			var party:=[]
			for k in n:
				var slot:int=(first+k)%t[3]
				var p:=seat(t,slot)
				var a:Dictionary=Intent.make(id+k*(1 if role==0 else 100000000),role,d.day,at,gate,gate,{})
				var trip:=path_to(d,gate,p,t,a.speed)
				depart=mini(depart,a.by-trip.minutes)
				party.append([a,trip,p,slot])
			for k in n:
				var a:Dictionary=party[k][0]
				var trip:Dictionary=party[k][1]
				var p:Vector2=party[k][2]
				var arrival:int=at+trip.minutes
				var stay:={"role":role,"start":arrival,"end":depart,"action":action,"slot":j*STRIDE+party[k][3],
					"point":p,"angle":(center(t)-p).angle(),"id":a.id,"peer":party[(k+1)%n][0].id if n>1 else -1}
				var back:PackedVector2Array=trip.path.duplicate()
				back.reverse()
				a.time=depart+trip.minutes
				a.grove_walk=true
				a.traces=[{"start":at,"end":arrival,"action":"walk","to":action,"path":trip.path},
					stay,{"start":depart,"end":a.time,"action":"walk","to":gate,"path":back}]
				a.visits.append(action)
				a.done=true
				d.people.append(a)
				stays.append(stay)
				d.metrics.free+=depart-arrival
				d.metrics.walk+=trip.minutes*2
				d.metrics.completion+=1
			at=depart+rng.randi_range(5,21)
		if not stays.is_empty():
			d.reservations[action]=stays
			d.guests[action]=true
