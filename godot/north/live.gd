extends "res://north/main.gd"
const Walk := preload("res://north/walk.gd")
const Court := preload("res://north/court.gd")
const PROFILE := "user://north-live.cfg"
const VIEWS := [[15,38.5,0.7,252,31,7.8],[15,38.55,0.68,270,49,30],[6.8,36.65,0.78,248,26,6.75],[11.2,39.3,0.77,250,29,6.6]]
var sim := Walk.new()
var court := Court.new()
var subject := Label.new()
var switcher: Button
var marker := MeshInstance3D.new()
var selected := 0
var candidate: Vector2
var rotation_y := 0.0
var rate := 1.0
var editing := HBoxContainer.new()
var apply_button: Button

func button(row: Control,key: String,action: Callable) -> Button:
	var b := Button.new()
	b.text = words[key]
	b.pressed.connect(action)
	b.custom_minimum_size.y = 42
	row.add_child(b)
	return b

func controls():
	add_child(court)
	for id in range(1,19):
		var person := Visitor.new()
		add_child(person)
		person.configure(id)
		person.visible = false
		people[id] = person
	var top := VBoxContainer.new()
	interface.add_child(top)
	top.position = Vector2(18,16)
	var menu := HBoxContainer.new()
	top.add_child(menu)
	button(menu,"replay",func(): save_walk(); get_tree().change_scene_to_file("res://north/main.tscn"))
	button(menu,"day",func(): start(sim.day+1,mode))
	button(menu,"layout",func(): start(sim.day,(mode+1)%4))
	switcher = button(menu,"close",func():
		sim.record([sim.tick,0,not sim.open])
		refresh())
	button(menu,"court",func(): set_camera(2))
	var panel := PanelContainer.new()
	panel.add_child(subject)
	top.add_child(panel)
	top.add_child(editing)
	button(editing,"rotate",turn)
	apply_button = button(editing,"apply",commit)
	button(editing,"cancel",cancel)
	var bar := PanelContainer.new()
	interface.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -18
	var row := HBoxContainer.new()
	bar.add_child(row)
	button(row,"edit",func(): seek(700); set_camera(1))
	pause.pressed.connect(toggle)
	row.add_child(pause)
	button(row,"speed",func(): rate = 1.0 if rate==6 else 6.0; refresh())
	row.add_child(stamp)
	slider.min_value = Walk.START
	slider.max_value = Walk.END
	slider.step = 0.05
	slider.custom_minimum_size.x = 350
	slider.value_changed.connect(seek)
	row.add_child(slider)
	button(row,"view",func(): set_camera(angle+1))
	button(row,"reset",reset)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.41
	ring.outer_radius = 0.45
	marker.mesh = ring
	marker.material_override = StandardMaterial3D.new()
	add_child(marker)
	cancel()

func start(d: int,index: int):
	cancel()
	mode = index
	sim.reset(data,d,mode)
	minute = 700
	playing = false
	set_camera(1)
	refresh()

func select(index: int):
	mode = index
	refresh()

func set_camera(index: int):
	angle = posmod(index,VIEWS.size())
	var v: Array = VIEWS[angle]
	var center := Park.point(v[0],v[1],v[2])
	var yaw := deg_to_rad(v[3])
	var el := deg_to_rad(v[4])
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = rad_to_deg(2.0*atan(1.0/4.5))
	camera.position = center+Vector3(cos(yaw)*cos(el),sin(el),-sin(yaw)*cos(el))*v[5]*2.25
	camera.look_at(center)
	camera.current = true
	park.frame_canopy(center)

func restore():
	var config := ConfigFile.new()
	var saved := config.load(PROFILE)==OK
	mode = clampi(config.get_value("walk","mode",3),0,3)
	angle = config.get_value("walk","view",0)
	minute = config.get_value("walk","minute",735.0)
	sim.reset(data,config.get_value("walk","day",2),mode,config.get_value("walk","edits",[]))
	playing = not saved

func save_walk():
	var config := ConfigFile.new()
	for prop in ["mode","angle","minute"]:
		config.set_value("walk","view" if prop=="angle" else prop,get(prop))
	config.set_value("walk","day",sim.day)
	config.set_value("walk","edits",sim.edits)
	config.save(PROFILE)

func _notification(what):
	if active and (what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED):
		save_walk()

func toggle():
	cancel()
	if minute>=Walk.END:
		minute = Walk.START
	playing = not playing
	refresh()

func reset():
	start(2,3)

func seek(value: float):
	cancel()
	playing = false
	minute = clampf(value,Walk.START,Walk.END)
	refresh()

func _process(delta: float):
	if active and playing:
		minute = minf(Walk.END,minute+delta*0.55*rate)
		playing = minute<Walk.END
		refresh()

func refresh():
	sim.advance(minute)
	slider.set_value_no_signal(minute)
	pause.text = words.pause if playing else words.play
	stamp.text = " %02d:%02d   ×%d " % [floori(minute/60),int(minute)%60,rate]
	switcher.text = words.close if sim.open else words.reopen
	var a: Dictionary = sim.agents[3]
	subject.text = "  %s %02d   ·   %s   /   %s   %s  " % [words.run,sim.day,words.layouts[mode],words.guest,words.play_match if a.state=="play" else words[a.state]]
	if selected:
		subject.text = "  #%d   %s  " % [selected,words.drop_here]
	var i := clampi(floori(minute)-700,0,data.sunlight.size()-2)
	var sun: Dictionary = data.sunlight[i]
	var next: Dictionary = data.sunlight[i+1]
	var amount := clampf(minute-700-i,0.0,1.0)
	park.sunlight({"yaw":lerpf(sun.yaw,next.yaw,amount),"altitude":lerpf(sun.altitude,next.altitude,amount)})
	for id in sim.seats:
		var s: Dictionary = sim.seats[id]
		var node: Node3D = park.seats[id]
		node.position = Park.point(s.p.x,s.p.y,0.016)
		node.rotation.y = s.angle
	var clock := (minute-700)/0.55
	for guest in sim.agents.values():
		var person = people[guest.id]
		person.visible = guest.state not in ["done","away"]
		if person.visible:
			person.position = Park.point(guest.p.x,guest.p.y,0.016)
			person.rotation.y = guest.angle
			var dropping := sin(PI*(sim.tick-guest.since)/12.0) if guest.state=="drop" else 0.0
			person.pose([0,0,0,0,guest.sit,0,guest.walk,float(guest.moving)],clock,guest.food,guest.waste,dropping)
	court.rally(sim,clock,people,minute)
	if selected:
		preview()

func preview():
	var node: Node3D = park.seats[selected]
	node.position = Park.point(candidate.x,candidate.y,0.016)
	node.rotation.y = rotation_y
	marker.position = node.position+Vector3.UP*0.025
	apply_button.disabled = not sim.valid(selected,candidate,rotation_y)
	marker.material_override.albedo_color = Color("d85838") if apply_button.disabled else Color("83c765")

func turn():
	if selected:
		rotation_y = wrapf(rotation_y+PI/12,-PI,PI)
		preview()

func commit():
	if selected and sim.move(selected,candidate,rotation_y):
		cancel()

func cancel():
	var was_editing := selected != 0
	selected = 0
	marker.visible = false
	editing.visible = false
	if active and was_editing:
		refresh()

func _unhandled_input(event):
	if not active or not interface.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			cancel()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if selected:
				var p = Plane(Vector3.UP,0.016).intersects_ray(camera.project_ray_origin(event.position),camera.project_ray_normal(event.position))
				if p:
					candidate = Vector2(p.x+15,38.5-p.z)
					preview()
				return
			var closest := 36.0
			for id in sim.seats:
				var delta := camera.unproject_position(park.seats[id].position+Vector3.UP*0.38).distance_to(event.position)
				if delta<closest and sim.seats[id].owner==0:
					selected = id
					closest = delta
			if selected:
				playing = false
				candidate = sim.seats[selected].p
				rotation_y = sim.seats[selected].angle
				marker.visible = true
				editing.visible = true
				refresh()

func _unhandled_key_input(event: InputEvent):
	if active and event.is_pressed() and not event.is_echo():
		match event.keycode:
			KEY_ESCAPE: cancel()
			KEY_ENTER: commit()
			KEY_Q: turn()
			KEY_H: cancel(); interface.visible = not interface.visible
			KEY_SPACE: toggle()
			KEY_C: set_camera(angle+1)
			KEY_R: reset()
