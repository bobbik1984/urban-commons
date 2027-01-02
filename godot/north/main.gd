extends Node3D
const Park := preload("res://north/park.gd")
const Visitor := preload("res://north/visitor.gd")
const CAMERAS := [[15,38.45,0.78,256,26,5.85],[15,38.5,1.1,257,33,17],[13,30.85,0.75,231,28,6.5]]
const SAVE := "user://north-v09.cfg"
const MODES := ["base","move","reserve"]
var park := Park.new()
var camera := Camera3D.new()
var data: Dictionary
var people := {}
var minute := 735.0
var mode := 0
var angle := 0
var playing := true
var interface := CanvasLayer.new()
var slider := HSlider.new()
var stamp := Label.new()
var pause := Button.new()
var options: Array[Button] = []
var words: Dictionary
var language := "en"
var active := false

func load_data():
	var raw := FileAccess.get_file_as_string("res://runtime/north.json")
	var parsed = JSON.parse_string(raw)
	if not parsed is Dictionary or parsed.get("version") != 1 or parsed.get("up") != "Z" or parsed.get("units") != "m":
		return false
	var seen := {}
	for seat in parsed.get("seats",[]):
		var id := int(seat.id)
		if seen.has(id):
			return false
		seen[id] = true
	if seen.size() != 14 or not seen.has(160) or parsed.tables.size() != 3 or parsed.variants.size() != 3:
		return false
	for i in range(MODES.size()):
		if parsed.variants[i].mode != MODES[i]:
			return false
		for visit in parsed.variants[i].visits:
			if not seen.has(int(visit.seat)) or visit.frames.size() < 2:
				return false
	data = parsed
	return true

func _ready():
	add_child(interface)
	if TranslationServer.get_locale().begins_with("zh"):
		language = "zh"
	words = JSON.parse_string(FileAccess.get_file_as_string("res://north/text.json"))[language]
	if not load_data() or not ResourceLoader.exists("res://runtime/chair.glb") or not ResourceLoader.exists("res://runtime/table.glb"):
		stamp.text = words.missing
		interface.add_child(stamp)
		push_error(words.missing)
		return
	add_child(park)
	park.setup(data,load("res://runtime/chair.glb"),load("res://runtime/table.glb"))
	add_child(camera)
	controls()
	restore()
	active = true
	set_camera(angle)
	select(mode)
	get_viewport().size_changed.connect(func(): set_camera(angle))

func set_camera(index: int):
	angle = index % CAMERAS.size()
	var c: Array = CAMERAS[angle]
	var center := Park.point(c[0],c[1],c[2])
	var yaw := deg_to_rad(c[3])
	var el := deg_to_rad(c[4])
	var distance: float = c[5]*2.25
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = rad_to_deg(2.0*atan(c[5]/(2.0*distance)))
	camera.position = center+Vector3(cos(yaw)*cos(el),sin(el),-sin(yaw)*cos(el))*distance
	camera.look_at(center)
	park.frame_canopy(center)
	camera.current = true

func controls():
	var tray := PanelContainer.new()
	interface.add_child(tray)
	tray.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tray.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tray.offset_bottom = -18
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	tray.add_child(row)
	for i in range(MODES.size()):
		var b := Button.new()
		b.toggle_mode = true
		b.text = words[MODES[i]]
		b.pressed.connect(select.bind(i))
		row.add_child(b)
		options.append(b)
	pause.pressed.connect(toggle)
	row.add_child(pause)
	slider.min_value = 700
	slider.max_value = 820
	slider.step = 0.01
	slider.custom_minimum_size.x = 285
	slider.value_changed.connect(seek)
	row.add_child(slider)
	row.add_child(stamp)
	for key in ["view","reset"]:
		var b := Button.new()
		b.text = words[key]
		if key == "view":
			b.pressed.connect(func(): set_camera(angle+1))
		else:
			b.pressed.connect(reset)
		row.add_child(b)
	for child in row.get_children():
		child.custom_minimum_size.y = 46
	var title := Button.new()
	title.text = words.title
	title.position = Vector2(20,20)
	title.text += "   ·   "+words.live+" →"
	title.pressed.connect(func(): get_tree().change_scene_to_file("res://north/live.tscn"))
	interface.add_child(title)
	if not has_method("start"):
		var city := Button.new()
		city.text = "Urban Commons   /   V17"
		city.position = Vector2(20,68)
		city.pressed.connect(func(): get_tree().change_scene_to_file("res://city/main.tscn"))
		interface.add_child(city)

func reset():
	set_camera(0)
	minute = 735
	playing = false
	select(0)

func select(index: int):
	mode = index
	for i in range(options.size()):
		options[i].set_pressed_no_signal(i == mode)
	for p in people.values():
		p.visible = false
		p.queue_free()
	people.clear()
	for v in data.variants[mode].visits:
		var person := Visitor.new()
		add_child(person)
		person.configure(int(v.id))
		people[v.id] = person
	refresh()

func toggle():
	if minute >= 820:
		minute = 700
	playing = not playing
	refresh()

func seek(value: float):
	playing = false
	minute = clampf(value,700,820)
	refresh()

func _unhandled_key_input(event: InputEvent):
	if not active or not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_SPACE: toggle()
		KEY_C: set_camera(angle+1)
		KEY_H: interface.visible = not interface.visible
		KEY_R: reset()
		KEY_1,KEY_2,KEY_3: select(event.keycode-KEY_1)

func _process(delta: float):
	if not active or not playing:
		return
	minute = minf(820,minute + delta*0.55)
	if minute == 820:
		playing = false
	refresh()

func refresh():
	slider.set_value_no_signal(minute)
	pause.text = words.pause if playing else words.play
	stamp.text = "%02d:%02d" % [floori(minute/60),int(minute)%60]
	var i := clampi(floori(minute)-700,0,119)
	var a: Dictionary = data.sunlight[i]
	var b: Dictionary = data.sunlight[i+1]
	var t := minute-700.0-i
	park.sunlight({"yaw":lerpf(a.yaw,b.yaw,t),"altitude":lerpf(a.altitude,b.altitude,t)})
	for s in data.seats:
		var chair: Node3D = park.seats[int(s.id)]
		var x: float = 22.5 if mode == 1 and s.id == 160 else s.x
		chair.position = Park.point(x,s.y,s.z)
		chair.rotation.y = s.angle
		chair.get_child(-1).visible = true
	for v in data.variants[mode].visits:
		if minute >= v.pick:
			move_chair(park.seats[int(v.seat)],v)
		var person: Node3D = people[v.id]
		var f := sample_pose(v.frames,minute)
		person.visible = not f.is_empty()
		if person.visible:
			person.position = Park.point(f[1],f[2],0.016)
			person.rotation.y = f[3]
			person.pose(f,(minute-700.0)/0.55)

func move_chair(chair: Node3D, v: Dictionary):
	var elapsed: float = minute-v.pick
	var t := smoothstep(0.55,4.45,elapsed)
	var lift := 0.13*(smoothstep(0.0,0.55,elapsed)-smoothstep(4.45,5.0,elapsed))
	var start: Dictionary = v["from"]
	chair.position = Park.point(lerpf(start.x,v.to.x,t),lerpf(start.y,v.to.y,t),0.016+lift)
	chair.get_child(-1).visible = lift < 0.005
	chair.rotation.y = lerp_angle(start.angle,v.to.angle,smoothstep(3.8,5.0,elapsed))

func sample_pose(frames: Array, m: float) -> Array:
	if m < frames.front()[0] or m > frames.back()[0]:
		return []
	var lo := 0
	var hi := frames.size()-1
	while hi-lo > 1:
		var mid := (lo+hi) >> 1
		if frames[mid][0] <= m:
			lo = mid
		else:
			hi = mid
	var a: Array = frames[lo]
	var b: Array = frames[hi]
	var t := inverse_lerp(a[0],b[0],m)
	var result := [m]
	for i in range(1,8):
		result.append(lerp_angle(a[i],b[i],t) if i == 3 else lerpf(a[i],b[i],t))
	return result

# Restoring a scenario and time reconstructs the same chair states and occupants.
func restore():
	var config := ConfigFile.new()
	if config.load(SAVE) == OK:
		mode = clampi(config.get_value("walk","mode",0),0,2)
		angle = clampi(config.get_value("walk","view",0),0,2)
		minute = clampf(config.get_value("walk","minute",735.0),700,820)
		playing = false

func _notification(what):
	if active and mode<MODES.size() and get_script().resource_path=="res://north/main.gd" and (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED):
		var config := ConfigFile.new()
		config.set_value("walk","mode",mode)
		config.set_value("walk","view",angle)
		config.set_value("walk","minute",minute)
		config.save(SAVE)
