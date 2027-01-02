extends Node3D
const Season := preload("res://city/season.gd")
const Park := preload("res://city/park.gd")
const Day := preload("res://city/day.gd")
func save_path() -> String:
	return "user://commons-v17-%s.cfg"%("london" if sim.settings.london else ("history" if sim.history else "park"))

const DATES = [21,91,124,194,230,300]
const CAMS = ["all","chairs","fountain","cafe","library","carousel","subway","lawn","rent","district","stacks","avenue","sixth","fortieth","vendor","bus","bank","kitchens","bikes","north_grove","south_grove"]
var sim
var held := {}
var auto_settle := false
var view_index := 0
var view_menu:OptionButton
var view_ids:=[]
var park
var ui := CanvasLayer.new()
var minute := 735.0
var speed := 1.0
var running := true
var labels: Dictionary
var words: Dictionary
var lang := "en"
var stamp: Label
var detail: Label
var balance: Label
var status: Label
var slider: HSlider
var clock_button: Button
var plan: PanelContainer
var following := -1
var visible_plan := true
var skip := false
var around: MenuButton
var noise := preload("res://city/ambience.gd").new()
var sound_button: Button
var notice := ""
var notice_until := 0
var fingers := {}
var touch_prev := {}
var multitouch := false
var orbit_hold := 0
var orbit_hold_time := 0.0
var orbit_held_moved := false
var handheld := OS.has_feature("android") or "--phone" in OS.get_cmdline_user_args()
var quality := 1 if handheld else 2
var press_at := Vector2.ZERO
var tap_pending := false
var card: PanelContainer
var timeline_panel: PanelContainer
var top_panel: PanelContainer

func inform(message: String):
	notice=message
	notice_until=Time.get_ticks_msec()+2600
	render()


func _ready():
	add_child(ui)
	if handheld:
		visible_plan=false
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
		var theme:=Theme.new()
		theme.default_font_size=20
		get_window().theme=theme
		Engine.max_fps=30
	add_child(noise)
	labels=JSON.parse_string(FileAccess.get_file_as_string("res://city/labels.json"))
	if TranslationServer.get_locale().begins_with("zh"): lang="zh"
	words=labels[lang]
	if not FileAccess.file_exists("res://runtime/city.json") or not FileAccess.file_exists("res://runtime/streets.json"):
		label(ui,words.missing)
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json"))
	preload("res://city/grove.gd").index_crowns(data.layers)
	sim=Season.new(data.calendar)
	park=Park.new()
	add_child(park)
	park.setup(data)
	apply_quality(quality)
	get_viewport().size_changed.connect(reflow)
	switch_view(0)
	refresh()

func label(parent: Node,value: String,size := 15) -> Label:
	var n := Label.new()
	n.text=value
	n.add_theme_font_size_override("font_size",size+2 if handheld else size)
	parent.add_child(n)
	return n

func panel(p: Vector2) -> PanelContainer:
	var n := PanelContainer.new()
	ui.add_child(n)
	n.position=p
	var style := StyleBoxFlat.new()
	style.bg_color=Color("193631ec")
	style.set_corner_radius_all(12)
	style.set_content_margin_all(10)
	n.add_theme_stylebox_override("panel",style)
	return n

func button(row: Node,caption: String,fn: Callable) -> Button:
	var b := Button.new()
	b.text=caption
	b.custom_minimum_size=Vector2(62,49) if handheld else Vector2(47,37)
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(fn)
	row.add_child(b)
	return b

func line(parent: Node) -> HBoxContainer:
	var n := HBoxContainer.new()
	parent.add_child(n)
	return n

func menu(row: Node,items: Array,selected: int,fn: Callable) -> OptionButton:
	var b := OptionButton.new()
	for item in items: b.add_item(item)
	b.selected=selected
	b.custom_minimum_size.y=49 if handheld else 37
	b.item_selected.connect(fn)
	row.add_child(b)
	return b

func controls():
	for old in ui.get_children():
		old.visible=false
		old.queue_free()
	words=labels[lang]
	top_panel=panel(Vector2(16,14))
	var row := line(top_panel)
	if held.is_empty():
		var mode: int = 2 if sim.settings.london else (1 if sim.history else 0)
		menu(row,words.modes,mode,func(i): confirm(func(): auto_settle=false;sim.reset(i==2,i==1);minute=735;switch_view(0);refresh()))
		button(row,words.tour,enter_tour)
		button(row,words.plan,func():visible_plan=not visible_plan;plan.visible=visible_plan;reflow())
		button(row,words.save,save_game)
		button(row,words.load,func():confirm(load_game))
	else:
		button(row,words.back,exit_tour)
		var names: Array=words.dates.duplicate()
		if sim.settings.london: names[1]=words.aug
		names.push_front(words.calendar)
		menu(row,names,0,func(i):
			if i>0:bookmark(i-1))
		var month:=int(sim.today.date.date.substr(5,2))
		var day:=int(sim.today.date.date.substr(8,2))
		var dates:=month_dates(month)
		menu(row,words.months,month-1,func(i):tour_date(i+1,day))
		menu(row,range(1,dates.size()+1).map(func(n):return str(n)),day-1,func(i):tour_date(month,i+1))
		menu(row,words.weather_modes,sim.settings.weather,func(i):adjust("weather",i))
		if sim.today.site.profile.has("events"):
			menu(row,words.events,sim.settings.event,func(i):adjust("event",i))
	button(row,words.lang,func():lang="en" if lang=="zh" else "zh";controls();render())
	if held.is_empty():button(row,words.replay,func():confirm(func():get_tree().change_scene_to_file("res://north/main.tscn")))
	menu(row,words.quality,quality,apply_quality)
	button(row,words.view_only,func():ui.visible=false)
	card=panel(Vector2(16,88))
	var head := VBoxContainer.new()
	card.add_child(head)
	stamp=label(head,"",18)
	status=label(head,"")
	var cameras := line(head)
	var views := []
	var indices := []
	for i in range(CAMS.size()):
		if i==0 or sim.today.site.nodes.has(CAMS[i]) or (i>=9 and not sim.settings.london):
			views.append(words.views[i])
			indices.append(i)
	view_ids=indices
	view_menu=menu(cameras,views,maxi(0,indices.find(view_index)),func(i):switch_view(indices[i]);render())
	button(cameras,words.track if following<0 else words.more,follow)
	for step in [[-1,"↶"],[1,"↷"]]:
		var dir:int=step[0]
		var spin:=button(cameras,step[1],func():
			if not orbit_held_moved:orbit(dir*PI/8)
			orbit_held_moved=false)
		spin.button_down.connect(func():orbit_hold=dir;orbit_hold_time=0.0;orbit_held_moved=false)
		spin.button_up.connect(func():if orbit_hold==dir:orbit_hold=0)
	button(cameras,"−",func():zoom(1.3))
	button(cameras,"+",func():zoom(0.72))
	around=MenuButton.new()
	around.text=words.now
	around.custom_minimum_size.y=49 if handheld else 37
	cameras.add_child(around)
	around.get_popup().about_to_popup.connect(populate_now)
	around.get_popup().index_pressed.connect(func(i):visit_now(around.get_popup().get_item_metadata(i)))
	plan=panel(Vector2(900,82))
	plan.visible=visible_plan and held.is_empty()
	var body := VBoxContainer.new()
	plan.add_child(body)
	balance=label(body,"",16)
	if sim.history:
		label(body,words.goals[sim.book.chapter])
	var p: Dictionary=sim.settings
	var fields:Array=sim.today.site.profile.fields
	var restricted:bool=sim.today.restore or sim.today.date.ice!="off"
	var special: bool=sim.book.chapter==3 and restricted
	if sim.book.chapter==0: label(body,words.locked,13)
	if restricted: label(body,words.alternate if special else words.turf,13)
	elif p.event and sim.today.activity=="": label(body,words.called,13)
	var items := {"event":words.events,"weather":words.weather_modes,"dining":words.dining_modes}
	var counts := Season.COUNTS
	if special: items.event=[words.events[0],words.actions.music]
	for i in range(0,fields.size(),2):
		var r := line(body)
		for k in fields.slice(i,i+2):
			var group := VBoxContainer.new()
			group.custom_minimum_size.x=160
			r.add_child(group)
			label(group,words[k],13)
			if k=="autoplay":
				menu(group,[words.off,words.on],int(auto_settle),func(j):auto_settle=bool(j))
			elif counts.has(k):
				var values: Array=counts[k]
				menu(group,values.map(func(v):return str(v)),values.find(p[k]),func(j):adjust(k,values[j]))
			elif items.has(k):
				menu(group,items[k],mini(items[k].size()-1,p[k]),func(j):adjust(k,j))
			else:
				menu(group,[words.off,words.on],int(p[k]),func(j):adjust(k,bool(j)))
			if handheld:group.get_child(-1).custom_minimum_size.y=42
			if (sim.book.chapter==0 and k in ["chairs","blocked"]) or (k=="event" and restricted and not special):
				group.get_child(-1).disabled=true
	detail=label(body,"",13 if handheld else 15)
	var actions := line(body)
	button(actions,words.inspect if sim.baseline.is_empty() else words.clear,compare)
	button(actions,words.details,ledger)
	button(actions,words.next,settle)
	timeline_panel=panel(Vector2(16,647))
	var timeline := line(timeline_panel)
	clock_button=button(timeline,words.pause,toggle)
	for rate in [0.1,1,10,60]:
		button(timeline,"×"+str(rate),func():speed=rate;running=true)
	slider=HSlider.new()
	slider.min_value=Day.OPEN
	slider.max_value=Day.END
	slider.step=0.01
	slider.custom_minimum_size=Vector2(500,49) if handheld else Vector2(558,38)
	timeline.add_child(slider)
	slider.value_changed.connect(func(v):minute=v;running=false;render())
	sound_button=button(timeline,words.mute if noise.playing else words.quiet,toggle_sound)
	reflow()

func reflow():
	if not is_instance_valid(timeline_panel):return
	var size:=get_viewport().get_visible_rect().size
	var inset:=maxf(16.0,minf(64.0,(size.x-1248.0)/2))
	if handheld:
		slider.custom_minimum_size.x=clampf(size.x-2*inset-(924 if visible_plan else 492),230,740)
		top_panel.position=Vector2(inset,10)
		card.position=Vector2(inset,87)
		timeline_panel.position=Vector2(inset,size.y-80)
		plan.position=Vector2(size.x-inset-406,86)
		timeline_panel.reset_size()
	else:
		timeline_panel.position.y=size.y-73
	if park:park.look(park.focused,park.width,park.tilt,rad_to_deg(park.yaw),park.focal_height)

func apply_quality(level:int):
	if level<0 or level>2:return
	quality=level
	var vp:=get_viewport()
	var scale_factor:=minf(1.0,1080.0/maxf(1.0,get_window().size.y)) if handheld else 1.0
	vp.scaling_3d_scale=clampf([0.60,0.8,1.0][level]*scale_factor,0.3,1.0)
	vp.msaa_3d=Viewport.MSAA_2X if level==2 else Viewport.MSAA_DISABLED
	park.close_limit=[6,12,18][level]
	park.crowd.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if level==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	RenderingServer.directional_shadow_atlas_set_size([1024,2048,2048][level],true)
	if is_instance_valid(slider):render()

func confirm(action: Callable):
	var was_running:=running
	running=false
	var dialog := ConfirmationDialog.new()
	add_child(dialog)
	dialog.dialog_text=words.reset
	dialog.ok_button_text=words.approve
	dialog.cancel_button_text=words.cancel
	dialog.confirmed.connect(action)
	dialog.canceled.connect(func():running=was_running;controls();render())
	dialog.visibility_changed.connect(func():
		if not dialog.visible:dialog.queue_free())
	dialog.popup_centered()

func toggle_sound():
	if noise.playing:
		noise.stop()
		sound_button.text=words.quiet
		return
	sound_button.text=words.mute
	noise.listen(sim.today,minute,park.focused,park.width,park.yaw)
	noise.play()

func month_dates(month:int) -> Array:
	var dates:=[]
	for i in sim.calendar.size():
		if int(sim.calendar[i].date.substr(5,2))==month:dates.append(i)
	return dates

func tour_date(month:int,day:int):
	if held.is_empty() or month<1 or month>12 or day<1:return
	var dates:=month_dates(month)
	sim.book.day=dates[mini(day,dates.size())-1]
	sim.replan()
	refresh()

func enter_tour():
	if not held.is_empty():return
	held={"sim":sim,"minute":minute,"speed":speed,"running":running,"following":following,
		"plan":visible_plan,"camera":[park.focused,park.width,park.tilt,rad_to_deg(park.yaw),park.focal_height],
		"view":view_index,"sound":noise.playing,"quality":quality}
	var copy=Season.new(sim.calendar,sim.settings.london)
	copy.settings=sim.settings.duplicate()
	copy.book=sim.book.duplicate(true)
	copy.replan()
	sim=copy
	visible_plan=false
	notice=""
	notice_until=0
	refresh()

func exit_tour():
	if held.is_empty():return
	sim=held.sim
	minute=held.minute
	speed=held.speed
	running=held.running
	following=held.following
	visible_plan=held.plan
	view_index=held.view
	park.arrange(sim.today)
	park.look.callv(held.camera)
	if noise.playing!=held.sound:toggle_sound()
	var previous_quality:int=held.quality
	held.clear()
	controls()
	apply_quality(previous_quality)

func bookmark(i: int):
	if held.is_empty() or i<0 or i>=DATES.size():return
	sim.settings.event=1 if i==1 and not sim.settings.london else 0
	sim.settings.weather=2 if i==3 else 0
	var evening: bool=i==1 and not sim.settings.london
	minute=1230 if evening else 745
	sim.book.day=DATES[i]
	sim.replan()
	switch_view(7 if evening else 0)
	refresh()

func refresh():
	following=-1
	park.arrange(sim.today)
	controls()
	render()

func adjust(k: String,v):
	if not held.is_empty() and k not in ["weather","event"]:return
	if held.is_empty() and k=="weather":return
	sim.settings[k]=v
	sim.replan()
	refresh()

func compare():
	if not held.is_empty():return
	if sim.baseline.is_empty(): sim.mark_baseline()
	else: sim.baseline.clear()
	controls()
	render()

func settle(continuous:=false):
	if not held.is_empty():return
	sim.settle(true,true)
	minute=Day.OPEN
	running=continuous
	refresh()

func ledger():
	if not held.is_empty():return
	running=false
	var dialog := AcceptDialog.new()
	dialog.title=words.details
	add_child(dialog)
	var lines := [words.total%[sim.book.total_income,sim.book.total_cost,sim.book.total_trips]]
	var sums := {}
	for e in sim.today.ledger: sums[e[1]]=sums.get(e[1],0)+e[2]
	for k in sums: lines.append("%s    %+d"%[words.get(k,words.actions.get(k,k)),sums[k]])
	for e in sim.report.slice(-4): lines.append("%s   +%d   −%d"%[e[0],e[1],e[2]])
	dialog.dialog_text="\n".join(lines)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	dialog.popup_centered()

func save_game():
	if not held.is_empty():return
	var config := ConfigFile.new()
	config.set_value("city","snapshot",sim.snapshot())
	config.set_value("city","minute",minute)
	inform(words.saved if config.save(save_path())==OK else words.failed)

func load_game():
	if not held.is_empty():return
	var config := ConfigFile.new()
	if config.load(save_path())!=OK:
		inform(words.empty)
		return
	var at=config.get_value("city","minute",null)
	if not (at is float or at is int) or not is_finite(at) or at<Day.OPEN or at>Day.END or not sim.restore(config.get_value("city","snapshot",{})):
		inform(words.empty)
		return
	minute=at
	auto_settle=false
	switch_view(0)
	refresh()
	inform(words.loaded)

func populate_now():
	# Freeze the same instant while comparing areas. Include staff on site.
	running=false
	render()
	var popup:=around.get_popup()
	popup.clear()
	var counts: Dictionary=sim.today.activity_counts(minute)
	for key in counts:
		popup.add_item("%s    %d"%[words.actions[key],counts[key]])
		popup.set_item_metadata(popup.item_count-1,key)
	if counts.is_empty():
		popup.add_item(words.none)
		popup.set_item_disabled(0,true)

func visit_now(key: String):
	following=-1
	if key=="walk":switch_view(0)
	elif key in ["lawn","stage","film","yoga","skate"]:switch_view(7)
	elif key in ["grove","edge"]:
		for stay in sim.today.reservations.get(key,[]):
			if stay.start<=minute and minute<stay.end:
				park.look(stay.point,14,23,-108)
				break
	elif key=="sport":park.look(Day.Places.PING,11,32,-70)
	elif key=="food":park.look(sim.today.site.nodes.food+Vector2(0,1.4),16,40,-99)
	elif key=="market":park.look(Vector2(0,19),63,43,-96)
	elif key=="rent":park.look(Vector2(14,22),23,22,-107)
	elif key=="library":park.look(sim.today.site.nodes.library,34,32,0)
	else:park.look(sim.today.site.nodes[key],22,34,-107)
	render()

func switch_view(i: int):
	view_index=i
	if is_instance_valid(view_menu):view_menu.selected=view_ids.find(i)
	following=-1
	var target: Vector2=sim.today.site.nodes.get(CAMS[i],Vector2.ZERO)
	var widths=[154,16,39,48,56,36,46,79,19]
	if not sim.settings.london:
		match i:
			0:park.look(Vector2(22,0),219,50,-105);return
			4:park.look(Vector2(181,0),80,27,-10);return
			9:park.look(Vector2(50,0),355,52,-101);return
			10:park.look(Vector2(97,0),149,24,180);return
			11:park.look(Vector2(162,0),164,25,10);return
			12:park.look(Vector2(-104,23),52,28,-36);return
			13:park.look(Vector2(-108,-87),46,23,43);return
			14:park.look(Vector2(-78,70),35,22,137);return
			15:park.look(Vector2(204,3),48,23,-24);return
			16:park.look(Vector2(-123,-102),257,17,48,61);return
			17:park.look(Vector2(21,73),16,21,-70);return
			19:park.look(Vector2(-7,43.3),18,21,-96);return
			20:park.look(Vector2(9,-42),18,24,101);return
			18:
				var x:float=park.curbside.bike_x(0,minute)
				for j in park.curbside.OFFSETS.size():
					var other:float=park.curbside.bike_x(j,minute)
					if absf(other+41)<absf(x+41):x=other
				park.look(Vector2(x+3,-84),18,18,-112)
				return
	if i>=widths.size():return
	if i==0 and sim.settings.london: widths[0]=115
	if i==7 and sim.today.activity=="film":
		park.look(Vector2(4,0),58,11,-5)
	else:
		park.look(target,widths[i],46 if i==0 else 32,-90 if i==7 else -112)

func orbit(angle: float,factor:=1.0,tilt_delta:=0.0):
	following=-1
	var next_tilt:=clampf(park.tilt+tilt_delta,18.0,62.0)
	park.look(park.focused,clampf(park.width*factor,10,390),next_tilt,rad_to_deg(wrapf(park.yaw+angle,-PI,PI)),park.focal_height)
	if not running:render()

func pan_screen(relative: Vector2):
	following=-1
	var view_width:=maxf(1.0,get_viewport().get_visible_rect().size.x)
	var pan: Vector2=Vector2(-relative.x,relative.y/maxf(0.25,sin(deg_to_rad(park.tilt)))).rotated(park.yaw+PI/2)*park.width/view_width
	park.look(park.focused+pan,park.width,park.tilt,rad_to_deg(park.yaw),park.focal_height)
	if not running:render()

func tap_scene(at: Vector2):
	if not ui.visible:
		ui.visible=true
		return
	var hit:=pick_visitor(at)
	if hit>=0:
		following=hit
		speed=0.1
		controls()
		render()

func zoom(factor: float):
	orbit(0,factor)

func follow():
	var n: int=sim.today.people.size()
	for i in range(1,n+1):
		var j: int=(following+i)%n
		var a=sim.today.people[j]
		if minute>=a.at and minute<a.time:
			following=j
			speed=0.1
			controls()
			render()
			return
	status.text=words.none

func render():
	var d=sim.today
	var m=d.metrics
	slider.set_value_no_signal(minute)
	clock_button.text=words.pause if running else words.play
	stamp.text="%s    %02d:%02d   ×%s"%[d.date.date,int(minute)/60,int(minute)%60,str(speed)]
	stamp.text+="   "+words.weather_modes[sim.settings.weather]
	if held.is_empty() and auto_settle:stamp.text+=" · "+words.autoplay
	status.text=words.hint if handheld else words.forecast+"   ·   "+words.currency
	if not held.is_empty():status.text=words.preview
	if following>=0:
		var a=d.people[following]
		var pose=Day.sample(a,minute)
		if not pose.is_empty():
			park.look(pose.p,19,28,-105)
			var goal:String=words.passage if a.visits.is_empty() else words.actions[a.visits[0]]
			var next:String=words.leave
			for part in a.traces:
				if part.end>minute and part.action=="walk":
					next=words.actions.get(part.to,words.leave)
					break
			status.text=words.visitor%[words.roles[a.role],a.id,words.actions[pose.action],goal,next]
		else: following=-1
	if Time.get_ticks_msec()<notice_until: status.text=notice
	balance.text=words.balance%[sim.book.balance,sim.report.size()]
	if d.account.balance<0: balance.text+=" · "+words.debt
	detail.text=words.summary%[m.trips,m.returns,m.diversity,m.free,m.lost,m.meet,m.income,m.cost,m.income-m.cost,d.account.clean,d.account.wear,m.walk]
	if not sim.baseline.is_empty():
		var b=sim.baseline
		detail.text+="\n"+words.compare%[m.free-b.free,m.income-m.cost-b.income+b.cost]
	park.tracking=following
	park.draw_day(d,minute)

func toggle():
	if minute>=Day.END: minute=Day.OPEN
	running=not running
	render()

func _process(delta: float):
	if not sim:return
	if orbit_hold!=0:
		orbit_hold_time+=delta
		if orbit_hold_time>=0.20:
			orbit_held_moved=true
			orbit(orbit_hold*1.25*delta)
	if noise.playing:noise.listen(sim.today,minute,park.focused,park.width,park.yaw)
	if notice!="" and Time.get_ticks_msec()>=notice_until:
		notice=""
		if not running:render()
	if not running:return
	minute=minf(Day.END,minute+delta*speed)
	if minute>=Day.END:
		if auto_settle and held.is_empty():
			settle(true)
			return
		running=false
	render()

func pick_visitor(at:Vector2) -> int:
	var best:=-1
	var closest:=30.0 if handheld else 18.0
	for i in range(sim.today.people.size()):
		var a:Dictionary=sim.today.people[i]
		if minute<a.at or minute>=a.time:continue
		var pose:=Day.sample(a,minute)
		if pose.is_empty():continue
		var center:=Park.point(pose.p,0.56 if pose.action=="lawn" else 0.92)
		if not park.camera.is_position_in_frustum(center):continue
		var dist:float=park.camera.unproject_position(center).distance_to(at)
		if dist<closest:
			best=i
			closest=dist
	return best

func _input(e):
	if e is InputEventScreenTouch and not e.pressed:
		var had_single:bool=fingers.size()==1 and not multitouch and tap_pending and fingers.has(e.index)
		var tap_pos:Vector2=e.position
		fingers.erase(e.index)
		touch_prev.erase(e.index)
		if had_single and tap_pos.distance_to(press_at)<12:
			tap_pending=false
			tap_scene(tap_pos)
		if fingers.is_empty():
			multitouch=false
			tap_pending=false
	if e is InputEventMouseButton and not e.pressed:
		# A release swallowed by a control must not leave a stale tap.
		call_deferred("end_press")

func end_press():
	tap_pending=false

func _unhandled_input(e):
	if not sim:return
	if e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index]=e.position
			touch_prev[e.index]=Vector2.ZERO
			if fingers.size()>1:
				multitouch=true
				tap_pending=false
			elif not multitouch:
				tap_pending=true
				press_at=e.position
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and fingers.is_empty() and not multitouch:
		if e.pressed:
			tap_pending=true
			press_at=e.position
		elif tap_pending and e.position.distance_to(press_at)<10:
			tap_pending=false
			tap_scene(e.position)
	if e is InputEventScreenDrag and fingers.has(e.index):
		if fingers.size()==2:
			multitouch=true
			tap_pending=false
			var pair:=fingers.keys()
			var other_id=pair[1] if e.index==pair[0] else pair[0]
			var other: Vector2=fingers[other_id]
			var dist: float=other.distance_to(e.position)
			var prior:Vector2=fingers[e.index]-other
			var curr:Vector2=e.position-other
			var other_rel:Vector2=touch_prev.get(other_id,Vector2.ZERO)
			if dist>20 and prior.length()>20:
				var delta_angle:=prior.angle_to(curr)
				var ratio:=clampf(prior.length()/dist,0.82,1.22)
				var parallel_tilt:bool=absf(e.relative.y)>absf(e.relative.x)*1.4 and e.relative.y*other_rel.y>0.0 and absf(delta_angle)<0.04 and absf(ratio-1.0)<0.03
				if parallel_tilt:
					orbit(0.0,1.0,e.relative.y*0.14)
				else:
					orbit(delta_angle,ratio)
			touch_prev[e.index]=e.relative
		elif fingers.size()==1 and not multitouch:
			if tap_pending and e.position.distance_to(press_at)<10:
				fingers[e.index]=e.position
				return
			tap_pending=false
			pan_screen(e.relative)
		fingers[e.index]=e.position
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:toggle()
			KEY_Q:orbit(-PI/12)
			KEY_E:orbit(PI/12)
			KEY_H:ui.visible=not ui.visible
			KEY_F:follow()
			KEY_R:switch_view(0);render()
			KEY_ESCAPE:
				if held.is_empty():switch_view(0);render()
				else:exit_tour()
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(0.82 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.22)
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		orbit(e.relative.x*0.006,1.0,e.relative.y*0.14)
	if e is InputEventMouseMotion and fingers.is_empty() and not multitouch and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		if tap_pending and e.position.distance_to(press_at)<10:return
		tap_pending=false
		pan_screen(e.relative)
