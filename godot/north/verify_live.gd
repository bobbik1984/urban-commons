extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://north/live.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.reset()
	scene.seek(735)
	scene.set_camera(0)
	var shots := [[735,0,"lunch"],[735,1,"wide"],[755.65,3,"drop"],[760.5,2,"watch"],[763.2,2,"match"],[763.2,2,"ui"]]
	for shot in shots:
		scene.seek(shot[0])
		scene.set_camera(shot[1])
		scene.interface.visible = shot[2]=="ui"
		for i in range(4):
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://.local/"+shot[2]+".jpg",0.94)
	scene.interface.visible = false
	if "--clip" in OS.get_cmdline_user_args():
		for i in range(384):
			var shot: Array = [[734.0,0],[751.7,0],[754.6,3],[758.95,2],[761.5,2]][mini(4,i/72)]
			scene.set_camera(shot[1])
			scene.seek(shot[0]+(i%72 if i<288 else i-288)*0.035)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("res://.local/f%03d.jpg" % i,0.92)
	print("Captured")
	quit()
