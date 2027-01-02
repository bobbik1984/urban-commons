extends RefCounted
# Site-independent decisions. Times are local minutes, solar angles are degrees.
# No city, role index, furniture model, clock, random stream or scene access.
const SAMPLE_START := 360
const SAMPLE_STEP := 15

static func sample_index(minute:int)->int:
	return roundi((minute-SAMPLE_START)/float(SAMPLE_STEP))

# X is solar altitude in degrees, Y the local bearing in radians.
# An absent track must not borrow a different site's sun.
static func solar_position(samples:Array,minute:float)->Vector2:
	var t:float=(minute-SAMPLE_START)/float(SAMPLE_STEP)
	if t<0 or t>samples.size()-1:return Vector2.INF
	var a:Array=samples[floori(t)]
	var b:Array=samples[ceili(t)]
	if a.size()<2 or b.size()<2:return Vector2.INF
	var fraction:=t-floorf(t)
	return Vector2(lerpf(a[0],b[0],fraction),lerp_angle(deg_to_rad(a[1]),deg_to_rad(b[1]),fraction))

static func pressure(samples:Array,minute:int,altitudes:Vector2,window:Vector4,wet:bool)->float:
	# Missing observations cannot justify turning visitors away.
	if wet or altitudes.x>=altitudes.y:return 0.0
	if window.x>=window.y or window.y>window.z or window.z>=window.w:return 0.0
	var sun:=solar_position(samples,minute)
	if not sun.is_finite():return 0.0
	var elevation:=sun.x
	var timing:=smoothstep(window.x,window.y,minute)*(1.0-smoothstep(window.z,window.w,minute))
	return smoothstep(altitudes.x,altitudes.y,elevation)*timing

# The same penalty can reduce a voluntary stop's weight or the probability
# of planning an exposed visit. It never opens a closed destination.
static func avoidance(exposure:float,sensitivity:float)->float:
	return clampf(exposure,0,1)*clampf(sensitivity,0,1)

static func sun_direction(samples:Array,minute:int)->Vector3:
	var index:=sample_index(minute)
	if index<0 or index>=samples.size() or samples[index].size()<2:return Vector3.ZERO
	var el:=deg_to_rad(samples[index][0])
	if el<=0:return Vector3.ZERO
	var yaw:=deg_to_rad(samples[index][1])
	return Vector3(cos(yaw)*cos(el),sin(el),-sin(yaw)*cos(el))

# Preserve individual variation. A later patch of shade is worth less than
# shade on arrival. Unknown shade gives no bonus, and never vetoes a solo seat.
static func seat_score(person:int,slot:int,early:int,late:int,preference:float)->float:
	var base:=sin(person*41.13+slot*7.6)*0.45
	return base+preference*shade_value(slot,early,late)/3.0

static func shade_value(slot:int,early:int,late:int)->int:
	return (2 if early&(1<<slot) else 0)+(1 if late&(1<<slot) else 0)

# One local seating unit, ordered along a bench or around a table.
# For larger sites split seats into units, each with its own occupancy mask.
static func party_fit(count:int,size:int,free:int,early:int,late:int,circular:bool)->Dictionary:
	if count>63 or size<1 or size>count:return {}
	var best:={}
	var high:=-1
	for start in range(count if circular else count-size+1):
		var covered:=0
		var value:=0
		var slots:=[]
		for k in size:
			var slot:=(start+k)%count
			if not (free&(1<<slot)):break
			slots.append(slot)
			if early&(1<<slot):covered+=1
			value+=shade_value(slot,early,late)
		if slots.size()==size and covered*2>size and value>high:
			high=value
			best={"slots":slots,"shade":value/float(size)}
	return best
