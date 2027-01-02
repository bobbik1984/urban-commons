extends SceneTree

func _initialize():
	call_deferred("run")

func capture(g,name:String):
	g.render()
	for j in range(5):await RenderingServer.frame_post_draw
	assert(root.get_visible_rect().encloses(g.top_panel.get_rect()))
	root.get_texture().get_image().save_jpg("res://.local/"+name+".jpg",0.94)

func paved_triangles(layer:Array)->Array:
	var xyz:=Marshalls.base64_to_raw(layer[0]).to_float32_array()
	var indices:=Marshalls.base64_to_raw(layer[2]).to_int32_array()
	var triangles:=[]
	for i in range(0,indices.size(),3):
		var tri:=PackedVector2Array()
		for j in 3:
			var k:=indices[i+j]*3
			tri.append(Vector2(xyz[k],-xyz[k+2]))
		triangles.append(tri)
	return triangles

func on_paving(p:Vector2,triangles:Array)->bool:
	for tri in triangles:
		if Geometry2D.point_is_inside_triangle(p,tri[0],tri[1],tri[2]):return true
	return false

func clearances(g):
	const Grove=preload("res://city/grove.gd")
	var layers=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).layers
	var paving:=paved_triangles(layers.Paving)
	var trees:=Marshalls.base64_to_raw(layers.Trunks[0]).to_float32_array()
	var bases:=PackedVector2Array()
	for j in range(0,trees.size(),3):
		if trees[j+1]<0.10:bases.append(Vector2(trees[j],-trees[j+2]))
	var carousel:=Vector2(-3.531,-44.624)
	var count:=0
	for t in Grove.TABLES:
		assert(t[3]<=Grove.STRIDE and on_paving(Grove.center(t),paving),str(t))
		for i in t[3]:
			var p:=Grove.seat(t,i)
			assert(on_paving(p,paving),str([t,i,p]))
			var path:PackedVector2Array=Grove.path_to(g.sim.today,"office",p,t,60).path
			for j in range(path.size()-2,path.size()):
				var a:=path[j-1]
				var b:=path[j]
				assert(Geometry2D.get_closest_point_to_segment(carousel,a,b).distance_to(carousel)>4.55)
				for tree in bases:
					assert(Geometry2D.get_closest_point_to_segment(tree,a,b).distance_to(tree)>0.50,str([t,i,tree]))
			count+=1
	print("GROVE PASS ",count)

func run():
	var g=load("res://city/main.tscn").instantiate()
	root.add_child(g)
	g.running=false
	clearances(g)
	g.lang="zh"
	g.minute=842
	g.switch_view(19)
	g.compare()
	var counts=g.sim.today.activity_counts(842)
	print("14:02 ",counts)
	assert(counts.get("grove",0)>0)
	var previous=g.sim.snapshot()
	var original=g.sim
	var camera=g.park.camera.transform
	await capture(g,"north842")
	g.ui.visible=false
	await capture(g,"northClear")
	g.ui.visible=true
	g.enter_tour()
	g.switch_view(20)
	await capture(g,"south842")
	g.bookmark(3)
	assert(g.sim.today.snow and g.sim.today.date.ice=="open" and not g.sim.today.guests.has("grove"))
	g.switch_view(0)
	await capture(g,"snow")
	g.tour_date(2,31)
	assert(g.sim.today.date.date.ends_with("02-28"))
	g.tour_date(8,22)
	g.adjust("weather",1)
	g.adjust("event",1)
	assert(g.sim.today.rain and g.sim.today.activity=="")
	g.adjust("weather",0)
	assert(g.sim.today.activity=="film")
	g.minute=1230
	g.switch_view(7)
	g.lang="en"
	g.controls()
	await capture(g,"movie")
	g.ui.visible=false
	await capture(g,"movieClear")
	g.ui.visible=true
	g.auto_settle=true
	g.minute=1409
	g.running=true
	g._process(2)
	g.settle()
	assert(g.sim.report.is_empty() and not g.running)
	g.exit_tour()
	assert(g.sim==original and g.sim.snapshot()==previous and not g.running and g.minute==842)
	assert(g.park.camera.transform.is_equal_approx(camera) and g.view_index==19)
	g.running=true
	g.speed=10.0
	g.follow()
	var id=g.following
	assert(id>=0)
	g.enter_tour()
	g.bookmark(2)
	g.exit_tour()
	assert(g.running and g.speed==0.1 and g.following==id and g.sim.snapshot()==previous)
	g.minute=1409.95
	g._process(1)
	assert(g.minute==360 and g.running and g.sim.report.size()==1 and g.sim.book.day==22)
	g.auto_settle=false
	g.minute=1409.95
	g._process(1)
	assert(g.minute==1410 and not g.running and g.sim.report.size()==1)
	var climate:=[0,0,0]
	for i in 365:
		var w:int=g.sim.weather_for(i)
		climate[w]+=1
		assert(w==g.sim.weather_for(i))
		if w==2:assert(int(g.sim.calendar[i].date.substr(5,2)) in [12,1,2])
	assert(climate.min()>0)
	for mode in [1,2]:
		g.sim.reset(mode==2,mode==1)
		g.refresh()
		previous=g.sim.snapshot()
		g.enter_tour()
		g.bookmark(3)
		g.exit_tour()
		assert(g.sim.snapshot()==previous)
	print("TOUR PASS ",climate)
	quit()
