extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var g = load("res://city/main.tscn").instantiate()
	root.add_child(g)
	g.running=false
	for i in range(4): await RenderingServer.frame_post_draw
	assert(g.sim and g.sim.today.people.size()>70)
	root.get_texture().get_image().save_jpg("res://.local/ui.jpg",0.95)
	for playing in [true,false]:
		g.running=playing
		var time=g.minute
		g.confirm(func():assert(false))
		var dialog=g.get_child(-1)
		dialog.canceled.emit()
		dialog.hide()
		assert(g.running==playing and g.minute==time and not g.stamp.text.is_empty() and abs(g.slider.value-time)<0.02)
	var slot=g.save_path()
	g.lang="zh"
	g.controls()
	g.render()
	g.minute=736
	g.populate_now()
	var items=g.around.get_popup()
	assert(items.item_count>=5)
	for i in range(items.item_count):
		items.index_pressed.emit(i)
		assert(not g.running and g.minute==736)
	g.visit_now("sport")
	assert(g.park.ball.visible)
	g.compare()
	g.plan.get_child(0).get_child(2).get_child(0).get_child(-1).item_selected.emit(2)
	assert(g.sim.settings.dining==2)
	g.adjust("weather",1)
	assert(g.sim.settings.weather==0)
	g.settle()
	g.plan.visible=false
	g.save_game()
	g.render()
	assert(g.status.text==g.words.saved)
	var m=g.sim.today.metrics.duplicate()
	g.enter_tour()
	g.bookmark(3)
	assert(g.sim.today.date.ice=="open")
	g.load_game()
	assert(g.sim.today.snow)
	g.exit_tour()
	g.load_game()
	assert(g.sim.today.metrics==m and g.sim.report.size()==1)
	g.enter_tour()
	g.bookmark(1)
	var film=g.park.film
	assert(film.is_visible_in_tree() and film.global_position.x<0)
	var direction=film.global_basis.z.normalized()
	var library=g.park.point(g.sim.today.site.nodes.library)
	assert(direction.dot(film.global_position.direction_to(library))>0.99)
	assert(direction.dot(g.park.camera.position-film.global_position)>0)
	assert(g.park.camera.is_position_in_frustum(film.global_position))
	g.follow()
	for i in range(5):await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.local/cn.jpg",0.94)
	g.exit_tour()
	g.sim.reset(true)
	g.enter_tour()
	assert(slot!=g.save_path())
	for index in [0,1,2,3,4,5]:
		g.bookmark(index)
		assert(g.minute==745 and g.sim.today.activity=="")
		g.minute=1320
		g.render()
		assert(g.park.london_lamps[0].visible)
	g.exit_tour()
	g.sim.reset(false,true)
	g.sim.book.chapter=5
	g.refresh()
	assert(g.save_path()!=slot)
	print("UI PASS")
	quit()
