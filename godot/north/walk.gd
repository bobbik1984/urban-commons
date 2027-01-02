extends RefCounted
# Positions are in street-grid metres, time is 20 ticks per simulated minute.
# Only arrival demand is input. Seats, routes, meal durations and stops are live.
const T := 20
const START := 700
const END := 870
const TABLE := Vector2(6.7,36.2)
const BIN := Vector2(11.6,39.95)
const DOOR := Vector2(0,39.75)
const COURT := Rect2(4.15,35.05,5.1,2.25)
const GUEST := Vector2(8.55,36.2)
const HOST := Vector2(4.85,36.2)
const RAIL := [Vector2(7.65,37.55),Vector2(6.65,37.55),Vector2(5.65,37.55)]
# ID, arrival near the walk, preferred area, minutes for lunch, party
const DEMAND := [
	[2,712,5,34,0],[3,718,15,35,1],[4,718.85,15,35,1],[5,719.7,15,35,1],
	[9,729.85,25,32,0],[11,757,5,25,0],[13,769.85,15,31,2],
	[12,771,15,31,2],[17,789.45,25,24,0],[18,802,15,23,0]]
var seats := {}
var agents := {}
var events := []
var trees := []
var data: Dictionary
var grid := AStarGrid2D.new()
var tick := 0
var day := 1
var player := -1
var open := true
var layout := 0
var edits := []
var cursor := 0

func now() -> float:
	return START+tick/float(T)

func reset(source: Dictionary, seed_day: int, arrangement: int, commands: Array = []):
	data = source
	day = seed_day
	layout = arrangement
	edits = commands.duplicate(true)
	events.clear()
	seats.clear()
	agents.clear()
	trees.clear()
	tick = 0
	cursor = 0
	player = -1
	open = true
	for tree in source.trees:
		trees.append(Vector2(tree.x,tree.y))
	for s in source.seats:
		var id := int(s.id)
		if id < 158:
			continue
		var p := Vector2(s.x,s.y)
		var angle := float(s.angle)
		if layout == 1 and id == 160:
			p.x = 22.5
		if layout == 3 and id in [159,160,161]:
			angle = [5.235988,PI,7.330383][id-159]
			p = Vector2(15,38.4)-front(angle)*1.02
		seats[id] = {"p":p,"angle":angle,"owner":-1 if layout == 2 and id == 160 else 0}
	for row in DEMAND:
		var rng := RandomNumberGenerator.new()
		rng.seed = day*87179+row[0]*1741
		var id: int = row[0]
		# Personality persists across seeds. Spare time and walking speed vary.
		agents[id] = {"id":id,"rng":rng,"sport":0.2+0.19*(id%5),"party":row[4],
			"at":roundi((row[1]-START-2.5)*T),"area":row[2],"duration":row[3],
			"deadline":row[1]+row[3]+rng.randf_range(12,32),
			"speed":rng.randf_range(1.95,2.42),"state":"away","p":DOOR,
			"angle":-PI/2,"path":[],"seat":0,"food":true,"waste":false,"walk":0.0,
			"sit":0.0,"moving":false,"since":0,"until":0,"rail":-1,"noticed":false,"waiting":0}
	grid.region = Rect2i(0,140,121,24)
	grid.cell_size = Vector2.ONE*0.25
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	rebuild()
	apply_edits()

static func front(angle: float) -> Vector2:
	return Vector2(-sin(angle),cos(angle))

func approach(s: Dictionary) -> Vector2:
	return s.p+front(s.angle)*0.72

func clear(p: Vector2, extra: float) -> bool:
	if p.distance_to(BIN)<0.61+extra or p.distance_to(HOST)<0.56+extra:
		return false
	if absf(p.x-TABLE.x)<1.7+extra and absf(p.y-TABLE.y)<1.09+extra:
		return false
	for t in trees:
		if p.distance_squared_to(t)<pow(1.14+extra,2):
			return false
	return true

func rebuild():
	grid.fill_solid_region(grid.region,false)
	for cell in range(grid.region.get_area()):
		var key := Vector2i(cell%121,140+cell/121)
		var p := Vector2(key)*0.25
		if not clear(p,0):
			grid.set_point_solid(key)
			continue
		for s in seats.values():
			if p.distance_to(s.p)<0.57 or p.distance_to(s.p+front(s.angle)*0.28)<0.45:
				grid.set_point_solid(key)
				break

func valid(id: int,p: Vector2,angle: float) -> bool:
	if not seats.has(id) or seats[id].owner != 0 or not p.is_finite() or not is_finite(angle):
		return false
	var foot := p+front(angle)*0.72
	for q in [p,foot]:
		if not Rect2(2,35.5,26,4.6).has_point(q) or COURT.grow(0.6).has_point(q) or not clear(q,0.18):
			return false
		for a in agents.values():
			if a.state not in ["away","done"] and a.p.distance_to(q)<0.74:
				return false
		for other in seats:
			if other != id and (q.distance_to(seats[other].p)<0.87 or q.distance_to(approach(seats[other]))<0.57):
				return false
	return true

func move(id: int,p: Vector2,angle: float) -> bool:
	if not valid(id,p,angle):
		return false
	record([tick,id,p,angle])
	return true

func record(command: Array):
	edits.resize(cursor)
	edits.append(command)
	apply_edits()

func apply_edits():
	while cursor < edits.size() and edits[cursor][0] == tick:
		var e: Array = edits[cursor]
		cursor += 1
		if e[1] == 0:
			open = e[2]
			continue
		var s: Dictionary = seats[e[1]]
		s.p = e[2]
		s.angle = e[3]
		rebuild()
		for a in agents.values():
			if a.state == "seek" and seats[a.seat].owner!=a.id:
				choose_chair(a)
			elif not a.path.is_empty():
				var path := route(a.p,a.path.back())
				if not path.is_empty():
					a.path = path
				else:
					leave(a)

func advance(minute: float):
	var target := clampi(roundi((minute-START)*T),0,(END-START)*T)
	if target < tick:
		reset(data,day,layout,edits)
	while tick < target:
		tick += 1
		for a in agents.values():
			step(a)
		apply_edits()

func nearest(p: Vector2) -> Vector2i:
	var base := Vector2i((p*4).round())
	var best := Vector2i(-1,-1)
	var d := INF
	for x in range(base.x-3,base.x+4):
		for y in range(base.y-3,base.y+4):
			var key := Vector2i(x,y)
			var dist := p.distance_squared_to(Vector2(key)*0.25)
			if dist<d and grid.is_in_boundsv(key) and not grid.is_point_solid(key):
				best = key
				d = dist
	return best

func route(p: Vector2,end: Vector2) -> Array:
	var u := nearest(p)
	var v := nearest(end)
	if u.x < 0 or v.x < 0:
		return []
	var path := Array(grid.get_point_path(u,v))
	if not path.is_empty():
		path.append(end)
	return path

func change(a: Dictionary,state: String,minutes := 0.0):
	a.waiting = 0
	a.state = state
	a.since = tick
	a.until = tick+roundi(T*minutes)
	events.append([tick,a.id,state,a.seat])

func travel(a: Dictionary,state: String,p: Vector2) -> bool:
	a.path = route(a.p,p)
	if a.path.is_empty():
		return false
	change(a,state)
	return true

func shade(p: Vector2) -> float:
	var sun: Dictionary = data.sunlight[mini(data.sunlight.size()-1,tick/T)]
	var yaw := deg_to_rad(sun.yaw)
	var ray := Vector2.from_angle(yaw)/tan(deg_to_rad(sun.altitude))
	for t in data.trees:
		for l in t.lobes:
			if (p+ray*l[2]).distance_to(Vector2(l[0],l[1]))<l[3]:
				return 1.0
	return 0.0

func detour(a: Dictionary):
	var changed := []
	for other in agents.values():
		if other == a or other.state in ["away","done"] or other.p.distance_to(a.p)>2.0:
			continue
		var center := Vector2i((other.p*4).round())
		for dx in range(-3,4):
			for dy in range(-3,4):
				var key := center+Vector2i(dx,dy)
				var p := Vector2(key)*0.25
				if p.distance_to(other.p)<0.72 and p.distance_to(a.p)>0.16 and grid.is_in_boundsv(key) and not grid.is_point_solid(key):
					changed.append(key)
					grid.set_point_solid(key)
	var alternate := route(a.p,a.path.back())
	for key in changed:
		grid.set_point_solid(key,false)
	if not alternate.is_empty():
		a.path = alternate

func choose_chair(a: Dictionary):
	var best := -INF
	a.seat = 0
	for id in seats:
		var s: Dictionary = seats[id]
		if s.owner or absf(s.p.x-a.area)>13:
			continue
		var score: float = 1.4*shade(s.p)-absf(s.p.x-a.area)-0.08*a.p.distance_to(s.p)+a.rng.randf_range(0,0.55)
		for b in agents.values():
			if b == a or b.seat == 0:
				continue
			if b.seat == id:
				score -= 11
			elif b.party == a.party and a.party:
				score += 3.0/(1.0+s.p.distance_to(seats[b.seat].p))
		if score>best and not route(a.p,approach(s)).is_empty():
			best = score
			a.seat = id
	if a.seat == 0:
		leave(a)
	else:
		travel(a,"seek",approach(seats[a.seat]))

func leave(a: Dictionary):
	if a.seat and seats[a.seat].owner==a.id:
		seats[a.seat].owner = 0
	a.seat = 0
	if a.id == player:
		player = -1
	a.rail = -1
	if not travel(a,"return",DOOR):
		change(a,"blocked",0.5)

func watch(a: Dictionary):
	var choices := []
	for i in range(RAIL.size()):
		var busy := false
		for other in agents.values():
			if other.rail == i:
				busy = true
		if not busy:
			choices.append(i)
	if choices.size():
		a.rail = choices[a.rng.randi_range(0,choices.size()-1)]
		if travel(a,"approach",RAIL[a.rail]):
			return
	leave(a)

func spare(a: Dictionary) -> float:
	return a.deadline-now()-a.p.distance_to(DOOR)/a.speed-1.5

func step(a: Dictionary):
	a.moving = false
	match a.state:
		"away":
			if tick == a.at:
				a.p = Vector2(a.area+(-4.0 if a.id%2 else 4.0),40.45)
				choose_chair(a)
		"done": return
		"sit","eat","rise":
			var s: Dictionary = seats[a.seat]
			var progress := smoothstep(0.0,T*0.64,tick-a.since)
			a.sit = 1.0 if a.state=="eat" else (progress if a.state=="sit" else 1.0-progress)
			a.p = approach(s).lerp(s.p,a.sit)
			a.angle = s.angle
			if tick >= a.until:
				if a.state=="sit":
					change(a,"eat",a.duration+a.rng.randf_range(-3,2))
				elif a.state=="eat":
					a.waste = true
					change(a,"rise",0.7)
				else:
					s.owner = 0
					a.seat = 0
					var bin_busy := false
					for other in agents.values():
						if other.state in ["bin","drop"] and other.p.distance_to(BIN)<1.7:
							bin_busy = true
					if bin_busy or a.p.x < BIN.x-1 or spare(a)<2 or not travel(a,"bin",BIN+Vector2(0,-0.8)):
						leave(a)
		"drop":
			if tick>=a.until:
				a.food = false
				leave(a)
		"watch":
			if not open or spare(a)<1:
				leave(a)
			elif tick>=a.until:
				if player<0 and not a.food and spare(a)>4 and a.rng.randf()<a.sport:
					player = a.id
					a.rail = -1
					if not travel(a,"join",GUEST):
						leave(a)
				else:
					leave(a)
		"play":
			if not open or tick>=a.until or spare(a)<0.5:
				leave(a)
		"blocked":
			if tick>=a.until:
				leave(a)
		_:
			if a.state=="bin" and (tick-a.since>T*12 or spare(a)<1):
				leave(a)
				return
			if a.state in ["approach","join"] and (not open or spare(a)<1):
				leave(a)
				return
			# Claim on the final approach, leaving distant targets movable.
			if a.state=="seek" and seats[a.seat].owner==0 and a.p.distance_to(approach(seats[a.seat]))<1.55:
				seats[a.seat].owner = a.id
			if a.state=="seek" and (seats[a.seat].owner not in [0,a.id] or tick-a.since>18*T):
				if tick-a.since>18*T:
					if seats[a.seat].owner==a.id:
						seats[a.seat].owner = 0
					a.seat = 0
					leave(a)
					return
				choose_chair(a)
				return
			# One encounter per passing. A passerby may keep walking.
			if a.state=="return" and not a.noticed and a.p.distance_to(TABLE)<4.3:
				a.noticed = true
				if open and spare(a)>3 and a.rng.randf()<0.33+0.55*a.sport:
					watch(a)
					return
			if not a.path.is_empty():
				var next: Vector2 = a.p.move_toward(a.path.front(),a.speed/T)
				# A queue has a physical footprint. Yield briefly, then look for a free lane.
				for other in agents.values():
					if other == a or other.state in ["away","done"]:
						continue
					if next.distance_to(other.p)<0.55 and next.distance_to(other.p)<a.p.distance_to(other.p):
						a.waiting += 1
						if a.waiting%5==0:
							detour(a)
						if a.waiting>=10 and a.state=="bin":
							leave(a)
							return
						if a.waiting<12 or other.state in ["eat","sit","rise","watch","drop","play"]:
							return
						# Two walkers face to face. The right-hand walker steps aside.
						var side: Vector2 = (other.p-a.p).normalized().orthogonal()
						next = a.p+side*a.speed/T
						if not grid.is_in_boundsv(Vector2i((next*4).round())) or grid.is_point_solid(Vector2i((next*4).round())):
							return
						detour(a)
						break
				a.waiting = 0
				a.walk += a.p.distance_to(next)
				a.moving = true
				a.angle = rotate_toward(a.angle,(next-a.p).angle()-PI/2,0.48) if a.p!=next else a.angle
				a.p = next
				if not a.path.is_empty() and next==a.path.front():
					a.path.pop_front()
				return
			match a.state:
				"seek":
					seats[a.seat].owner = a.id
					change(a,"sit",0.7)
				"bin":
					a.angle = 0.0
					change(a,"drop",0.6)
				"approach":
					a.angle = (TABLE-a.p).angle()-PI/2
					change(a,"watch",a.rng.randf_range(1.1,3.1))
				"join":
					a.angle = PI/2
					change(a,"play",minf(spare(a),a.rng.randf_range(3.0,7.0)))
				"return": change(a,"done")
