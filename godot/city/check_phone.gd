extends SceneTree

func _initialize():
	call_deferred("run")

func tap(g, at: Vector2):
	var e := InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._unhandled_input(e)
	e.pressed=false
	g._unhandled_input(e)

func run():
	var g=load("res://city/main.tscn").instantiate()
	root.add_child(g)
	g.running=false
	assert(g.handheld and not g.visible_plan)
	g.minute=736
	for size in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.size=size
		for lang in ["en","zh"]:
			g.lang=lang
			g.visible_plan=true
			g.compare()
			for j in range(5):await RenderingServer.frame_post_draw
			var screen:=root.get_visible_rect()
			print("PHONE ",size,lang," ",screen," ",g.top_panel.get_rect()," ",g.plan.get_rect()," ",g.timeline_panel.get_rect())
			root.get_texture().get_image().save_jpg("res://.local/phone%s%s.jpg"%[size.x,lang],0.95)
			for node in [g.top_panel,g.card,g.plan,g.timeline_panel]:
				assert(screen.encloses(node.get_rect()))
			assert(not g.timeline_panel.get_rect().intersects(g.plan.get_rect()))
			assert(not g.top_panel.get_rect().intersects(g.card.get_rect()))
	root.size=Vector2i(1280,720)
	g.visible_plan=false
	g.controls()
	g.render()
	for j in range(5):await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.local/home.jpg",0.95)
	var position:Vector2
	for a in g.sim.today.people:
		var pose:=preload("res://city/day.gd").sample(a,736)
		if pose.get("action")=="lawn":
			position=g.park.camera.unproject_position(g.park.point(pose.p,0.56))
			break
	assert(g.pick_visitor(Vector2(-200,-200))==-1)
	tap(g,position)
	assert(g.following>=0 and g.status.text.contains(g.words.roles[g.sim.today.people[g.following].role]))
	assert(g.status.text.contains("\n"))
	for j in range(5):await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.local/visitor.jpg",0.95)
	g.ui.visible=false
	tap(g,position)
	assert(g.ui.visible)
	for i in [0,1,2]:
		g.apply_quality(i)
		assert(g.quality==i)
	g.apply_quality(-1)
	assert(g.quality==2)
	for i in range(2):
		var e:=InputEventScreenTouch.new()
		e.index=i
		e.pressed=true
		e.position=Vector2(600+i*100,400)
		g._unhandled_input(e)
	var initial:float=g.park.width
	var move:=InputEventScreenDrag.new()
	move.index=1
	move.position=Vector2(740,400)
	g._unhandled_input(move)
	assert(g.park.width<initial and g.following==-1)
	var pivot:Vector2=g.park.focused
	var before:float=g.park.yaw
	var zoomed:float=g.park.width
	move.position=Vector2(600,540)
	g._unhandled_input(move)
	assert(is_equal_approx(g.park.width,zoomed))
	assert(is_equal_approx(angle_difference(before,g.park.yaw),PI/2))
	assert(g.park.focused==pivot)
	# Lifting one finger after a two-finger gesture must not trigger pan jump or stray tap.
	var lift1:=InputEventScreenTouch.new()
	lift1.index=1
	lift1.pressed=false
	lift1.position=Vector2(600,540)
	g._input(lift1)
	var stray:=InputEventScreenDrag.new()
	stray.index=0
	stray.position=Vector2(630,430)
	stray.relative=Vector2(30,30)
	g._unhandled_input(stray)
	assert(g.park.focused==pivot and g.following==-1)
	var lift0:=InputEventScreenTouch.new()
	lift0.index=0
	lift0.pressed=false
	lift0.position=Vector2(630,430)
	g._input(lift0)
	assert(not g.multitouch and g.fingers.is_empty())
	# After all fingers lift, single-finger drag pans smoothly and tilt stays clamped.
	var touch_pan:=InputEventScreenTouch.new()
	touch_pan.index=0
	touch_pan.pressed=true
	touch_pan.position=Vector2(500,360)
	g._unhandled_input(touch_pan)
	var drag_pan:=InputEventScreenDrag.new()
	drag_pan.index=0
	drag_pan.position=Vector2(620,360)
	drag_pan.relative=Vector2(120,0)
	g._unhandled_input(drag_pan)
	assert(g.park.focused.distance_to(pivot)>1.0)
	var release_pan:=InputEventScreenTouch.new()
	release_pan.index=0
	release_pan.pressed=false
	release_pan.position=Vector2(620,360)
	g._input(release_pan)
	g.park.look(pivot,zoomed,g.park.tilt,rad_to_deg(g.park.yaw))
	g.orbit(-PI/2,1.0,-80.0)
	assert(is_zero_approx(angle_difference(before,g.park.yaw)) and is_equal_approx(g.park.tilt,18.0))
	g.orbit(0.0,1.0,90.0)
	assert(is_equal_approx(g.park.tilt,62.0))
	g.toggle_sound()
	for j in range(12):await RenderingServer.frame_post_draw
	assert(g.noise.playing)
	g.toggle_sound()
	assert(not g.noise.playing)
	print("PHONE PASS")
	quit()
