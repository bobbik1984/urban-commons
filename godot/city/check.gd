extends SceneTree
const Season := preload("res://city/season.gd")
const Day := preload("res://city/day.gd")

func verify(s):
	var d = s.today
	assert(d.metrics.completion==d.people.size())
	assert(d.account.balance==s.book.balance+d.metrics.income-d.metrics.cost)
	for a in d.people:
		assert(a.done and a.time<=a.by,str([a.id,a.time,a.by,a.visits]))
		var t=a.at
		var point=d.site.nodes[a.source]
		for part in a.traces:
			assert(t==part.start and part.end>t)
			if part.action=="walk":
				assert(point.is_equal_approx(part.path[0]))
				var length:=0.0
				for i in range(1,part.path.size()):
					length+=part.path[i-1].distance_to(part.path[i])
				assert(part.end-part.start==maxi(1,ceili(length/a.speed)))
				if part.to=="film":
					assert(part.path[-1].x>Day.Places.SCREEN.x)
				if part.to=="film" or a.visits.has("film"):
					for j in range(1,part.path.size()):
						var nearest:=Geometry2D.get_closest_point_to_segment(Day.Places.SCREEN,part.path[j-1],part.path[j])
						assert(nearest.distance_to(Day.Places.SCREEN)>9.1)
				point=part.path[-1]
			else:
				assert(point==part.point)
				if part.action=="chairs":
					point=part.get("settled",point)
					assert(part.slot<d.capacity("chairs",part.end-1))
				if part.action=="music" and a.role!=8 and d.activity!="music":
					assert(d.reservations.music.any(func(r):return r.role==8 and r.start<=part.start and r.end>=part.end))
			t=part.end
		assert(point==d.site.nodes[a.home])
	for k in d.reservations:
		var slots={}
		for r in d.reservations[k]:
			assert(not slots.has(r.slot) or slots[r.slot]<=r.start,str([k,r]))
			slots[r.slot]=r.end

func lunch_counts(d,m:int)->Dictionary:
	const Grove:=preload("res://city/grove.gd")
	var result:={"grove":0,"lawn":0,"shade":0,"edge":0,"chairs":0}
	for action in ["grove","lawn","edge","chairs"]:
		for stay in d.reservations.get(action,[]):
			if stay.role!=0 or m<stay.start or m>=stay.end:continue
			result[action]+=1
			if action=="grove" and Grove.shadow_mask(d,stay.slot/Grove.STRIDE,m)&(1<<(stay.slot%Grove.STRIDE)):
				result.shade+=1
	print("office ",m," ",result," all ",d.activity_counts(m))
	return result

func _initialize():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json"))
	var s=Season.new(data.calendar)
	verify(s)
	for i in range(12):
		var xy=data.layouts[1][i]
		assert(s.today.seat_points[i].is_equal_approx(Vector2(xy[0],xy[1])))
	for m in [720,736,750,780]:
		var lunch:=lunch_counts(s.today,m)
		assert(lunch.grove>=20 and lunch.lawn+ lunch.edge<lunch.grove/4)
		assert(lunch.shade>=lunch.grove*0.8)
	assert(s.today.activity_counts(736).lawn*2<s.today.activity_counts(842).lawn)
	assert(s.today.site.exposure(s.today.date,720,false)>0.9)
	assert(s.today.site.exposure(s.today.date,900,false)==0.0)
	assert(s.today.site.exposure(data.calendar[195],720,false)==0.0)
	for a in s.today.people:
		if a.role==0 and "grove" in a.visits:
			assert(a.source=="office" and a.home=="office")
	var counts=s.today.activity_counts(736)
	assert(counts.get("chairs",0)>0 and counts.get("food",0)>0 and counts.get("sport",0)>=2)
	assert(counts.get("lawn",0)>50 and counts.walk>5)
	# The early grounds crew may be on the lawn before the first picnic.
	for stay in s.today.reservations.lawn:
		if stay.start<=380 and stay.end>380:assert(stay.role==7)
	var places=s.today.rugs.duplicate(true)
	var movements=s.today.moves.duplicate(true)
	var changes:=0
	for i in range(12):
		var initial:Vector2=s.today.seat_points[i]
		var last:=initial
		for move in s.today.moves[i]:
			assert(last.is_equal_approx(move.point))
			assert(move.settled.distance_to(initial)<0.32)
			assert(Day.Chairs.pose(s.today,i,move.start).point.is_equal_approx(move.point))
			assert(Day.Chairs.pose(s.today,i,move.end-0.1).point.is_equal_approx(move.settled))
			last=move.settled
			changes+=1
		assert(Day.Chairs.pose(s.today,i,Day.OPEN).point==initial)
	assert(changes>12)
	print("Midday ",counts," chair adjustments ",changes)
	assert(s.today.activity_counts(0).is_empty() and s.today.activity_counts(Day.END).is_empty())
	var original=s.today.metrics.duplicate()
	s.replan()
	assert(s.today.metrics==original and s.book.balance==500)
	assert(s.today.moves==movements and s.today.rugs==places)
	var path=s.today.site.route("office","chairs").length
	s.settings.blocked=true
	s.replan()
	assert(s.today.site.route("office","chairs").length>path)
	assert(not s.today.guests.has("grove"))
	s.settings.blocked=false
	s.mark_baseline()
	s.settle()
	assert(s.baseline.is_empty())
	assert(s.today.metrics.returns>0 and s.book.contacts.size()>0)
	print("first ",original," returns ",s.today.metrics.returns)
	var saved=s.snapshot()
	var next=s.today.metrics.duplicate()
	s.settle()
	assert(s.restore(saved) and s.today.metrics==next and s.report.size()==1)
	assert(not s.restore({}))
	for pair in [["settings","staff",9],["book","chapter",16],["book","memory",{1:"bad"}],["settings","dining",8]]:
		var corrupt=saved.duplicate(true)
		corrupt[pair[0]][pair[1]]=pair[2]
		assert(not s.restore(corrupt) and s.snapshot()==saved)
	for key in ["baseline","report"]:
		var corrupt=saved.duplicate(true)
		corrupt[key]={"free":20} if key=="baseline" else [[]]
		assert(not s.restore(corrupt) and s.snapshot()==saved)
	for event in [1,2,3]:
		s.settings.event=event
		s.replan()
		verify(s)
		assert(s.today.guests.has(s.today.activity))
		assert(s.today.activity_counts(s.today.session[2]).get("lawn",0)==0)
		for a in s.today.people:
			if a.id>=500 and a.id<550: assert(a.at>=s.today.session[1])
		print("event ",s.today.activity," ",s.today.reservations[s.today.activity].size())
	s.settings.weather=1
	s.replan()
	assert(s.today.activity=="" and not s.today.guests.has("lawn"))
	assert(s.today.rugs.is_empty() and s.today.picnic_groups==0)
	assert(lunch_counts(s.today,736).grove==0)
	s.settings.weather=0
	s.settings.event=0
	assert(s.switch_date(26) and not s.today.date.weekday)
	assert(lunch_counts(s.today,736).grove==0)
	assert(s.switch_date(21))
	s.book.wear=95
	s.replan()
	assert(not s.today.guests.has("lawn") and lunch_counts(s.today,736).grove>0)
	for d in [135,195,230,280,300]:
		assert(s.switch_date(d))
		verify(s)
		print(s.today.date.date," ",s.today.date.ice," ",s.today.stalls," ",s.today.metrics)
	s.reset(false,true)
	for i in range(5):
		match i:
			0: s.settings.staff=2
			1: s.settings.blocked=false
			2: s.settings.chairs=10
			3: s.settings.event=1
			4: s.settings.vans=2;s.settings.staff=1
		s.replan()
		print("chapter ",s.book.chapter," ",s.today.metrics)
		assert(s.passed())
		s.settle()
	assert(s.book.chapter==5)
	for day in [21,194,300]:
		s.reset(false,true)
		s.book.day=day
		s.book.chapter=3
		s.book.wear=95
		s.settings.event=1
		s.replan()
		verify(s)
		assert(s.today.activity=="music" and s.passed())
		s.settle()
		assert(s.book.chapter==4 and not s.passed())
	s.reset(false)
	s.settings.dining=2
	s.settings.cluster=false
	s.replan()
	verify(s)
	for i in range(12):
		var xy=data.layouts[0][i]
		assert(s.today.seat_points[i].is_equal_approx(Vector2(xy[0],xy[1])))
	s.reset(true)
	verify(s)
	assert(s.today.rugs.is_empty())
	for moves in s.today.moves:assert(moves.is_empty())
	assert(not s.today.site.nodes.has("library") and s.today.guests.has("rent"))
	print("London ",s.today.metrics)
	print("PASS")
	quit()
