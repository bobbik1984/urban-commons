extends Node3D
const Traffic := preload("res://city/traffic.gd")
const Day := preload("res://city/day.gd")
const Places := preload("res://city/places.gd")
const STAGE_Z := -23.0
const Visitor := preload("res://north/visitor.gd")
const shader := preload("res://city/surface.gdshader")
const PALETTE = ["86acbf","b55636","efbe57","487d68","9989bd","ca8469","a6773d","396052","db745e"]
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var lamp := StandardMaterial3D.new()
var surfaces := {}
var mesh_nodes := {}
var city := Node3D.new()
var field := Node3D.new()
var props := Node3D.new()
var walkers := []
var parcel_count:=0
var library_trim:Array[GeometryInstance3D]=[]
var street_leaves:StandardMaterial3D
var street_canopy:MultiMeshInstance3D
var tracking := -1
var close_limit := 18
var london_crowns := []
var london_lamps := []
var previous_paid := -1
var cars := []
var curbside:=preload("res://city/curbside.gd").new()
var chairs := []
var show := Node3D.new()
var screen := Node3D.new()
var focused := Vector2.ZERO
var focal_height:=0.0
var width := 148.0
var tilt := 38.0
var yaw := -1.97
var second := false
var frozen := false
var crowd := MultiMeshInstance3D.new()
var slots := {}
var draw_count := 0
var lawn_rugs := []
const PICNIC_COLORS := ["e97856","328e9c","efbd4b","8672a9","4070a8","fff0c8","d45064"]
const OFFICE_SHIRTS:=[Color("86acbf"),Color("edeade"),Color("70879f"),Color("e0afa2"),
	Color("b3cdbc"),Color("d4ddee"),Color("ac9fbc"),Color("508a89")]
const SHIRTS := ["ee7547","e9c23e","fdf2db","298477","467bc5","c94353","5861a4","2d4c5a","f6a587"]
var performers := []
var audience:=preload("res://city/audience.gd").new()
var wash := OmniLight3D.new()
var pane := StandardMaterial3D.new()
var chair_model = preload("res://runtime/chair.glb")
var markers := []
var film: MeshInstance3D
var ball: MeshInstance3D

static func point(p: Vector2,h := 0.0) -> Vector3:
	return Vector3(p.x,h,-p.y)

func prim(parent: Node3D,p: Vector3,size: Vector3,color: String,round_shape := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if round_shape:
		var mesh := SphereMesh.new()
		mesh.radial_segments=9
		mesh.rings=5
		n.mesh=mesh
	else:
		n.mesh=BoxMesh.new()
	n.position=p
	n.scale=size
	if color=="light":
		n.material_override=lamp
	elif not slots.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		slots[color]=mat
	if color!="light": n.material_override=slots[color]
	parent.add_child(n)
	return n

func layer(name_key: String,vertices: PackedVector3Array,colors: PackedColorArray,indices: PackedInt32Array,centers:=PackedVector2Array(),styles:=PackedVector2Array()):
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	if not centers.is_empty():
		arrays[Mesh.ARRAY_TEX_UV]=centers
		arrays[Mesh.ARRAY_TEX_UV2]=styles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var st := SurfaceTool.new()
	st.create_from(mesh,0)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh=st.commit()
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://city/land.gdshader")
	if name_key=="sky":mat.shader=shader
	if name_key in ["Library","LibraryRelief"]:mat.shader=preload("res://city/stone.gdshader")
	if name_key in ["Summer.Lawn","Winter.Deck","Winter.Ice","Paving","Block","Sport","EastTerrace","LawnEdge","Sidewalk","Ground","Road","Planting","Water","Fountain"]:
		mat.shader=preload("res://city/ground.gdshader")
		var surface_kind:=0
		match name_key:
			"Summer.Lawn": surface_kind=1
			"Sidewalk","Ground": surface_kind=2
			"Road": surface_kind=3
			"EastTerrace","LawnEdge": surface_kind=4
			"Winter.Deck": surface_kind=5
			"Winter.Ice": surface_kind=6
			"Planting": surface_kind=7
			"Water": surface_kind=8
			"Fountain": surface_kind=9
		mat.set_shader_parameter("kind",surface_kind)
	mat.set_shader_parameter("crown",name_key=="Summer.Crowns")
	mat.set_shader_parameter("earth",name_key in ["Paving","Block","Planting","Summer.Lawn","Winter.Deck","Sidewalk","Ground","Road","EastTerrace","LawnEdge","Water"])
	n.material_override=mat
	surfaces[name_key]=mat
	city.add_child(n)
	mesh_nodes[name_key]=n

func import_meshes(data: Dictionary):
	for key in data.layers:
		var buf: Array = data.layers[key]
		var verts := Marshalls.base64_to_raw(buf[0]).to_float32_array()
		var colors := Marshalls.base64_to_raw(buf[1])
		var ids := Marshalls.base64_to_raw(buf[2]).to_int32_array()
		var points := PackedVector3Array()
		var paint := PackedColorArray()
		for j in range(colors.size()/4):
			points.append(Vector3(verts[3*j],verts[3*j+1],verts[3*j+2]))
			paint.append(Color8(colors[j*4],colors[j*4+1],colors[j*4+2]))
		if key=="Seats":
			var filtered := PackedInt32Array()
			for i in range(0,ids.size(),3):
				var p := points[ids[i]]
				if absf(p.z+38.5)>0.75 or p.x<4 or p.x>26:
					filtered.append_array(ids.slice(i,i+3))
			ids=filtered
		if key=="Winter.Shops":
			for j in range(36):
				var subset := PackedInt32Array()
				for i in range(0,ids.size(),3):
					if ids[i]/46==j: subset.append_array(ids.slice(i,i+3))
				layer("stall"+str(j),points,paint,subset)
			continue
		layer(key,points,paint,ids)
	preload("res://city/district.gd").new().build(self,data)
	var first_trim:=city.get_child_count()
	preload("res://city/library.gd").new().build(self)
	for i in range(first_trim,city.get_child_count()):
		var part:=city.get_child(i) as GeometryInstance3D
		if part and part!=mesh_nodes.LibraryRelief:library_trim.append(part)

func setup(data: Dictionary):
	for n in [camera,city,field,props,sun,crowd,show,screen]:
		add_child(n)
	add_child(audience)
	add_child(wash)
	wash.position=Vector3(0,6,-16)
	wash.light_color=Color("ffe4b1")
	wash.omni_range=45
	camera.current=true
	var world := WorldEnvironment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_blur=1.5
	sun.directional_shadow_max_distance=560
	sun.shadow_normal_bias=0.53
	lamp.albedo_color=Color("fff0c8")
	lamp.emission_enabled=true
	lamp.emission=Color("ffb550")
	import_meshes(data)
	preload("res://city/grove.gd").furnish(self)
	green_park()
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var body_shape := SphereMesh.new()
	body_shape.radial_segments=7
	body_shape.rings=3
	var coat := StandardMaterial3D.new()
	coat.vertex_color_use_as_albedo=true
	body_shape.material=coat
	mm.mesh=body_shape
	mm.instance_count=8192
	crowd.multimesh=mm
	for i in range(12):
		var seat := chair_model.instantiate() as Node3D
		add_child(seat)
		chairs.append(seat)
	make_show()
	var table:=Node3D.new()
	city.add_child(table)
	table.position=point(Places.PING)
	table.rotation.y=-0.011
	for side in [-1,1]:
		prim(table,Vector3(side*1.23,0.776,0),Vector3(0.027,0.008,1.58),"e6e9cf")
		prim(table,Vector3(0,0.776,side*0.79),Vector3(2.48,0.008,0.027),"e6e9cf")
		for end in [-1,1]:
			prim(table,Vector3(side*0.94,0.31,end*0.61),Vector3(0.084,0.62,0.084),"31493f")
	prim(table,Vector3(0,0.776,0),Vector3(2.49,0.008,0.015),"e6e9cf")
	prim(table,Vector3(0,0.919,0),Vector3(0.15,0.018,1.64),"e6e9cf")
	ball=prim(city,Vector3.ZERO,Vector3.ONE*0.075,"fff6cb",true)
	for i in range(14):
		var p := Vector3(-42+i%7*14,3.45,30 if i<7 else -30)
		var post := prim(city,p-Vector3.UP*1.72,Vector3(0.11,3.44,0.11),"374841")
		prim(city,p,Vector3(0.47,0.53,0.47),"light",true)
		post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		city.add_child(l)
		l.position=p
		l.omni_range=9
		l.light_color=Color("ffd195")
		markers.append(l)
	# Limestone balustrade planters framing the east terrace edge overlooking the lawn.
	for sz in [-1.0,1.0]:
		for z in [13.2,20.8]:
			var bp:=Vector3(55.2,0.83,sz*z)
			prim(city,bp+Vector3.UP*0.36,Vector3(1.15,0.72,2.45),"d8ceb9")
			prim(city,bp+Vector3.UP*0.86,Vector3(0.95,0.48,2.15),"4e7a48")
			prim(city,bp+Vector3(0,1.12,sz*0.55),Vector3(0.62,0.46,0.68),"618c54",true)
			prim(city,bp+Vector3(0,1.10,-sz*0.55),Vector3(0.60,0.44,0.65),"56834c",true)
	# Cheerful striped Le Carrousel umbrellas along the south promenade (40th St edge).
	for idx in range(4):
		var cp:=Vector3(-12.5+idx*1.8,0.0,45.5+(idx%2)*2.6)
		prim(city,cp+Vector3.UP*1.15,Vector3(0.08,2.3,0.08),"384440")
		prim(city,cp+Vector3.UP*2.25,Vector3(2.1,0.52,2.1),["b53a3a","2c5685","d6a037","b53a3a"][idx],true)
		prim(city,cp+Vector3.UP*2.48,Vector3(0.65,0.22,0.65),"f0e7cf",true)
	Traffic.new().build(self)
	curbside.build(self)

func green_park():
	prim(field,Vector3(0,-0.35,0),Vector3(420,0.7,300),"91b474")
	for tree in Places.GreenPark.layout():
		prim(field,tree.base+Vector3.UP*3,Vector3(0.54,6.0,0.54),"725a42")
		for crown in tree.crowns:
			london_crowns.append(prim(field,crown,Places.GreenPark.CROWN_SIZE,["628343","88a650","487549"][tree.variant],true))
	var map = preload("res://city/places.gd").new(true)
	for tag in ["nw","chairs","rent","east","food","office","south"]:
		var pos := point(map.nodes[tag]+Vector2(1.8,-1.8))
		prim(field,pos+Vector3.UP*1.85,Vector3(0.09,3.7,0.09),"374841")
		prim(field,pos+Vector3.UP*3.8,Vector3(0.4,0.58,0.4),"light",true)
		var l:=OmniLight3D.new()
		field.add_child(l)
		l.position=pos+Vector3.UP*3.7
		l.light_color=Color("ffca8d")
		l.omni_range=13
		london_lamps.append(l)
	for line in map.PATHS:
		var names=line.split(" ")
		for i in range(1,names.size()):
			var u: Vector2=map.nodes[names[i-1]]
			var v: Vector2=map.nodes[names[i]]
			var path := prim(field,point((u+v)*0.5,0.01),Vector3(u.distance_to(v),0.03,2.6),"d4b98d")
			path.rotation.y=(v-u).angle()
	for i in range(14):
		var pos := point(map.deck_position(i))
		prim(field,pos+Vector3(0,0.42,0),Vector3(0.65,0.08,0.69),"519578")
		prim(field,pos+Vector3(0,0.73,-0.37),Vector3(0.65,0.76,0.095),"479171").rotation.x=-0.38
		for stripe in [-1,0,1]:
			prim(field,pos+Vector3(stripe*0.2,0.73,-0.32),Vector3(0.086,0.76,0.016),"e6e3c9").rotation.x=-0.38
		for side in [-1,1]:
			for direction in [-1,1]:
				prim(field,pos+Vector3(side*0.34,0.26,0),Vector3(0.055,0.7,0.06),"b78555").rotation.x=direction*0.73

func make_show():
	for i in range(5):
		var actor := Visitor.new()
		actor.configure(i+11)
		add_child(actor)
		actor.position=Vector3(i*2.4-4.8,1.10,-21.8)
		actor.rotation.y=PI
		performers.append(actor)
	prim(show,Vector3(0,0.59,-23),Vector3(17,1,6),"454137")
	for i in [-1,1]:
		prim(show,Vector3(i*8,4.5,-23),Vector3(0.26,8.9,0.26),"444b4b")
		prim(show,Vector3(i*8,3.4,-20),Vector3(1.14,3.85,1.04),"34373b")
	for i in range(15):
		prim(show,Vector3(i-7,8.8,-23),Vector3(0.36,0.25,0.32),"light")
	film=prim(screen,Vector3(0,5.49,-23),Vector3(14.6,6.5,0.21),"263b50")
	pane.emission_enabled=true
	pane.albedo_color=Color("263b57")
	pane.emission=Color("7e9ee1")
	film.material_override=pane
	prim(screen,Vector3(2.4,6.25,-22.81),Vector3(2.17,2.17,0.08),"light",true)
	for j in range(27):
		var h := 0.8+absf(sin(j*3.73))*2.1
		prim(screen,Vector3(-6.84+j*0.524,2.28+h/2,-22.78),Vector3(0.54,h,0.15),"17263a")

func arrange(d):
	second=d.site.london
	audience.arrange(d)
	# Keep the concert rig on the north edge. For movie night the front (+Z)
	# faces the library (+X), with the projector light on the audience side.
	var cinema: bool=d.activity=="film"
	for rig in [show,screen]:
		rig.rotation.y=PI/2 if cinema else 0.0
		rig.position=point(Places.SCREEN)-rig.basis.orthonormalized()*Vector3(0,0,STAGE_Z) if cinema else Vector3.ZERO
	wash.position=point(Places.SCREEN+Vector2(7,0),6) if cinema else Vector3(0,6,-16)
	previous_paid=-1
	lawn_rugs.clear()
	if second:
		for key in ["91b474","d4b98d","628343","88a650","487549"]:
			var tint:=Color(key)
			if key not in ["91b474","d4b98d"]: tint=tint.lerp(Color("cd893d"),d.date.gold)
			if d.rain:tint=tint.darkened(0.23)
			if d.snow:tint=tint.lerp(Color("dae4ef"),0.87)
			slots[key].albedo_color=tint
		for c in london_crowns: c.scale=Places.GreenPark.crown_size(d.date.leaves)
	street_canopy.visible=d.date.leaves>0.1
	street_leaves.albedo_color=Color.WHITE.lerp(Color("ffaf47"),d.date.gold)
	if d.snow:street_leaves.albedo_color=Color("d3dceb")
	street_leaves.albedo_color=street_leaves.albedo_color.darkened((1-d.date.leaves)*0.32)
	city.visible=not second
	field.visible=second
	for p in props.get_children():
		p.visible=false
		p.queue_free()
	for rug in d.rugs:
		var n:=Node3D.new()
		props.add_child(n)
		n.position=point(rug.center,0.081)
		n.rotation.y=rug.yaw
		var variant:int=rug.style%4
		var size:=Vector3(2.25+0.25*rug.size,0.015,1.88+0.16*rug.size)
		if variant==2:
			var rad:float=1.18+0.12*rug.size
			prim(n,Vector3.ZERO,Vector3(rad*2.0,0.016,rad*2.0),PICNIC_COLORS[rug.style],true)
			prim(n,Vector3(0,0.011,0),Vector3(rad*1.45,0.012,rad*1.45),"fff1cf",true)
			prim(n,Vector3(0.24,0.13,0.08),Vector3(0.42,0.24,0.28),"c99254")
			prim(n,Vector3(-0.22,0.07,-0.12),Vector3(0.10,0.14,0.10),"f5efe2",true)
			prim(n,Vector3(-0.08,0.07,-0.22),Vector3(0.10,0.14,0.10),"e6b85c",true)
		else:
			prim(n,Vector3.ZERO,size,PICNIC_COLORS[rug.style])
			if variant==0:
				for side in [-1,1]:
					prim(n,Vector3(side*(size.x*0.5-0.2),0.011,0),Vector3(0.085,0.012,size.z),"fff1cf")
				prim(n,Vector3(0.12,0.10,0),Vector3(0.47,0.18,0.33),"cf8c48")
				prim(n,Vector3(0.12,0.195,0),Vector3(0.48,0.034,0.34),"f6e1ba")
			elif variant==1:
				prim(n,Vector3(0,0.010,0),Vector3(size.x*0.86,0.011,size.z*0.84),"f6ecd6")
				prim(n,Vector3(0,0.014,0),Vector3(size.x*0.18,0.008,size.z*0.84),PICNIC_COLORS[(rug.style+2)%PICNIC_COLORS.size()])
				prim(n,Vector3(0,0.014,0),Vector3(size.x*0.86,0.008,size.z*0.18),PICNIC_COLORS[(rug.style+2)%PICNIC_COLORS.size()])
				prim(n,Vector3(-0.18,0.038,0.05),Vector3(0.36,0.052,0.28),"fff5de")
				prim(n,Vector3(0.22,0.14,0.06),Vector3(0.11,0.29,0.11),"345f7c",true)
			else:
				prim(n,Vector3(size.x*0.18,0.011,0),Vector3(size.x*0.44,0.012,size.z*0.96),"f4e6ca")
				prim(n,Vector3(-0.16,0.06,0.12),Vector3(0.24,0.09,0.24),"f7f1e3",true)
				prim(n,Vector3(0.16,0.06,-0.10),Vector3(0.22,0.09,0.22),"e8c468",true)
				prim(n,Vector3(0.02,0.035,-0.24),Vector3(0.34,0.04,0.24),"dce5ea")
		lawn_rugs.append(n)
	for i in range(12):
		var node: Node3D=chairs[i]
		node.visible=i<d.free and not second
		if i<d.free:
			node.position=point(d.seat_points[i],0.021)
			node.rotation.y=(i%4)*PI/2+PI/2 if d.policy.cluster else PI
			if second:
				prim(props,node.position+Vector3.UP*0.43,Vector3(1.35,0.12,0.63),"8d6446")
				prim(props,node.position+Vector3(0,0.77,-0.26),Vector3(1.35,0.61,0.08),"886447")
				for q in [-0.45,0.45]:
					prim(props,node.position+Vector3(q,0.23,0),Vector3(0.06,0.46,0.41),"343c39")
	curbside.kitchens.clear()
	for i in range(d.policy.vans):
		var p := point(d.site.cart(i))
		if not second:
			curbside.truck(self,i,p,curbside.serves_ice(i,d.date.leaves,d.snow))
			continue
		for side in [-1,1]:
			for end in [-1,1]:
				prim(props,p+Vector3(end*1.48,0.31,side*1.13),Vector3(0.6,0.6,0.24),"35413e",true)
		prim(props,p+Vector3.UP*1.42,Vector3(4.65,2.57,2.32),"f2dfb6")
		prim(props,p+Vector3(0,1.63,1.17),Vector3(3.35,1.24,0.05),"3b5148")
		for j in range(8):
			prim(props,p+Vector3(-1.61+j*0.46,2.21,1.55),Vector3(0.46,0.085,0.95),"c45639" if j%2 else "e6d5ae").rotation.x=0.19
	if d.policy.blocked or d.account.chapter==0:
		prim(props,point(d.site.nodes.chairs+Vector2(5.4,0),0.47),Vector3(0.25,0.95,5),"c5753b")
	var deck: bool = d.date.ice!="off"
	for key in mesh_nodes:
		var n: MeshInstance3D=mesh_nodes[key]
		if key.begins_with("Winter."): n.visible=deck
		if key.begins_with("stall"): n.visible=int(key.substr(5))<d.stalls
		if key=="Winter.Ice" or key=="Winter.Boards": n.visible=d.date.ice=="open"
		if key=="Summer.Lawn": n.visible=not deck
		if key=="Summer.Shade": n.visible=not deck
		if key=="Winter.Twigs": n.visible=d.date.leaves<0.8
		if key=="Summer.Crowns": n.visible=d.date.leaves>0.1
		var mat: ShaderMaterial=surfaces[key]
		mat.set_shader_parameter("gold",d.date.gold)
		mat.set_shader_parameter("snow",float(d.snow))
		mat.set_shader_parameter("wet",float(d.rain))
		mat.set_shader_parameter("foliage",d.date.leaves)
	if not second and d.snow:
		for j in range(28):
			var p:=Vector3(-49+3.7*cos(j*TAU/28),0.63,-0.6+3.7*sin(j*TAU/28))
			prim(props,p,Vector3(0.78,0.65+0.51*sin(j),0.81),"b7d9dd",true)
	if d.restore:
		for i in range(15):
			prim(props,Vector3(-39+i*5.8,0.43,27),Vector3(4.6,0.78,0.16),"b29167")
	for i in range(cars.size()):
		cars[i].visible=not second

func look(target: Vector2,span: float,elevation := 38.0,azimuth := -113.0,aim_height:=0.0):
	focused=target
	width=span
	tilt=elevation
	yaw=deg_to_rad(azimuth)
	focal_height=aim_height
	var center := point(target,maxf(aim_height,clampf(span*0.027,0.9,4)))
	var dist := span*1.76
	var el := deg_to_rad(tilt)
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	# Wider phones reveal more of the park without cropping the north and south walks.
	var size := get_viewport().get_visible_rect().size
	var span_factor := maxf(1.0,size.aspect()/(16.0/9.0))
	camera.fov=rad_to_deg(2*atan(0.5*span_factor/1.76))
	# Keep the 5.8 cm separation between paving and grass resolvable at overview distance.
	camera.near=clampf(dist*0.025,0.2,8.0)
	camera.far=1300
	camera.position=center+Vector3(cos(yaw)*cos(el),sin(el),-sin(yaw)*cos(el))*dist
	camera.look_at(center)
	sun.directional_shadow_max_distance=dist+width
	var eye:=Vector2(cos(yaw),sin(yaw))
	surfaces.sky.set_shader_parameter("eye",eye)
	surfaces.sky.set_shader_parameter("focus",target)
	surfaces.sky.set_shader_parameter("slope",tan(el))
	surfaces.sky.set_shader_parameter("span",span)
	for key in ["Summer.Crowns","Winter.Twigs","Trunks"]:
		surfaces[key].set_shader_parameter("near_span",span if span<42 else 0.0)
		surfaces[key].set_shader_parameter("camera_eye",camera.position)
		surfaces[key].set_shader_parameter("trunk",key=="Trunks")
	for key in ["Trunks","Library","LibraryRelief"]:
		var street_view:=absf(target.y)>69 and span<35
		var occluded:=street_view if key=="Trunks" else span<35
		if key.begins_with("Library"):
			occluded=target.x<80 and eye.x>0.4 and absf(target.y+(88-target.x)*eye.y/eye.x)<65 and (88-target.x-span*0.38)*tan(el)<38
			if absf(target.y)>68.0 or target.x>184.0:
				# Test the segment from the pavement to the camera at roof height.
				var footprint:=AABB(Vector3(86,-1,-60),Vector3(93,33,120))
				occluded=footprint.intersects_segment(center,camera.position)!=null
		var mode:=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if occluded else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if key=="Library" and mesh_nodes[key].cast_shadow!=mode:
			for part in library_trim:part.cast_shadow=mode
		mesh_nodes[key].cast_shadow=mode

func draw_day(d,m: float):
	var solar:=Places.Comfort.solar_position(d.site.sunlight(d.date),m)
	var known:=solar.is_finite()
	var elevation:=solar.x if known else 12.0
	var bearing:=solar.y if known else 0.0
	var el := deg_to_rad(maxf(4,elevation))
	var day := smoothstep(-7,12,elevation)
	var dusk := 1.0-day
	sun.look_at(-Vector3(cos(bearing)*cos(el),sin(el),-sin(bearing)*cos(el)))
	sun.visible=known and day>0.002
	sun.light_energy=(0.32 if d.rain or d.snow else 0.96)*day
	sun.light_color=Color("ffb579").lerp(Color("fff2db"),smoothstep(1,32,elevation))
	env.background_color=Color("172438").lerp(Color("ebdfcc"),day)
	env.ambient_light_color=Color("989ed7").lerp(Color("d1e4fc"),day)
	env.ambient_light_energy=0.46-0.09*day
	lamp.emission_energy_multiplier=0.09+dusk*3.1
	for l in london_lamps:
		l.visible=second and dusk>0.02
		l.light_energy=dusk*5
	for l in markers:
		l.visible=dusk>0.02 and not second
		l.light_energy=dusk*4
	for key in ["sky","Library","LibraryRelief"]: surfaces[key].set_shader_parameter("dusk",dusk)
	var phase: int = d.phase(int(m))
	for i in range(lawn_rugs.size()):
		var rug:Dictionary=d.rugs[i]
		lawn_rugs[i].visible=m>=rug.start and m<rug.end
	if not second:
		previous_paid=d.paid_seats(int(m))
		for i in range(d.free):
			if i>=d.free-previous_paid:
				chairs[i].position=point(d.position("cafe",5+i-(d.free-previous_paid)),0.83)
				chairs[i].rotation.y=PI
			else:
				var pose:=Day.Chairs.pose(d,i,m)
				chairs[i].position=point(pose.point,0.021)
				chairs[i].rotation.y=pose.yaw
	show.visible=phase>0 and d.activity not in ["yoga","music"]
	show.scale.y=clampf((m-d.session[0])/125,0.05,1.0)*clampf((d.session[4]-m)/55,0.05,1.0) if show.visible else 1.0
	screen.visible=phase in [2,3,4] and d.activity=="film"
	pane.emission_energy_multiplier=1.8 if phase==3 else 0.1
	wash.visible=phase==3 and d.activity in ["stage","film"]
	wash.light_energy=3.1
	var slot:=-1
	if d.cinema and tracking>=0 and tracking<d.people.size():
		var selected:=Day.sample(d.people[tracking],m)
		if selected.get("action")=="film":slot=selected.slot
	audience.sample(m,slot,dusk)
	for artist in performers:
		artist.visible=phase==3 and d.activity=="stage"
		if artist.visible: artist.pose([0,0,0,0,0,0,m*0.9,0.28],m,false)
	if not second:
		Traffic.move(cars,m)
		curbside.animate(d,m)
	agents(d,m)

func dot(p: Vector3,scale3: Vector3,color: Color):
	var mm: MultiMesh = crowd.multimesh
	mm.set_instance_transform(draw_count,Transform3D(Basis.IDENTITY.scaled(scale3),p))
	mm.set_instance_color(draw_count,color)
	draw_count+=1

func agents(d,m: float):
	draw_count=0
	var players:=0
	for stay in d.reservations.get("sport",[]):
		if stay.slot<2 and stay.start<=m and m<stay.end: players+=1
	ball.visible=players==2
	var rally:=fposmod(m*1.6,2.0)
	var flight:=1.0-absf(1.0-rally)
	if ball.visible:
		var dx:=lerpf(-1.51,1.51,flight)
		var arc:=fposmod(rally,1.0)
		var u:=arc/0.74 if arc<0.74 else (arc-0.74)/0.26
		var height:=lerpf(1.07,0.81,u)+0.72*u*(1.0-u) if arc<0.74 else lerpf(0.81,1.07,u)+0.16*u*(1.0-u)
		ball.position=point(Places.PING+Vector2(dx,dx*0.17),height)
	var used := 0
	var indices:Array=d.visible_trips[clampi(int(m)/10,0,d.visible_trips.size()-1)]
	if tracking>=0 and tracking<d.people.size():
		indices=indices.duplicate()
		indices.erase(tracking)
		indices.push_front(tracking)
	for visitor_index in indices:
		var a:Dictionary=d.people[visitor_index]
		if m<a.at or m>=a.time:continue
		# The seated pass uses the same reservations as the timeline.
		if visitor_index!=tracking and a.get("audience",false) and m>=a.traces[1].start and m<a.traces[1].end:continue
		var pose:=Day.sample(a,m)
		if pose.is_empty():continue
		var xy:Vector2=pose.p
		var action:String=pose.action
		if action=="film" and visitor_index!=tracking:continue
		var pos := point(xy,0.028)
		if not second:
			if absf(xy.y)<24 and xy.x>54 and xy.x<85: pos.y=0.83
			if absf(xy.y)<27 and absf(xy.x)<42: pos.y=0.08
			if action=="skate": pos.y=0.18
		var sit: bool=action in ["chairs","rent","grove","edge"] or (action=="cafe" and pose.slot>=5)
		var grounded: bool=action in ["film","lawn","yoga"]
		var angle: float = pose.angle-PI/2
		if sit and action not in ["grove","edge"]: angle=chairs[pose.slot].rotation.y if action=="chairs" and not second else PI
		if action=="film": angle=(Places.SCREEN-xy).angle()-PI/2
		if action=="stage": angle=0
		if action=="food": angle=PI if a.role==6 else 0.0
		if action=="sport": angle=(Places.PING-xy).angle()-PI/2
		var color := Color(PALETTE[a.role])
		if a.role==0:color=OFFICE_SHIRTS[hash(a.id)%OFFICE_SHIRTS.size()]
		elif a.role<6:color=Color(SHIRTS[(a.id*17+a.role)%SHIRTS.size()])
		var h := 0.46 if grounded else (0.66 if sit else 1.05)
		if width<42 and used<close_limit and focused.distance_to(xy)<width*0.6:
			if used==walkers.size():
				var visitor := Visitor.new()
				visitor.configure(used)
				add_child(visitor)
				walkers.append(visitor)
			var actor=walkers[used]
			used+=1
			actor.visible=true
			actor.position=pos
			actor.rotation.y=angle
			actor.coat=color
			for key in ["torso","sleeveLeft","sleeveRight"]:
				if actor.pieces.has(key): actor.pieces[key].material_override.albedo_color=color
			var seated:float=pose.get("settle",1.0) if sit or grounded else 0.0
			var moving:float=1.0-seated if action=="chairs" and not second else 0.0
			var meal:bool=(action in ["chairs","grove","edge"] and a.role==0) or (action=="lawn" and m<850 and a.id%3==0)
			actor.pose([0,0,0,0,seated,moving,m*4+a.id*0.37,float(action=="walk")],m+a.id*0.41,meal,false,0.0,grounded)
			for key in ["wafer","scoop"]:
				if actor.pieces.has(key):actor.pieces[key].visible=false
			if action=="food" and not second and d.policy.vans>0:
				var index:int=pose.slot%d.policy.vans
				curbside.counter_pose(actor,a.role==6,curbside.serves_ice(index,d.date.leaves,d.snow),pose.t,m)
			if grounded:
				for side in ["L","R"]:
					actor.pieces[side].scale=Vector3(1.85,1.0,1.65)
					actor.pieces[side].position=Vector3(0,0.028,-0.09)
			else:
				for side in ["L","R"]:actor.pieces[side].scale=Vector3.ONE
			if action=="sport" and pose.slot<2:
				if ball.visible: actor.paddle(m,1.0-smoothstep(0.0,0.28,absf(flight-pose.slot)))
				else: actor.invite(m)
		else:
			var front:=Vector3(-sin(angle),0,-cos(angle))
			var across:=Vector3(cos(angle),0,-sin(angle))
			var sway:=sin(a.id*0.92+m*0.5)*0.06 if grounded else 0.0
			dot(pos+Vector3.UP*h,Vector3(0.46,0.68,0.39),color)
			var head:=pos+Vector3.UP*(h+0.47)+across*sway
			dot(head,Vector3.ONE*0.31,Color("c78c66"))
			dot(head+Vector3.UP*0.095-front*0.045,Vector3(0.34,0.19,0.32),Color("49352d"))
			for side in [-1,1]:
				var step: float = 0.15*side*sin(m*34+a.id) if action=="walk" else (0.29 if grounded or sit else 0.0)
				var knee: Vector3=pos+across*(0.105*side)+front*step
				dot(knee+Vector3.UP*h*0.37,Vector3(0.17,h*0.8,0.18),Color("354555"))
				if grounded:
					dot(knee+front*0.19+Vector3.UP*0.11,Vector3(0.21,0.15,0.26),Color("354555"))
					dot(pos+across*side*0.24+front*0.07+Vector3.UP*0.44,Vector3(0.13,0.42,0.16),color)
	for i in range(used,walkers.size()): walkers[i].visible=false
	if not second:preload("res://city/street_detail.gd").street_life(self,m)
	crowd.multimesh.visible_instance_count=draw_count
