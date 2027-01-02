extends SceneTree
func _initialize():
	var calendar = JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).calendar
	var s = preload("res://city/season.gd").new(calendar)
	var count := 0
	var misses := 0
	var mixed := "--mixed" in OS.get_cmdline_user_args()
	for i in range(365):
		if i%25==0: print("year: ",i)
		if mixed:
			s.settings.merge({"weather":2 if i>155 and i<248 and i%5==0 else int(i%6==0),
				"event":1+i%3 if i%4==0 else 0,"dining":i%3,"staff":(i/12)%3,"blocked":i%8==0,
				"vans":(i/5)%3,"chairs":[0,3,6,8,10,12][i%6],"stalls":6*(i%7)},true)
			s.replan()
		count+=s.today.people.size()
		for entries in s.today.reservations.values():
			var until := {}
			for claim in entries:
				assert(until.get(claim.slot,0)<=claim.start)
				until[claim.slot]=claim.end
				if claim.action=="chairs":assert(claim.slot<s.today.capacity("chairs",claim.end-1))
		for a in s.today.people:
			if not a.done or a.time>a.by:
				misses+=1
				if misses<4: print("late ",i," ",a.id," ",a.by," ",a.time)
		s.settle(not mixed,not mixed)
	assert(s.book.total_trips==count)
	assert(s.book.balance==500+s.book.total_income-s.book.total_cost)
	print("YEAR ",s.report.size()," trips ",count," late ",misses," income ",s.book.total_income," cost ",s.book.total_cost)
	assert(misses==0)
	quit()
