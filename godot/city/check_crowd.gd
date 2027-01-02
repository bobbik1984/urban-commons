extends SceneTree
func _initialize():call_deferred("run")

func shot(g,name:String,minute:int,benchmark:=false):
	g.minute=minute
	g.render()
	for i in 7:await RenderingServer.frame_post_draw
	var d=g.sim.today
	print(name," ",minute," ",d.activity_counts(minute)," instances ",g.park.draw_count)
	assert(g.park.draw_count<g.park.crowd.multimesh.instance_count)
	root.get_texture().get_image().save_jpg("res://.local/"+name+".jpg",0.95)
	if benchmark:
		var stamps:=[]
		var start:=Time.get_ticks_usec()
		var last:=start
		for i in 60:
			g.minute=minute+i/30.0
			g.render()
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			stamps.append((now-last)/1000.0)
			last=now
		stamps.sort()
		print("FPS ",name," ",60000000.0/(last-start)," P95 ",stamps[56])

func run():
	var g=load("res://city/main.tscn").instantiate()
	root.add_child(g)
	g.running=false
	g.ui.visible=false
	g.switch_view(7)
	await shot(g,"midday",736,true)
	await shot(g,"middayWide",720)
	await shot(g,"afternoonWide",842)
	g.switch_view(19)
	await shot(g,"northNoon",720)
	await shot(g,"groveLunch",736)
	g.switch_view(20)
	await shot(g,"southNoon",720)
	await shot(g,"southLunch",736)
	g.park.look(Vector2(-1.3,43.5),11,17,-109)
	await shot(g,"colleagues",736)
	g.park.look(Vector2(8,-41.5),12,19,72)
	await shot(g,"lunchBreak",720)
	g.park.look(Vector2(6,44),21,17,-92)
	await shot(g,"promenade",736)
	g.park.look(Vector2(2,0),48,14,-13)
	await shot(g,"afternoon",842)
	g.enter_tour()
	g.bookmark(1)
	var d=g.sim.today
	assert(d.cinema and d.activity_counts(1230).film>900)
	assert(d.activity_counts(1130).film>d.activity_counts(1050).film)
	assert(not d.activity_counts(1350).has("film"))
	await shot(g,"movie",1230,true)
	var viewer:=-1
	for i in d.people.size():
		var a:Dictionary=d.people[i]
		if a.get("audience",false) and a.traces[1].start<1230 and a.traces[1].end>1230:
			viewer=i
			break
	assert(viewer>=0)
	g.following=viewer
	g.render()
	assert(g.park.walkers[0].visible and g.park.audience.bodies.material_override.get_shader_parameter("following_slot")==d.people[viewer].traces[1].slot)
	g.following=-1
	g.park.look(Vector2(3,0),93,34,-9)
	await shot(g,"aerial",1230)
	g.park.look(Vector2(4,1),34,4.6,-2)
	await shot(g,"rear",1230)
	await shot(g,"early",1110)
	g.park.look(Vector2(5,0),85,37,-5)
	await shot(g,"exit",1324)
	g.adjust("weather",1)
	assert(not g.sim.today.cinema and not g.park.audience.visible and not g.sim.today.guests.has("film"))
	g.exit_tour()
	assert(g.sim.today.activity_counts(842).lawn>80)
	print("CROWD PASS")
	quit()
