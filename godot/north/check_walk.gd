extends SceneTree
const Walk := preload("res://north/walk.gd")

func _initialize():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://runtime/north.json"))
	var sim := Walk.new()
	var reports := []
	var counts := {"direct":0,"watch":0,"play":0}
	for day in range(1,17):
		sim.reset(data,day,3)
		var branch := "direct"
		var record := []
		sim.advance(Walk.END)
		for e in sim.events:
			if e[1] == 3:
				record.append([e[0]/20.0+700,e[2],e[3]])
				if e[2] in ["watch","play"]:
					branch = e[2]
		counts[branch]+=1
		reports.append(record)
		for a in sim.agents.values():
			assert(a.state=="done",str(a))
		for s in sim.seats.values():
			assert(s.owner==0)
		assert(sim.player == -1)
	print("Guest 03 ",counts, " sample ",reports[1])
	assert(not counts.values().has(0))
	if "--export" in OS.get_cmdline_user_args():
		var out := FileAccess.open("res://.local/days.json",FileAccess.WRITE)
		out.store_string(JSON.stringify(reports))
	for mode in range(4):
		sim.reset(data,2,mode)
		sim.advance(735)
		print("Layout ",mode," #160 ",sim.seats[160].owner)
		assert(not sim.move(160,Vector2(16.1,39),PI))
		if mode == 2:
			assert(sim.seats[160].owner==-1)
		if mode==0:
			assert(sim.seats[160].owner==3)
			sim.advance(780)
			assert(sim.seats[160].owner in [12,13])
		sim.advance(Walk.END)
		for a in sim.agents.values():
			assert(a.state=="done",str(a))
	sim.reset(data,2,0)
	assert(not sim.move(160,sim.seats[159].p,PI))
	assert(not sim.move(160,Walk.TABLE,0))
	assert(not sim.move(160,Vector2(17.58,41.59),0))
	assert(not sim.move(160,Vector2(52,37),PI))
	sim.advance(716)
	assert(sim.agents[3].state=="seek")
	var dest := Vector2(15.65,38.25)
	assert(sim.move(160,dest,PI*0.85))
	sim.advance(735)
	assert(sim.seats[160].p==dest and sim.seats[160].owner>0)
	var early := sim.events.duplicate(true)
	var replay := Walk.new()
	replay.reset(data,2,0,sim.edits)
	for m in range(700,871):
		replay.advance(m)
	sim.advance(870)
	assert(sim.events==replay.events)
	sim.advance(735)
	assert(sim.events==early)
	sim.reset(data,2,3)
	sim.advance(763)
	assert(sim.player==3)
	sim.record([sim.tick,0,false])
	sim.advance(764)
	assert(sim.player==-1)
	sim.advance(870)
	var after := sim.events.duplicate(true)
	sim.advance(760)
	assert(sim.open)
	sim.advance(870)
	assert(sim.events==after and not sim.open)
	# Force two simultaneous bids for the one free seat.
	sim.reset(data,2,0)
	for id in sim.seats:
		if id!=160:
			sim.seats[id].owner = -1
	sim.agents[2].at = 9999
	sim.agents[4].at = sim.agents[3].at
	sim.advance(735)
	print("Final seat ",sim.events)
	assert(sim.seats[160].owner in [3,4])
	assert(sim.events.filter(func(e): return e[2]=="sit").size()==1)
	print("Live walk checks passed")
	quit()
