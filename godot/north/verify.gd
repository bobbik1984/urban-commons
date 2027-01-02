extends SceneTree
# Run only in a disposable test profile with the hardware renderer enabled.
func _initialize():
	call_deferred("verify")

func verify():
	var game = load("res://north/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	assert(game.active)
	assert(game.park.seats.size() == 14)
	game.seek(718)
	var original: Vector3 = game.park.seats[160].position
	game.select(1)
	assert(game.park.seats[160].position.x > original.x + 7.0)
	game.seek(735)
	assert(game.park.seats[160].position.distance_to(original) > 0.5)
	game.select(2)
	assert(game.park.seats[160].position.is_equal_approx(original))
	game.reset()
	for m in [735,778]:
		game.seek(m)
		var chair = game.park.seats[160]
		var found := 0
		for person in game.people.values():
			if person.visible and person.position.distance_to(chair.position) < 0.001:
				found += 1
		assert(found == 1)
	game.seek(718)
	assert(game.park.seats[160].position.is_equal_approx(original))
	# Check the meal and grip through pickup and the first full bite.
	var guest = game.people[3.0]
	for tick in range(7180,7321):
		game.seek(tick / 10.0)
		assert(guest.visible and guest.pieces.box.visible and guest.pieces.salad.visible)
		assert(guest.pieces.box.position.distance_to(guest.pieces["handLeft"].position) < 0.10)
		if tick >= 7190 and tick <= 7220:
			var grip: Vector3 = game.park.seats[160].to_global(Vector3(0.102,0.786,0.243))
			assert(guest.pieces["handRight"].global_position.distance_to(grip)<0.016)
	print("North replay and grip OK")
	game.seek(735)
	await RenderingServer.frame_post_draw
	var ui := root.get_texture().get_image()
	ui.save_jpg("res://.local/ui.jpg",0.87)
	game.interface.visible = false
	for i in range(3):
		game.set_camera(i)
		for j in range(5):
			await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_jpg("res://.local/view%d.jpg" % i,0.94)
		# Isolate the contribution of the trees without changing the time or sun.
		game.park.set_tree_shadows(false)
		for j in range(4):
			await RenderingServer.frame_post_draw
		var clear := root.get_texture().get_image()
		clear.save_jpg("res://.local/clear%d.jpg" % i,0.94)
		game.park.set_tree_shadows(true)
		for j in range(4):
			await RenderingServer.frame_post_draw
		assert(clear.get_data() != img.get_data())
		assert(root.get_texture().get_image().get_data() == img.get_data())
	print("Three shadow pairs verified")
	game.set_camera(0)
	game.toggle()
	for i in range(40):
		await RenderingServer.frame_post_draw
	var times := []
	var tick := Time.get_ticks_usec()
	for i in range(150):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-tick)/1000.0)
		tick = now
	var elapsed: float = times.reduce(func(a,b):return a+b,0.0)
	times.sort()
	print("FPS %.2f p95 %.2f ms" % [150000.0/elapsed,times[142]])
	if "--clip" in OS.get_cmdline_user_args():
		for i in range(288):
			game.seek(717.5+i*0.05)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://.local/f%03d.jpg" % i,0.93)
	quit()
