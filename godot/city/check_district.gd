extends SceneTree

const Traffic=preload("res://city/traffic.gd")

func check_block(g):
	var bank=preload("res://city/seven_bryant.gd")
	var street=preload("res://city/curbside.gd")
	var bounds:=Rect2(-142.53,-149.04,30.10,57.62)
	var h:=119.79
	assert(is_equal_approx(bank.RADIUS,7.3152))
	assert(bank.radius(6.35,h)>bank.radius(bank.SETBACK,h))
	assert(bank.radius(h,h)>bank.radius(bank.SETBACK,h))
	for top in [true,false]:
		for z in [bank.SETBACK,h if top else 0.0]:
			var ring:PackedVector2Array=bank.ring(bounds,z,h,top)
			assert(Geometry2D.triangulate_polygon(ring).size()==(ring.size()-2)*3)
	assert(street.serves_ice(0,1,false))
	assert(not street.serves_ice(0,0,false) and not street.serves_ice(0,1,true))
	assert(not street.serves_ice(1,1,false))
	assert(street.bike_x(-1,736)==INF and street.bike_x(0,NAN)==INF)
	for i in street.OFFSETS.size():
		assert(street.bike_x(i,736)<street.bike_x(i,736.03))
		for j in i:assert(absf(street.bike_x(i,736)-street.bike_x(j,736))>3)
	assert(g.park.curbside.kitchens.size()==g.sim.today.policy.vans)
	g.park.curbside.animate({"snow":true,"rain":false},1220)
	for bike in g.park.curbside.riders:assert(not bike[0].visible)
	for van in g.park.curbside.kitchens:assert(not van.visible)
	g.park.curbside.animate(g.sim.today,736)
	for van in g.park.curbside.kitchens:assert(van.visible)
	g.switch_view(16)
	g.orbit(0.01)
	assert(g.park.focal_height==61)
	g.switch_view(0)
	assert(g.park.focal_height==0)
	print("BLOCK PASS")

func check_streets(g):
	assert(g.park.cars.size()==Traffic.COUNT)
	assert(Traffic.position_at(-1,736)==Vector3.INF)
	assert(Traffic.position_at(Traffic.COUNT,736)==Vector3.INF)
	assert(Traffic.position_at(0,NAN)==Vector3.INF)
	for t in range(360,1411,7):
		var positions:=[]
		for i in Traffic.COUNT:
			var p:=Traffic.position_at(i,t)
			assert(p.is_finite() and is_equal_approx(p.y,Traffic.ASPHALT))
			if i==11:assert(p.x>209.0 and p.x<210.0)
			elif i>=8:assert(p.x<0 or p.x>212)
			for other in positions:assert(p.distance_to(other)>4.9)
			positions.append(p)
	assert(g.words.views.size()==g.CAMS.size())
	assert(not g.park.library_trim.is_empty())
	g.park.look(Vector2(108,-83),60,19,120)
	for part in g.park.library_trim:assert(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	g.switch_view(11)
	for part in g.park.library_trim:assert(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var mm:MultiMesh=g.park.crowd.multimesh
	var old:int=g.park.draw_count
	g.park.draw_count=mm.instance_count-1
	preload("res://city/street_detail.gd").street_life(g.park,736)
	assert(g.park.draw_count==mm.instance_count-1)
	g.park.draw_count=old
	print("STREET PASS")

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://city/main.tscn").instantiate()
	root.add_child(g)
	g.minute=736
	g.running=false
	g.ui.visible=false
	check_streets(g)
	check_block(g)
	print("Matched parcels: ",g.park.parcel_count)
	for view in [["park",0],["district",9],["stacks",10],["avenue",11],["portico",4],["north",9],["hotel",9],["sixth",9],["closeup",0],["clock",12],["corner",13],["cart",14],["bus",15],["bank",16],["vans",17],["bikes",18],["night",9]]:
		g.switch_view(view[1])
		if view[0]=="north":g.orbit(PI)
		if view[0]=="hotel":g.park.look(Vector2(37,-104),342,38,88)
		if view[0]=="sixth":g.park.look(Vector2(-75,0),265,30,10)
		if view[0]=="closeup":g.park.look(Vector2(28,18),34,30,-112)
		if view[0]=="night":g.minute=1220
		g.render()
		for j in range(6):await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.local/bp-"+view[0]+".jpg",0.94)
		print(view[0])
	assert(g.park.parcel_count==204)
	print("DISTRICT PASS")
	if "--clip" in OS.get_cmdline_user_args():await film(g)
	quit()

func film(g):
	var output=FileAccess.open("res://.local/orbit.f32",FileAccess.WRITE)
	g.noise.rng.seed=76328
	g.noise.bird_wait=35500
	g.noise.car_wait=52000
	g.apply_quality(2)
	for frame in range(384):
		var t:=frame/24.0
		g.minute=736.0+t*0.13
		if frame<144:
			g.park.look(Vector2(32,0),314-t*12,47,-134+t*13)
		elif frame<216:
			g.park.look(Vector2(97,0),149-(t-6)*4,24,168+(t-6)*6)
		elif frame<288:
			g.park.look(Vector2(162,0),163-(t-9)*8,24,12-(t-9)*7)
		elif frame<336:
			g.park.look(Vector2(181,0),84-(t-12)*7,26,6-(t-12)*6)
		else:
			g.minute=1220+(t-14)*0.23
			g.park.look(Vector2(24,0),241,45,-108+(t-14)*7)
		g.render()
		g.noise.listen(g.sim.today,g.minute,g.park.focused,g.park.width,g.park.yaw)
		output.store_buffer(g.noise.samples((frame+1)*16000/24-frame*16000/24).to_byte_array())
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.local/orbit%03d.jpg"%frame,0.93)
	output.close()
	print("ORBIT CAPTURED")
