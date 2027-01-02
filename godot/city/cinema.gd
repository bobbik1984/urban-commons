extends RefCounted
# A separate allotment for passers-by who decide to stay. The rest come in parties.
const WALK_INS:=72
const Intent:=preload("res://city/intent.gd")
var points:=PackedVector2Array()
var mats:=[]
var blocks:=[]

func layout(day:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=81193+day*367
	# Short staggered strips of blankets. Leave the two outside paths, a cross
	# aisle and a looser rear fringe by the library clear for latecomers.
	for side in [-1,1]:
		var x:float=-19.5+rng.randf_range(0,0.55)
		while x<39:
			var rear:=smoothstep(10,39,x)
			var y:=rng.randf_range(0.4,1.3)
			while y<22.8-1.7*(1+sin(x*0.41+side))*rear:
				var n:=mini(rng.randi_range(1,5),floori((23.4-y)/0.85))
				if n<1:break
				if rng.randf()<0.035+0.43*rear:
					y+=rng.randf_range(1.4,4.7)
					continue
				var a:=points.size()
				var spacing:=rng.randf_range(0.75,0.86)
				# Bend the crowd around the screen and leave scalloped edges at the back.
				var band:=y+0.5*spacing*(n-1)
				var u:=x-0.006*band*band+0.38*sin(0.52*band+side)+rng.randf_range(-0.16,0.16)
				if u< -21.05:
					y+=2.6
					continue
				for i in n:
					points.append(Vector2(u+rng.randf_range(-0.14,0.14),side*(y+i*spacing+rng.randf_range(-0.04,0.04))))
				blocks.append([a,points.size(),Vector2(u,side*(y+(n-1)*spacing/2)),spacing*n])
				y+=n*spacing+rng.randf_range(0.36,0.96)+rear*0.86
			x+=rng.randf_range(1.36,1.68)+rear*0.69
			if x>7 and x<9.7:x=9.7

static func path_to(d,gate:String,p:Vector2,speed:float) -> Dictionary:
	var north:=p.y>0
	var lane:=24.6 if north else -24.6
	var entry: String=("plaza" if gate=="subway" else "east") if north else ("sw" if gate=="south" else "terrace")
	var path:PackedVector2Array=d.site.route(gate,entry).points.duplicate()
	path.append(Vector2(path[-1].x,lane))
	path.append(Vector2(p.x+0.53,lane))
	path.append(p)
	var length:=0.0
	for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
	return {"path":path,"minutes":maxi(1,ceili(length/speed))}

func populate(d):
	var rng:=RandomNumberGenerator.new()
	rng.seed=13921+d.day*221
	var claims:Array=d.reservations.get("film",[])
	for b in blocks:
		var first:int=maxi(b[0],WALK_INS)
		var last:int=b[1]
		if last<=first:continue
		var center:Vector2=b[2]
		var north:=center.y>0
		var gate:String=("subway" if rng.randf()<0.66 else "ne") if north else ("south" if rng.randf()<0.58 else "lower")
		var home:String="subway" if north else "south"
		var role:int=rng.randi_range(0 if d.date.weekday else 1,5)
		# Early parties favour the front. Office workers arrive after work.
		var t:=clampf(0.26*(center.x+20)/60+0.74*pow(rng.randf(),0.78),0,1)
		var at:int=roundi(lerpf(d.session[1],d.session[2]-6,t))
		if role==0:at=maxi(at,rng.randi_range(1055,1125))
		var depart:int=d.session[3]+rng.randi_range(0,14)
		if rng.randf()<0.08:depart-=rng.randi_range(16,60)
		var begin:=depart
		for slot in range(first,last):
			var id:int=60000000+(d.day%365)*4096+slot
			var p:=points[slot]
			var a:Dictionary=Intent.make(id,role,d.day,at,gate,home,{})
			a.audience=true
			a.by=d.session[4]
			var into:=path_to(d,gate,p,a.speed)
			var out:=path_to(d,home,p,a.speed)
			out.path.reverse()
			var arrival:int=at+into.minutes
			begin=mini(begin,arrival)
			var stay:={"id":id,"role":role,"action":"film","slot":slot,"point":p,"start":arrival,"end":depart,
				"peer":-1 if last-first==1 else (id+1 if slot+1<last else id-1)}
			a.time=depart+out.minutes
			a.traces=[{"start":at,"end":arrival,"action":"walk","to":"film","path":into.path},stay,
				{"start":depart,"end":a.time,"action":"walk","to":home,"path":out.path}]
			a.visits.append("film")
			a.done=true
			claims.append(stay)
			d.people.append(a)
			d.metrics.completion+=1
			d.metrics.walk+=into.minutes+out.minutes
			d.metrics.free+=depart-arrival
		if first==b[0] and rng.randf()<0.77:
			mats.append([center,b[3],begin,depart])
	d.reservations.film=claims
	d.guests.film=true
