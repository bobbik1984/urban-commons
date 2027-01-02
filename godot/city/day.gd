extends RefCounted
const Cinema:=preload("res://city/cinema.gd")
var cinema
var visible_trips:=[]
const Comfort := preload("res://city/comfort.gd")
const Chairs := preload("res://city/chairs.gd")
const Picnics := preload("res://city/picnics.gd")
const Intent := preload("res://city/intent.gd")
const Places := preload("res://city/places.gd")
const OPEN := 360
const END := 1410
var site
var people := []
var regulars := {}
var reservations := {}
var schedule := {}
var metrics := {}
var ledger := []
var policy := {}
var date := {}
var day := 0
var account := {}
var session := []
var activity := ""
var rain := false
var snow := false
var free := 0
var stalls := 0
var restore := false
var guests := {}
var contacts := {}
var seat_points := []
var moves := []
var rugs := []
var picnic_groups:=0
var picnic_minutes:=0
var skipped := {}

func generate(calendar: Array,book: Dictionary,settings: Dictionary,definition=null)->bool:
	if calendar.is_empty():return false
	if definition!=null and (not definition is Dictionary or not Places.Catalog.valid(definition)):return false
	policy = settings.duplicate(true)
	account = book.duplicate(true)
	day = book.day
	site=Places.new(policy.london,policy.blocked or book.chapter==0,definition if definition!=null else {})
	date=site.local_day(calendar[day%calendar.size()])
	regulars = account.memory
	contacts = account.contacts
	for a in [people,seat_points,moves,rugs,ledger,session]:
		a.clear()
	for d in [schedule,reservations,guests,skipped]:
		d.clear()
	metrics = {"free":0,"paid":0,"lost":0,"walk":0,"returns":0,"income":0,"cost":0,
		"meet":0,"diversity":0,"trips":0,"completion":0,"service":0}
	prepare()
	cinema=null
	if activity=="film":
		cinema=Cinema.new()
		cinema.layout(day)
	arrivals()
	var roles := {}
	for m in range(OPEN,END+1):
		if not schedule.has(m):
			continue
		for a in schedule[m]:
			if a.time!=m:
				continue
			if a.visits.is_empty():
				a.memory = regulars.get(a.id,{}).duplicate(true)
			decide(a,m)
			if a.visits.size():
				roles[a.role]=true
	var individual_trips:=people.size()
	var individual_free:int=metrics.free
	picnic_groups=0
	picnic_minutes=0
	var lunches:=Picnics.populate(self)
	Picnics.crossings(self)
	if cinema:cinema.populate(self)
	# Paved bays count as visits and free time. Keep the existing base
	# maintenance cohort and lawn wear separate from this new seating sample.
	preload("res://city/grove.gd").populate(self,lunches)
	visible_trips.clear()
	for step in range(END/10+1):visible_trips.append([])
	for i in people.size():
		var a:Dictionary=people[i]
		for step in range(a.at/10,(a.time-1)/10+1):
			# Entirely seated parties are already on the GPU for these ten minutes.
			if a.get("audience",false) and a.traces[1].start<=step*10 and a.traces[1].end>=(step+1)*10:continue
			visible_trips[step].append(i)
		if a.visits.size():roles[a.role]=true
	metrics.diversity = roles.size()
	metrics.trips = people.size()
	account.balance += metrics.income-metrics.cost
	account.day += 1
	# Preserve the 120-party maintenance model as the sampling density changes.
	var weight:=120.0/Picnics.MAX_GROUPS
	account.clean = clampi(account.clean+policy.staff*6-5-int(individual_trips/36)-int(picnic_groups*weight/48),10,100)
	account.wear = clampi(account.wear+int((individual_free+picnic_minutes*weight)/1900)+(5 if activity!="" else 0)-policy.staff,0,100)
	account.total_free += metrics.free
	account.total_income += metrics.income
	account.total_cost += metrics.cost
	account.total_trips += people.size()
	ledger.sort_custom(func(a,b):return a[0]<b[0])
	return true

func add(m: int,reason: String,amount: int):
	ledger.append([m,reason,amount])
	if amount>0:
		metrics.income+=amount
	else:
		metrics.cost-=amount

func prepare():
	rain = policy.weather==1
	snow = policy.weather==2
	var deck:bool=date.ice!="off"
	restore=site.uses.has("lawn") and (date.lawn=="restore" or (account.wear>=90 and not deck))
	free=site.uses.get("chairs",{}).get("capacity",0)
	if site.usage.get("movable",false):free=mini(free,policy.chairs)
	if account.chapter==0:free=mini(free,3)
	stalls=mini(policy.stalls,mini(int(date.stalls),site.uses.get("market",{}).get("capacity",0)))
	for i in range(free):
		seat_points.append(site.seat_point(i,policy.cluster))
		moves.append([])
	add(OPEN,"clean",-policy.staff*24)
	add(OPEN,"furniture",-free)
	if site.uses.has("food"):add(site.uses.food.get("from",OPEN),"vendors",policy.vans*(6 if rain or snow or account.clean<35 else 10))
	if stalls:
		add(540,"market",stalls*(1 if account.clean<35 else 2) if date.shops=="open" else -stalls)
	if deck:
		add(420,"ice",-24 if date.ice=="open" else -58)
	if restore:
		add(420,"restore",-22)
		account.wear = maxi(0,account.wear-18)
	activity = ""
	var events:Array=site.profile.get("events",[])
	if account.chapter==3 and (deck or restore) and site.profile.get("sessions",{}).has("music"):
		if policy.event:activity="music"
	elif not deck and not restore and policy.event<events.size():
		activity=events[policy.event]
	if activity!="":
		session=site.profile.sessions[activity].duplicate()
		if (rain or snow) and activity!="music":
			add(session[0],"cancel",-16)
			activity=""
			session=[]
		else:
			add(session[0],"setup",-52)
			add(session[2],"sponsor",65)
			add(session[4],"remove",-18)
	if policy.dining and site.profile.get("convertible",false):
		add(1020 if policy.dining==1 else 540,"dining",-12)

func arrivals():
	var rng := RandomNumberGenerator.new()
	rng.seed = 8491+day*3217
	var roster := [0,1,2,3,4,5,6,7,8]
	# Ordinary visitors, commuters and workers all have destinations outside the park.
	var flows:Array=site.profile.flows
	var commute:Array=site.profile.get("commute",[])
	for i in range(132):
		var role: int = roster[i%9] if i<18 else i%6
		if role==0 and (not date.weekday or commute.is_empty()):
			continue
		var persistent := role not in [2,5]
		var id := i if persistent else 10000+day*200+i
		var t := rng.randi_range(412,1170)
		if role==0:
			t = rng.randi_range(site.usage.break_start.x,site.usage.break_start.y)
		elif role==4:
			t = rng.randi_range(450,850)
		elif role==6 or role==7:
			t = maxi(OPEN,site.uses.get("food",{}).get("from",OPEN)-6) if role==6 else 375+(i/9)*380
		elif role==8:
			t = 675+i*16
		elif i%3==0:
			t = rng.randi_range(670,780)
		if role==6 and (not site.uses.has("food") or i/9>=policy.vans) or role==7 and i/9>=policy.staff:
			continue
		if role==8 and not site.uses.has("music"):
			continue
		var prior: Dictionary = regulars.get(id,{})
		var satisfaction := 0
		for v in prior.values():
			satisfaction += int(v)
		var show_up := 0.85 if prior.is_empty() else clampf(0.83+satisfaction*0.037,0.32,1)
		if role<6 and i>=9 and rng.randf()>show_up*clampf(0.6+account.clean*0.004,0.6,1):
			continue
		if not prior.is_empty():
			metrics.returns+=1
		var flow:Array=flows[i%flows.size()]
		if role==0:
			spawn(id,role,t,commute[0],commute[0])
			spawn(id,role,1050+i%62,commute[0],commute[1])
		else:
			spawn(id,role,t,flow[0],flow[1])
	if date.ice=="open" and site.profile.has("winter_trip"):
		var winter:Array=site.profile.winter_trip
		for i in range(66):
			spawn(700+i,1+i%5,rng.randi_range(695,760),winter[0],winter[1])
	if activity!="" and site.profile.has("audience"):
		var gates:Array=site.profile.audience
		for i in range(mini(50,site.uses[activity].capacity)):
			var t: int = rng.randi_range(maxi(session[1],session[2]-55),session[2]-11)
			spawn(500+i,1+i%5,t,gates[0] if i%2 else gates[1],gates[0])

func spawn(id: int,role: int,minute: int,start: String,home: String):
	if site.route(start,home).is_empty():return
	if role==6 and site.route(start,"food").is_empty():return
	var a = Intent.make(id,role,day,minute,start,home,regulars.get(id,{}))
	a.here=start
	a.pos=site.nodes[start]
	a.friends=contacts.get(id,[])
	if activity!="" and (id>=500 and id<550 or minute>=session[1] and role<6):
		a.by = maxi(a.by,session[3]+20)
	if role==6: a.by=site.uses.food.get("until",END)+20
	if role==7: a.by=minute+380
	a.by=mini(END,a.by)
	people.append(a)
	queue(a,minute)

func queue(a: Dictionary,minute: int):
	a.time = minute
	if not schedule.has(minute):
		schedule[minute]=[]
	schedule[minute].append(a)

func phase(m: int) -> int:
	if session.is_empty():
		return 0
	var n := 0
	for stamp in session:
		if m>=stamp:
			n+=1
	return n if n<5 else 0

func capacity(k: String,m: int) -> int:
	if not site.uses.has(k):return 0
	var use:Dictionary=site.uses[k]
	if k==activity and phase(m)==2:
		return cinema.points.size() if k=="film" else use.capacity
	if m<use.get("from",OPEN) or m>=use.get("until",END):return 0
	if (rain or snow) and use.get("dry",false):return 0
	match k:
		"lawn":
			if restore or date.ice!="off" or phase(m)>0 and activity!="music":return 0
		"food":return use.capacity*policy.vans
		"market":return stalls if date.shops=="open" else 0
		"skate":return use.capacity if date.ice=="open" else 0
		"chairs":return free-paid_seats(m)
		"cafe":return use.capacity+paid_seats(m)
		"film","stage","yoga":return 0
		"library":return use.capacity if policy.library else 0
		"music":
			if activity=="music":return 0
	return use.capacity

func paid_seats(m: int) -> int:
	if not site.profile.get("convertible",false) or policy.dining==0 or m<(1020 if policy.dining==1 else 540):
		return 0
	return free/2

func journey(source: String,dest: String,origin: Vector2,target: Vector2,speed: float) -> Dictionary:
	var route: Dictionary=site.route(source,dest)
	if route.is_empty(): return {}
	var path: PackedVector2Array=route.points.duplicate()
	path[0]=origin
	if path.size()==1: path.append(target)
	else: path[-1]=target
	var length:=0.0
	for i in range(1,path.size()): length+=path[i-1].distance_to(path[i])
	return {"path":path,"walk":maxi(1,ceili(length/speed))}

func offers(a: Dictionary,m: int) -> Array:
	var options := []
	for k in site.uses:
		var use:Dictionary=site.uses[k]
		if not site.nodes.has(k) or k in a.visits or k==a.home: continue
		if not Intent.TASTES[a.role].has(k) and (a.role>=6 or k not in ["film","stage","yoga","skate","market","rent","music"]): continue
		var way: Dictionary = site.route(a.here,k)
		if way.is_empty(): continue
		var at := m+maxi(1,ceili(way.length/a.speed))
		var count := capacity(k,at)
		if k=="film":count=mini(count,Cinema.WALK_INS)
		var scheduled: bool=k==activity and activity!=""
		var close:int=use.get("until",END)
		if scheduled: close=END
		if k=="lawn" and not session.is_empty() and at<session[0] and activity!="music": close=session[0]
		var price:int=use.get("price",0)
		var interest := 1.0
		if scheduled: interest=25.0 if a.id>=500 and a.id<550 else 4.0
		if a.id>=700 and a.id<800 and k in ["skate","market"]: interest=9.0
		if k=="chairs":interest=1.4 if site.usage.get("movable",false) and policy.cluster and a.social>0.5 else 0.95
		if use.get("exposed",false) and a.role<6:
			interest*=1.0-Comfort.avoidance(site.exposure(date,at,rain or snow),site.usage.get("exposed",0.0))
		if (rain or snow) and k in ["chairs","cafe","fountain"]: interest*=0.12
		var stay := maxi(3,roundi(Intent.DWELL[k]*a.rng.randf_range(0.65,1.5)))
		if a.role>=6:
			stay=mini(85,a.by-at-12)
			price=0
		if scheduled and count>0: stay=session[3]-at+a.rng.randi_range(0,6)
		var slot := -1
		var friend := false
		var busy := {}
		var playing := false
		var performer_end := 0
		for claim in reservations.get(k,[]):
			if claim.end<=at or claim.start>=at+stay: continue
			busy[claim.slot]=true
			if claim.start<=at:
				if claim.id in a.friends: friend=true
				playing=true
				if claim.role==8: performer_end=maxi(performer_end,claim.end)
		if k=="music" and not scheduled and a.role!=8:
			if performer_end<=at: continue
			close=mini(close,performer_end)
		if k=="sport" and playing:
			if a.social<0.25: continue
			interest=1.6
		var score := -INF
		var early:=0
		var late:=0
		var preference:=0.0
		if k=="chairs":
			early=site.seat_mask(date,seat_points,policy.cluster,at)
			late=site.seat_mask(date,seat_points,policy.cluster,at+stay-1)
			var sensitivity:float=site.usage.get("meal",0.0) if a.role==0 else site.usage.get("exposed",0.0)
			preference=Comfort.avoidance(site.exposure(date,at,rain or snow),sensitivity)
		for candidate in range(count):
			if busy.has(candidate): continue
			# Existing readers can stay. Keep the convertible seats free for service.
			if k=="chairs" and candidate>=free-paid_seats(at+stay-1): continue
			var value:=Comfort.seat_score(a.id,candidate,early,late,preference)
			if value>score:
				slot=candidate
				score=value
			if k!="chairs":break
		if slot<0 or stay<=0:
			if k=="chairs" and a.role<6 and not skipped.has(a.id): skipped[a.id]=true
			continue
		var pos := position(k,slot)
		var trip := journey(a.here,k,a.pos,pos,a.speed)
		at=m+trip.walk
		if slot>=capacity(k,at): continue
		if scheduled: stay=session[3]-at+2+a.id%5
		if k=="chairs" and slot>=free-paid_seats(at+stay-1): continue
		if k=="music" and not scheduled and a.role!=8:
			stay=mini(stay,close-at)
			if stay<2: continue
		var conflict:=false
		for claim in reservations.get(k,[]):
			if claim.slot==slot and claim.end>at and claim.start<at+stay:
				conflict=true
				break
		if conflict: continue
		var back: int=journey(k,a.home,pos,site.nodes[a.home],a.speed).walk
		options.append({"key":k,"price":price,"walk":trip.walk,"back":back,"slots":1,
			"slot":slot,"stay":stay,"close":close,"friend":friend,"interest":interest,"queue":busy.size()/3})
	return options

func activity_counts(minute: float) -> Dictionary:
	var counts: Dictionary={}
	for a in people:
		if minute<a.at or minute>=a.time: continue
		for part in a.traces:
			if part.start<=minute and minute<part.end:
				counts[part.action]=counts.get(part.action,0)+1
				break
	return counts

static func blanket_center(group: int) -> Vector2:
	var row:=group/6
	return Vector2((group%6-2.5)*6.2+sin(group*2.15)*1.66+(row%2)*1.15,(row-1.5)*5.85+cos(group*1.63)*1.12)

func position(k: String,slot: int) -> Vector2:
	var p: Vector2 = site.nodes[k]
	if k=="chairs":
		return seat_points[slot] if moves[slot].is_empty() else moves[slot][-1].settled
	var row:Dictionary=site.uses[k]
	if slot<row.get("anchors",[]).size():return row.anchors[slot]
	if row.get("layout")=="deck":
		return Places.deck_position(slot)
	if k=="food":
		return site.cart(slot%policy.vans)+Vector2((slot/policy.vans-(site.uses.food.capacity-1)*0.5)*1.08,-2.9)
	if row.get("layout")=="ping":
		return Places.PING+Places.PLAYERS[slot]
	if k=="film":return cinema.points[slot]
	if k in ["stage","yoga","lawn"]:
		# Small parties share a blanket, with larger gaps between parties.
		var rank := (slot*19)%72
		var group := rank/3
		return p+blanket_center(group)+Vector2.from_angle(rank*TAU/3+0.3*group)*1.04
	if k=="skate":
		return Vector2(-18+slot%8*5.9,-12+slot/8*8.0)
	if k=="market":
		return Vector2(-24+slot%12*4.5,18+slot/12)
	if k=="library":
		return p+Vector2(slot%2,slot/2-3)
	return p+Vector2(slot%4-1.5,slot/4-1)*1.15

func decide(a: Dictionary,m: int):
	if a.role==6 and a.visits.is_empty():
		var p: Vector2=site.cart(a.id/9)-Vector2(0,1.63)
		var approach:=journey(a.here,"food",a.pos,p,a.speed)
		var start: int=m+approach.walk
		var close:int=site.uses.food.get("until",END)
		var back:int=journey("food",a.home,p,site.nodes[a.home],a.speed).walk
		close=mini(close,a.by-back)
		if start>=close:
			a.done=true
			var exit_trip:=journey(a.here,a.home,a.pos,site.nodes[a.home],a.speed)
			a.time=m+exit_trip.walk
			a.traces.append({"start":m,"end":a.time,"action":"walk","to":a.home,"path":exit_trip.path})
			metrics.walk+=exit_trip.walk
			metrics.completion+=1
			return
		a.traces.append({"start":m,"end":start,"action":"walk","to":"food","path":approach.path})
		a.traces.append({"start":start,"end":close,"action":"food","slot":-1,"point":p,"peer":-1})
		metrics.walk+=approach.walk
		metrics.service+=close-start
		a.visits.append("food")
		a.here="food"
		a.pos=p
		queue(a,close)
		return
	var o: Dictionary = Intent.choose(a,offers(a,m),m) if a.visits.size()<5 else {}
	var finish := o.is_empty()
	var dest: String = a.home if finish else o.key
	var end: Vector2 = site.nodes[dest] if finish else position(dest,o.slot)
	var route := journey(a.here,dest,a.pos,end,a.speed)
	var points: PackedVector2Array=route.path
	var travel: int=route.walk
	var arrival := m+travel
	a.traces.append({"start":m,"end":arrival,"action":"walk","to":dest,"path":points})
	metrics.walk+=travel
	if finish:
		a.done=true
		a.time=arrival
		metrics.completion+=1
		if a.id<500:
			regulars[a.id]=a.memory
		if skipped.has(a.id) and not "chairs" in a.visits and not "cafe" in a.visits:
			metrics.lost+=1
			skipped.erase(a.id)
			Intent.remember(a,"chairs",false)
		return
	a.cash-=o.price
	a.visits.append(dest)
	a.energy=maxf(0,a.energy-0.13)
	var until: int = arrival+o.stay
	var stay := {"role":a.role,"start":arrival,"end":until,"action":dest,"slot":o.slot,"point":end,"id":a.id,"peer":-1}
	if not reservations.has(dest): reservations[dest]=[]
	for peer in reservations[dest]:
		if peer.end<=arrival or peer.start>=until or peer.id==a.id or peer.peer!=-1:
			continue
		if peer.id in a.friends or a.rng.randf()<a.social*0.6:
			peer.peer=a.id
			stay.peer=peer.id
			metrics.meet+=1
			if a.id<500 and peer.id<500:
				for pair in [[a.id,peer.id],[peer.id,a.id]]:
					if not contacts.has(pair[0]): contacts[pair[0]]=[]
					if not pair[1] in contacts[pair[0]]: contacts[pair[0]].append(pair[1])
			break
	if dest=="chairs" and site.usage.get("movable",false):
		Chairs.adjust(self,a,stay)
		end=stay.settled
	reservations[dest].append(stay)
	a.traces.append(stay)
	guests[dest]=true
	if a.role>=6:
		metrics.service+=o.stay
	elif o.price>0:
		metrics.paid+=1
		add(arrival,dest,site.uses[dest].get("income",0))
	else:
		metrics.free+=o.stay
	Intent.remember(a,dest,account.clean>30 and o.queue<4 and not ((rain or snow) and dest in ["chairs","cafe"]))
	a.here=dest
	a.pos=end
	queue(a,until)

static func sample(a: Dictionary,minute: float) -> Dictionary:
	for part in a.traces:
		if part.start>minute: break
		if minute>=part.end: continue
		var t: float = (minute-part.start)/(part.end-part.start)
		if part.action!="walk":
			var p: Vector2 = part.point
			var heading: float = part.get("angle",a.id*0.72)
			if part.has("settled"):p=p.lerp(part.settled,Chairs.progress(part,minute))
			if part.action=="skate":
				var speed: float = 2.0+(a.id%7)*0.39
				var phase: float = a.id*2.39
				var f: float = t*TAU*speed+phase
				var weight := smoothstep(0,0.13,t)*(1-smoothstep(0.78,0.97,t))
				var u := Vector2(sin(f),cos(f*0.67+phase))
				var center := Vector2(4,0)
				var diam := Vector2(19.5,12.6) if a.id%3 else Vector2(6.0,4.0)
				var curve := center+u*diam
				if a.id%3==0: curve+=Vector2((a.id%5-2)*4,(a.id%2-0.5)*9)
				p=p.lerp(curve,weight)
				heading=Vector2(cos(f),-0.67*sin(f*0.67+phase)).angle()
			return {"p":p,"action":part.action,"angle":heading,"t":t,"slot":part.slot,"peer":part.peer,"settle":smoothstep(0.27,0.57,minute-part.start) if part.has("settled") else (smoothstep(0,0.18,minute-part.start)*smoothstep(0,0.18,part.end-minute) if part.action in ["grove","edge"] else 1.0)}
		var path: PackedVector2Array = part.path
		var length := 0.0
		for i in range(1,path.size()): length+=path[i-1].distance_to(path[i])
		var left := t*length
		for i in range(1,path.size()):
			var v := path[i]-path[i-1]
			if left<=v.length() or i==path.size()-1:
				var p := path[i-1]+v.normalized()*left
				p+=v.normalized().orthogonal()*minf(1.0,minf(left,v.length()-left))*((a.id%7-3)*(0.055 if a.get("grove_walk",false) else 0.27))
				return {"p":p,"action":"walk","angle":v.angle(),"t":t,"to":part.to}
			left-=v.length()
	return {}
