extends SceneTree
func _initialize():
	var game=preload("res://city/season.gd").new(JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).calendar)
	var player=preload("res://city/ambience.gd").new()
	player.rng.seed=419
	player.bird_wait=16000
	player.car_wait=16000
	var f=FileAccess.open("res://.local/park.f32",FileAccess.WRITE)
	var energy:=0.0
	var stereo:=0.0
	var first:PackedVector2Array
	for i in range(28):
		var pt:=Vector2(14,38) if i<10 else (Vector2(-47,0) if i<16 else Vector2(0,79))
		if i==22:
			game.settings.weather=1
			game.replan()
		player.listen(game.today,736,pt,24,-PI/2)
		var block=player.samples(player.RATE)
		if i==0:first=block
		if i==8:assert(block!=first)
		if i==12:assert(player.desired.z>.95)
		if i==19:assert(player.desired.y>.95 and player.desired.z==0)
		if i==24:assert(player.desired.w==1.0)
		for frame in block:
			assert(frame.is_finite() and absf(frame.x)<0.9 and absf(frame.y)<0.9)
			energy+=frame.length_squared()
			stereo+=absf(frame.x-frame.y)
		f.store_buffer(block.to_byte_array())
	f.close()
	player.listen(game.today,1350,Vector2.ZERO,30,0)
	assert(player.garden==0)
	assert(energy>10 and stereo>10)
	player.free()
	print("SOUND PASS ",energy," stereo ",stereo)
	quit()
