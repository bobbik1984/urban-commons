extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json"))
	var s=preload("res://city/season.gd").new(data.calendar)
	var park=preload("res://city/park.gd").new()
	root.add_child(park)
	park.setup(data)
	var shots=[
		["summer",21,0,0,736,0,3,156,48,-106],
		["meadow",21,0,0,736,3,4,22,25,-107],
		["lunch",21,0,0,736,14,38.5,17,31,-112],
		["moved",21,0,0,805,14,38.5,17,31,-112],
		["sport",21,0,0,736,-43.34,59.3,11,32,-70],
		["food",21,0,0,736,21,72,16,40,-99],
		["axis",91,1,0,1110,40,0,230,49,-90],
		["film",91,1,0,1235,-5,0,70,26,-12],
		["autumn",124,0,0,930,0,0,132,46,-105],
		["winter",194,0,2,745,0,0,90,43,-110],
		["london",21,0,0,741,14,22,23,22,-107]]
	var frame := 0
	for r in shots:
		if r[0]=="london":
			s.reset(true)
		s.settings.event=r[2]
		s.settings.weather=r[3]
		s.switch_date(r[1])
		if r[0]=="moved":
			var best:float=0
			for move in s.today.reservations.chairs:
				if move.start<710 or move.start>795:continue
				var delta:float=move.point.distance_to(move.settled)
				if delta>best:
					best=delta
					r[4]=move.start+0.8
					r[5]=14
			print("Turn chair ",r[4]," ",best)
		park.arrange(s.today)
		park.look(Vector2(r[5],r[6]),r[7],r[8],r[9])
		park.draw_day(s.today,r[4])
		for j in range(6): await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.local/"+r[0]+".jpg",0.94)
		print(r[0])
		if "--clip" in OS.get_cmdline_user_args():
			for j in range(60):
				var progress := j/59.0
				var pan: Vector2 = Vector2(r[5],r[6])+Vector2.RIGHT*(progress-0.5)*r[7]*0.06
				park.look(pan,r[7]*(1.025-progress*0.05),r[8],r[9]+progress*2)
				var minute: float=r[4]+progress*1.5
				if r[0]=="moved":minute=r[4]-0.85+progress*0.87
				if r[0]=="winter":minute+=progress*3
				if r[0]=="film":minute=1170.0+progress*72
				park.draw_day(s.today,minute)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("res://.local/city%03d.jpg"%frame,0.92)
				frame+=1
	s.reset(false)
	park.arrange(s.today)
	var census=s.today.activity_counts(736)
	print("12:16 ",census)
	var out=FileAccess.open("res://.local/now.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(census))
	for r in [["terrace",61,5,23,30,-120,736],["opening",14,38.5,17,31,-112,360],["after",14,38.5,17,31,-112,905]]:
		park.look(Vector2(r[1],r[2]),r[3],r[4],r[5])
		park.draw_day(s.today,r[6])
		for j in range(5):await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.local/"+r[0]+".jpg",0.96)
	print("CAPTURED")
	quit()
