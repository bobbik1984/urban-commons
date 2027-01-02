extends RefCounted

# For playback and rewinding, retain the pose a visitor actually leaves behind.
static func initial(slot: int,cluster: bool) -> float:
	return (slot%4)*PI/2+PI/2 if cluster else PI

static func adjust(d,a: Dictionary,stay: Dictionary):
	var slot:int=stay.slot
	var anchor:Vector2=d.seat_points[slot]
	var last:Dictionary=pose(d,slot,stay.start)
	var neighbor:=Vector2.ZERO
	var best:=3.8
	for other in d.reservations.get("chairs",[]):
		if other.end<=stay.start or other.start>stay.start: continue
		var target:Vector2=other.get("settled",other.point)
		var dist:=anchor.distance_to(target)
		if dist<best:
			neighbor=target
			best=dist
	var social:bool=neighbor!=Vector2.ZERO and (a.social>0.43 or stay.peer!=-1)
	var intent:Vector2=anchor.direction_to(neighbor) if social else Vector2.from_angle(a.id*1.37+stay.start*0.3)
	var offset:=intent*(0.18+0.13*absf(sin(a.id*2.91)))
	# No moves outside the seating bay, nor close enough for chairs to overlap.
	var target:=anchor+offset
	for j in range(d.free):
		if j!=slot and target.distance_to(d.seat_points[j])<1.19:
			target=anchor+offset*0.22
	var yaw:=initial(slot,d.policy.cluster)
	if social: yaw=lerp_angle(yaw,intent.angle()-PI/2,0.76)
	else: yaw+=sin(a.id*3.18+stay.start*0.54)*0.83
	stay.settled=target
	stay.from_yaw=last.yaw
	stay.yaw=yaw
	d.moves[slot].append(stay)

static func progress(stay: Dictionary,m: float) -> float:
	return smoothstep(0.0,0.34,m-stay.start)

static func pose(d,slot: int,m: float) -> Dictionary:
	var changes:Array=d.moves[slot]
	for j in range(changes.size()-1,-1,-1):
		var stay:Dictionary=changes[j]
		if stay.start>m:continue
		var t:=progress(stay,m)
		return {"point":stay.point.lerp(stay.settled,t),"yaw":lerp_angle(stay.from_yaw,stay.yaw,t)}
	return {"point":d.seat_points[slot],"yaw":initial(slot,d.policy.cluster)}
