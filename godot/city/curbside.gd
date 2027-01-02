extends "res://city/box_batch.gd"
# The service window faces the existing queue (+Z). Keep each body inside a 5.5 m pitch.
const PAD=0.01
const BIKE_Z=84.25
const ROAD=-0.56
const ROUTE=262.0
const OFFSETS=[0.0,5.7,49.0,128.0,152.0,222.0]
var riders:=[]
var kitchens:=[]

static func serves_ice(index:int,leaves:float,snow:bool)->bool:
	return index==0 and leaves>0.68 and not snow

func truck(park,index:int,p:Vector3,ice:bool):
	var root:=Node3D.new()
	root.position=p+Vector3.UP*PAD
	park.props.add_child(root)
	kitchens.append(root)
	var cream:="fff1d3" if ice else "f0b248"
	var paintwork:="489ea3" if ice else "9b3831"
	var stripe:="f48586" if ice else "2b5352"
	# Step van with a separate cab, sliding glass, bumper and mirrors.
	block(0,0.52,0,5.13,0.31,2.11,"35393c")
	block(-0.68,1.68,0,3.89,2.32,2.23,cream)
	block(-0.68,0.77,0,3.92,0.61,2.26,paintwork)
	block(-0.68,1.18,0,3.94,0.12,2.27,stripe)
	block(1.89,0.92,0,1.28,1.01,2.14,paintwork)
	block(1.86,1.92,0,1.18,1.03,2.06,"304854")
	block(1.83,2.55,0,1.31,0.34,2.16,cream)
	block(2.54,0.93,0,0.08,0.46,1.09,"364147")
	block(2.56,0.45,0,0.12,0.17,2.19,"c3c9c9")
	for side in [-1,1]:
		block(2.55,1.08,side*0.84,0.08,0.24,0.32,"ffedbb")
		block(2.32,1.91,side*1.05,0.10,1.1,0.07,cream)
		block(2.38,1.56,side*1.18,0.08,0.09,0.38,"303740")
		block(2.38,1.72,side*1.32,0.12,0.31,0.09,"36414a")
		for axle in [-1.76,1.72]:
			for hub in [false,true]:
				var wheel:=CylinderMesh.new()
				wheel.radial_segments=12
				wheel.height=0.27 if hub else 0.24
				wheel.top_radius=0.18 if hub else 0.39
				wheel.bottom_radius=wheel.top_radius
				var part:MeshInstance3D=park.prim(root,Vector3(axle,0.39,side*1.06),Vector3.ONE,"b7b9ac" if hub else "23282c")
				part.mesh=wheel
				part.rotation.x=PI/2
	block(-0.68,2.88,0,4.02,0.15,2.32,"fff6dd")
	block(-1.68,3.05,0,1.05,0.26,0.83,"b7bec0")
	for j in 5:block(-2.08+j*0.2,3.19,0,0.09,0.035,0.65,"68727b")
	block(-0.15,1.84,1.13,2.48,1.24,0.07,"293d40")
	block(-0.15,1.14,1.31,2.64,0.12,0.44,"cbc7b0")
	block(-1.95,1.87,1.15,0.87,1.16,0.08,"264043")
	for j in 5:
		block(-2.0,2.23-j*0.18,1.20,0.55-0.06*(j%3),0.055,0.04,cream if j==0 else "ecdbc1")
		block(0.29+j*0.14,1.32,1.34,0.097,0.24,0.1,["b9512c","f9b745","eee8cb"][j%3])
	for j in 12:
		var hue:=stripe if j%2==0 else "ffeed0"
		block(-2.46+j*0.31,2.5,1.66,0.31,0.095,1.14,hue)
		parts[-1].basis=parts[-1].basis.rotated(Vector3.RIGHT,0.21)
		block(-2.46+j*0.31,2.29,2.2,0.31,0.23,0.07,hue)
	park.prim(root,Vector3(-0.16,2.35,1.39),Vector3(2.21,0.055,0.1),"light")
	if ice:
		var cone:=CylinderMesh.new()
		cone.top_radius=0.29
		cone.bottom_radius=0.045
		cone.height=0.67
		cone.radial_segments=10
		var sign_post:MeshInstance3D=park.prim(root,Vector3(0.46,3.26,0.61),Vector3.ONE,"d89a54")
		sign_post.mesh=cone
		for j in 3:
			park.prim(root,Vector3(0.46+0.04*sin(j*4.0),3.65+j*0.2,0.61),Vector3(0.74-j*0.18,0.39,0.7-j*0.17),"fcaaa3" if j==1 else "fff2d5",true)
	else:
		block(0.08,3.09,-0.26,1.22,0.32,0.96,"acb5b3")
		block(0.08,3.31,-0.26,1.38,0.12,1.09,"596871")
		block(-0.18,1.65,1.18,2.26,0.065,0.11,"c4af8e")
	root.add_child(finish(boxes()))

static func bike_x(i:int,m:float)->float:
	if i<0 or i>=OFFSETS.size() or not is_finite(m):return INF
	return -78.0+fposmod((m-736.0)*14.0+37.0+float(OFFSETS[i]),ROUTE)

static func bar(a:Vector3,b:Vector3,w:float)->Transform3D:
	var v:=b-a
	return Transform3D(Basis(Quaternion(Vector3.UP,v.normalized()))*Basis.from_scale(Vector3(w,v.length(),w)),(a+b)*0.5)

func tube(a:Vector3,b:Vector3,w:float,hue:String):
	parts.append(bar(a,b,w))
	paint.append(Color(hue).srgb_to_linear())

func build(park):
	var rim:=TorusMesh.new()
	rim.inner_radius=0.283
	rim.outer_radius=0.342
	rim.rings=20
	rim.ring_segments=6
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("202a31")
	rim.material=mat
	var mesh:=boxes()
	for i in OFFSETS.size():
		var bike:=Node3D.new()
		park.city.add_child(bike)
		var jacket:String=["ca5435","38749d","426357","563954","dca034","305575"][i]
		for x in [-0.56,0.56]:
			var wheel:=MeshInstance3D.new()
			bike.add_child(wheel)
			wheel.mesh=rim
			wheel.rotation.x=PI/2
			wheel.position=Vector3(x,0.342,0)
		var frame:="297dbc" if i%2 else "d99c3e"
		var crank:=Vector3(0,0.36,0)
		var saddle:=Vector3(-0.18,0.94,0)
		var grip:=Vector3(0.4,1.02,0)
		for a in [saddle,crank]:
			tube(a,Vector3(-0.56,0.342,0),0.055,frame)
			tube(a,Vector3(0.43,0.84,0),0.06,frame)
		tube(crank,saddle,0.055,frame)
		tube(grip,Vector3(0.56,0.342,0),0.055,"43545b")
		block(0.4,1.02,0,0.065,0.065,0.52,"263a41")
		block(-0.18,0.94,0,0.26,0.09,0.18,"223239")
		if i%2:block(0.54,0.87,0,0.32,0.21,0.37,"304955")
		tube(saddle,Vector3(0.08,1.39,0),0.29,jacket)
		for side in [-1,1]:
			tube(Vector3(0.06,1.36,side*0.15),Vector3(0.40,1.04,side*0.20),0.091,jacket)
		park.prim(bike,Vector3(0.16,1.53,0),Vector3.ONE*0.28,"bf885e",true)
		park.prim(bike,Vector3(0.16,1.64,0),Vector3(0.37,0.18,0.32),"f2e9cd" if i%2 else "2e3945",true)
		var first:=parts.size()
		for j in 6:block(0,0,0,1,1,1,"243849" if j%3!=2 else "efe2c8")
		var body:=finish(mesh)
		bike.add_child(body)
		riders.append([bike,body.multimesh,first])

func animate(d,m:float):
	for van in kitchens:van.visible=m>=540 and m<1200
	for i in riders.size():
		var bike:Node3D=riders[i][0]
		bike.visible=not d.snow and m>=390 and m<1260 and (not d.rain or i%3==0)
		if not bike.visible:continue
		bike.position=Vector3(bike_x(i,m),ROAD,BIKE_Z+sin(i*3.6)*0.2)
		var mm:MultiMesh=riders[i][1]
		var j:int=riders[i][2]
		var a:=bike.position.x*TAU/6.2
		for side in [-1,1]:
			var foot:=Vector3(0.154*cos(a)*side,0.36+0.154*sin(a)*side,side*0.13)
			var hip:=Vector3(-0.18,0.97,side*0.12)
			var v:=foot-hip
			var knee:Vector3=(hip+foot)*0.5+Vector3(-v.y,v.x,0).normalized()*sqrt(maxf(0,0.44*0.44-v.length_squared()*0.25))
			mm.set_instance_transform(j,bar(hip,knee,0.14))
			mm.set_instance_transform(j+1,bar(knee,foot,0.109))
			mm.set_instance_transform(j+2,Transform3D(Basis.from_scale(Vector3(0.22,0.08,0.11)),foot))
			j+=3

# The existing food reservation controls who collects an order and when.
static func counter_pose(actor,server:bool,ice:bool,t:float,minute:float):
	var reach:=smoothstep(0.41,0.64,t)*(1.0-smoothstep(0.71,0.9,t))
	if server:reach=0.5+0.48*sin(minute*4.2+actor.phase)
	var shoulder:=Vector3(0.16,1.30,-0.04)
	var elbow:=Vector3(0.22,1.0+reach*0.14,-0.14-0.19*reach)
	var hand:=Vector3(0.15,1.08+reach*0.16,-0.32-0.30*reach)
	actor.limb("sleeveRight",shoulder,elbow,0.139,actor.coat)
	actor.limb("hemRight",shoulder.lerp(elbow,0.79),elbow,0.135,actor.coat.lightened(0.15))
	actor.limb("armRight",elbow,hand,0.086,actor.skin)
	actor.pieces.handRight.position=hand
	if server or t<0.64:return
	if ice:
		actor.oval("wafer",hand+Vector3.UP*0.05,Vector3(0.088,0.17,0.088),Color("d5a669"))
		actor.oval("scoop",hand+Vector3.UP*0.156,Vector3.ONE*0.134,Color("ffc3aa"))
		actor.pieces.wafer.visible=true
		actor.pieces.scoop.visible=true
	else:
		actor.pieces.box.position=hand+Vector3.UP*0.08
		actor.pieces.box.visible=true
