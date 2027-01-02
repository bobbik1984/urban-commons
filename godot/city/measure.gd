extends SceneTree
func _initialize(): call_deferred("measure")
func measure():
	var g=load("res://city/main.tscn").instantiate()
	root.add_child(g)
	var p=g.park
	for j in range(6):await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://.local/fast.jpg",0.94)
	for mode in ["original","ortho","msaa","half","shadows","crown","city"]:
		match mode:
			"ortho": p.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			"msaa": root.msaa_3d=Viewport.MSAA_DISABLED
			"half": root.scaling_3d_scale=0.75
			"shadows":p.sun.shadow_enabled=false
			"crown":p.mesh_nodes["Summer.Crowns"].visible=false
			"city":p.city.visible=false
		for j in range(6):await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		for j in range(22):await RenderingServer.frame_post_draw
		print(mode," ",22000000.0/(Time.get_ticks_usec()-start))
	quit()
