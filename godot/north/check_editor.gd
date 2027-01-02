extends SceneTree
# Disposable test profile only. Exercise picking, editing, and actual ConfigFile IO.
func _initialize():
	call_deferred("run")

func click(game,p: Vector3):
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = game.camera.unproject_position(p)
	game._unhandled_input(event)

func run():
	var game = load("res://north/live.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start(2,0)
	var chair: Node3D = game.park.seats[160]
	var original := chair.position
	click(game,original+Vector3.UP*0.38)
	assert(game.selected==160 and not game.playing)
	click(game,game.park.seats[159].position)
	assert(game.apply_button.disabled)
	game.cancel()
	assert(chair.position==original)
	click(game,original+Vector3.UP*0.38)
	game.turn()
	var placed := original+Vector3(0.48,0,0.16)
	click(game,placed)
	game.commit()
	assert(game.selected==0 and chair.position.distance_to(placed)<0.005)
	game.seek(735)
	assert(game.sim.seats[160].owner!=0)
	click(game,chair.position+Vector3.UP*0.38)
	assert(game.selected==0)
	game.save_walk()
	var saved: Array = game.sim.events.duplicate(true)
	game.reset()
	game.restore()
	game.refresh()
	assert(game.sim.events==saved and game.minute==735)
	assert(chair.position.distance_to(placed)<0.005)
	print("Editor, cancel, committed move, occupied lock, snapshot restore passed")
	quit()
