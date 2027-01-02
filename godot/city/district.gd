extends RefCounted
# Coordinates in this file are metres, east / north. Each parcel keeps its survey
# footprint and roof level. Intermediate profiles and facades reflect street-level reference audit.
const RADIATOR="2570"
const GRACE="53917"
const ONE_BRYANT="1213537"
const FIVE_HUNDRED_5TH="709316"
const TWO_BP="151046"
const THREE_BP="16489"
const FOUR_BP="39782"
const FIVE_BP="632349"
const SEVEN_BP="1260324"
const THE_BRYANT="1284739"
const FIVE_05_5TH="760486"
const BRICK_SW="306003"
const COGNAC_5TH="99817"
const STONE=["b3997e","c2ac97","cebfa8","bda68e","a9988d","c0b5a7"]
var anchors:=PackedVector2Array()
var styles:=PackedVector2Array()
var points:=PackedVector3Array()
var colors:=PackedColorArray()
var ids:=PackedInt32Array()
var matched:=0
var extent:Rect2
var height:float
var style:int
var tone:Color
var parcel_id:String

func vertex(p:Array,z:float,roof:=false):
	var at:=Vector2(p[0],p[1])
	var center:=extent.get_center()
	if style==3:
		# W. R. Grace Building: swept concave south elevation on 42nd Street.
		var depth:=1.0-smoothstep(extent.position.y,extent.end.y,at.y)
		at.y+=depth*16.0*(1.0-pow(maxf(0,1.0-z/48.0),3))
	elif style==4:
		# American Radiator Building: gothic stepped upper setbacks.
		var taper:=0.0
		for cornice in [65.0,74.0,84.0,90.0,95.0]:
			taper+=0.094*smoothstep(cornice,cornice+1.0,z)
		at=center+(at-center)*(1.0-taper)
	elif style==5:
		# One Bryant Park: faceted tapering crystal tower.
		at=center+(at-center)*(1.0-0.19*smoothstep(28,130,z))
		at.x+=8*smoothstep(100,height,z)
	elif parcel_id==FIVE_HUNDRED_5TH:
		# 500 Fifth Avenue: classic Art Deco wedding-cake stepped setbacks.
		var step:=0.0
		for lvl in [72.0,118.0,162.0,194.0]:
			step+=0.145*smoothstep(lvl,lvl+2.0,z)
		var shift:=Vector2(center.x+extent.size.x*0.18,center.y)
		at=shift+(at-shift)*(1.0-step)
	elif parcel_id==FIVE_BP:
		# 5 Bryant Park (1065 6th Ave): modernist stepped ziggurat setbacks.
		var step:=0.0
		for lvl in [48.0,76.0,102.0]:
			step+=0.14*smoothstep(lvl,lvl+1.8,z)
		at=center+(at-center)*(1.0-step)
	ids.append(points.size())
	points.append(Vector3(at.x,z,-at.y))
	anchors.append(center)
	styles.append(Vector2(height,style))
	colors.append(tone.lightened(0.10) if roof else tone)

func tower(b:Array,blocks:Dictionary):
	height=b[0]
	var first:Array=b[1][0][0]
	var key:="%.3f,%.3f,%.2f"%[first[0],first[1],height]
	var record:Array=blocks.get(key,["",0])
	parcel_id=record[0]
	if parcel_id!="":matched+=1
	extent=Rect2(Vector2(first[0],first[1]),Vector2.ZERO)
	for pt in b[1][0]:extent=extent.expand(Vector2(pt[0],pt[1]))
	style=0
	if record[1]>=1950:style=1
	if record[1]>=1980:style=2
	var levels:=[-0.61,height]
	tone=Color([STONE[int(height*3)%STONE.size()],"a1adaf","849fa6"][style])
	match parcel_id:
		GRACE:
			style=3
			levels=[-0.61,5,10,16,23,31,40,49,height]
			tone=Color("eceae2")
		RADIATOR:
			style=4
			levels=[-0.61,65,66,74,75,84,85,90,91,95,96,height]
			tone=Color("352f2c")
		ONE_BRYANT:
			style=5
			levels=[-0.61,30,90,135,190,height]
			tone=Color("88a9b4")
		FIVE_HUNDRED_5TH:
			style=7
			levels=[-0.61,14,72,74,118,120,162,164,194,196,height]
			tone=Color("dfd6c3")
		TWO_BP:
			style=8
			tone=Color("7fa4b3")
		THREE_BP:
			style=8
			tone=Color("6b9daa")
		FIVE_05_5TH:
			style=8
			tone=Color("6996a4")
		FIVE_BP:
			style=1
			levels=[-0.61,48,50,76,78,102,104,height]
			tone=Color("d7d9d8")
		SEVEN_BP:
			preload("res://city/seven_bryant.gd").build(self)
			return
		THE_BRYANT:
			style=9
			tone=Color("e2e0d8")
		FOUR_BP:
			style=10
			tone=Color("826c58")
		BRICK_SW:
			style=0
			tone=Color("a36d5b")
		COGNAC_5TH:
			style=0
			tone=Color("99948b")
	for loop in b[1]:
		for i in range(loop.size()):
			var a:Array=loop[i]
			var q:Array=loop[(i+1)%loop.size()]
			for j in range(1,levels.size()):
				var low:float=levels[j-1]
				var high:float=levels[j]
				vertex(a,low);vertex(a,high);vertex(q,high)
				vertex(a,low);vertex(q,high);vertex(q,low)
	for tri in b[2]:
		for p in tri:vertex(p,height,true)
	if parcel_id==RADIATOR:
		var c:=extent.get_center()
		# Gilded Gothic crown baked into skyline mesh so it fades cleanly with the tower.
		box(c,height,2.8,8.6,14.2,"2f2926")
		box(c,height+2.8,0.45,9.0,14.6,"d49c3b")
		box(c,height+3.25,3.0,5.6,8.8,"2b2523")
		box(c,height+6.25,0.45,5.9,9.1,"e2ad47")
		box(c,height+6.7,2.5,3.0,4.2,"d99f3a")
		box(c,height+9.2,1.5,1.1,1.1,"f7d47c")
		for sx in [-3.9,3.9]:
			for sy in [-6.5,6.5]:
				box(c+Vector2(sx,sy),height+2.4,3.1,0.85,0.85,"d49c3b")
				box(c+Vector2(sx,sy),height+5.5,1.2,0.45,0.45,"efc063")
	elif parcel_id==ONE_BRYANT:
		var c:=extent.get_center()+Vector2(8.0,0.0)
		box(c,height,12.0,7.2,7.2,"a9bec4")
		box(c,height+12.0,28.0,2.8,2.8,"cdd9dc")
		box(c,height+40.0,44.0,1.15,1.15,"e4ecef")
		box(c,height+84.0,12.0,0.45,0.45,"f7efd2")
	frontage()

# Baked into the parcel mesh so street relief, glass and roof cut away together.
func frontage():
	match parcel_id:
		THREE_BP,FOUR_BP:
			var three:=parcel_id==THREE_BP
			var x:=extent.end.x
			var y:=extent.position.y
			var length:=extent.size.y
			var bays:=11 if three else 6
			var step:=length/bays
			var stone:="ddd9cd" if three else "9b8975"
			for j in range(bays+1):
				var at:=Vector2(x+0.14,y+j*step)
				box(at,-0.39,9.48,0.69,0.59,stone)
				box(at,0,0.42,0.78,0.75,"83796b")
				if j==bays:continue
				box(at+Vector2(0.08,step*0.5),0,8.55,0.16,0.095,"384847")
				if j%3==1:
					box(at+Vector2(0.95,step*0.5),3.26,0.23,2.3,step-0.14,"364143")
					box(at+Vector2(1.9,step*0.5),3.19,0.08,0.18,step-0.2,"ffdfa1")
			for z in [4.23,8.73]:
				box(Vector2(x+0.25,y+length/2),z,0.46,0.86,length+0.45,stone)
			if three:
				for j in 12:
					var a:=TAU*j/12
					box(Vector2(x+0.72,y+2.64+1.21*cos(a)),5.94+1.21*sin(a),0.16,0.16,0.16,"efe4c3")
				box(Vector2(x+0.72,y+2.64),6,0.09,0.15,0.98,"efe4c3")
				box(Vector2(x+0.72,y+2.17),6,0.73,0.15,0.09,"efe4c3")
		TWO_BP,FIVE_HUNDRED_5TH:
			var y:=extent.position.y-0.16
			var count:=12 if parcel_id==TWO_BP else 10
			for j in count:
				var x:=extent.position.x+(j+0.5)*extent.size.x/count
				box(Vector2(x,y),-0.39,8.9,0.46,0.49,"dcd7c7" if count==12 else "42564f")
			box(Vector2(extent.get_center().x,y-0.6),4.25,0.26,extent.size.x-0.25,1.86,"687574" if count==12 else "345048")
		THE_BRYANT:
			for j in 9:
				var x:=96.08+j*3.92
				box(Vector2(x,-87.99),-0.39,7.25,0.64,0.61,"d5cbbb")
			box(Vector2(111.8,-87.94),6.68,0.54,31.74,0.85,"eee6cf")
			for j in [0,1,2,5,6,7]:
				var at:=Vector2(98.03+j*3.92,-87.6)
				box(at,3.35,0.16,3.29,1.43,"ede5d5")
				box(at+Vector2(0,0.71),3.10,0.32,3.30,0.095,"dad1bd")
		RADIATOR,"531213","211097","843549","559323","364011","172687":
			var mid:=extent.get_center().x
			var y:=extent.end.y
			var width:=extent.size.x
			var shade:="1f3538" if parcel_id in [RADIATOR,"531213","843549"] else "843d32"
			box(Vector2(mid,y+0.12),5.16,0.35,width,0.76,"978976")
			for j in [-1,0,1]:
				var at:=Vector2(mid+j*width*0.31,y+0.63)
				box(at,3.23,0.22,width*0.28,1.54,shade)
				box(at+Vector2(0,0.74),2.93,0.31,width*0.28,0.10,shade)
				box(at+Vector2(0,0.8),2.97,0.055,width*0.28,0.04,"dfbd82")

func box(center_xy:Vector2,base_z:float,dh:float,sx:float,sy:float,hex:String):
	var hx:=sx*0.5
	var hy:=sy*0.5
	prism([center_xy+Vector2(-hx,-hy),center_xy+Vector2(hx,-hy),
		center_xy+Vector2(hx,hy),center_xy+Vector2(-hx,hy)],base_z,dh,hex)

func prism(ring:Array,base_z:float,dh:float,hex:String):
	var anchor:=extent.get_center()
	var col:=Color(hex)
	var top:=base_z+dh
	var push:=func(pt:Vector2,z:float,tint:Color):
		ids.append(points.size())
		points.append(Vector3(pt.x,z,-pt.y))
		anchors.append(anchor)
		styles.append(Vector2(height,6))
		colors.append(tint)
	for i in ring.size():
		var a:Vector2=ring[i]
		var q:Vector2=ring[(i+1)%ring.size()]
		push.call(a,base_z,col);push.call(a,top,col);push.call(q,top,col)
		push.call(a,base_z,col);push.call(q,top,col);push.call(q,base_z,col)
	var cap:=col.lightened(0.12)
	for j in range(1,ring.size()-1):
		push.call(ring[0],top,cap);push.call(ring[j],top,cap);push.call(ring[j+1],top,cap)
		push.call(ring[0],base_z,col);push.call(ring[j+1],base_z,col);push.call(ring[j],base_z,col)

func build(park,data:Dictionary):
	var street:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/streets.json"))
	for b in data.buildings:tower(b,street.blocks)
	park.layer("sky",points,colors,ids,anchors,styles)
	park.parcel_count=matched
	# Independent full-height shadow caster. Cutaway affects only the camera pass.
	var skyline:MeshInstance3D=park.mesh_nodes.sky
	skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow:=MeshInstance3D.new()
	shadow.mesh=skyline.mesh
	var opaque:=StandardMaterial3D.new()
	opaque.cull_mode=BaseMaterial3D.CULL_DISABLED
	shadow.material_override=opaque
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	park.city.add_child(shadow)
	park.prim(park.city,Vector3(0,-1.27,0),Vector3(950,0.10,850),"96938a")
	grove(park,street.trees)
	forecourt(park)
	avenues(park)
	for pos in street.bus:
		var p:=Vector3(pos[0],0,-pos[1])
		var base:=0.0 if absf(p.z)<68.8 and p.x>-82.7 and p.x<199.4 else -0.39
		park.prim(park.city,p+Vector3.UP*(1.55+base),Vector3(0.11,3.1,0.11),"314044")
		park.prim(park.city,p+Vector3.UP*(2.82+base),Vector3(0.52,0.52,0.52),"33749e",true)
		park.prim(park.city,p+Vector3.UP*(2.16+base),Vector3(0.47,0.65,0.09),"f2e9d7")
	for pos in street.stairs:
		var p:=Vector3(pos[0],0,-pos[1])
		if absf(p.z)>125 or p.x>245 or p.x< -138:continue
		var base:=0.0 if absf(p.z)<68.8 and p.x>-82.7 and p.x<199.4 else -0.39
		for s in [-1,1]:
			park.prim(park.city,p+Vector3(0,0.47+base,s*0.88),Vector3(3.6,0.92,0.12),"295449")
			park.prim(park.city,p+Vector3(1.72,1.38+base,s*0.88),Vector3(0.12,1.12,0.12),"244738")
			park.prim(park.city,p+Vector3(1.72,2.04+base,s*0.88),Vector3.ONE*0.45,"58ab6d",true)

static func grove(park,trees:Array):
	# Keep the mapped sidewalk trees separate from the original park tree layer.
	for upper in [false,true]:
		var node:=MultiMeshInstance3D.new()
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		var shape:=SphereMesh.new()
		shape.radial_segments=8
		shape.rings=4
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		shape.material=mat
		batch.mesh=shape
		batch.instance_count=trees.size()*(2 if upper else 1)
		node.multimesh=batch
		park.city.add_child(node)
		if upper:
			park.street_leaves=mat
			park.street_canopy=node
		for i in trees.size():
			var x:float=trees[i][0]
			var y:float=trees[i][1]
			var base:=Vector3(x,0 if absf(y)<69 and x>-82.7 and x<199.4 else -0.39,-y)
			var size:=0.8+absf(sin(i*4.66))*0.42
			if not upper:
				batch.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(0.28,4.7*size,0.28)),base+Vector3.UP*2.34*size))
				batch.set_instance_color(i,Color("5c5248").srgb_to_linear())
			else:
				for j in range(2):
					var t:=Vector3(0.78*j,4.73-j*0.87,0.38*j)*size
					batch.set_instance_transform(i*2+j,Transform3D(Basis.IDENTITY.scaled(Vector3(3.7,4.0,3.65)*size*(1-0.26*j)),base+t))
					batch.set_instance_color(i*2+j,Color("72924e").lerp(Color("aec375"),0.5+0.43*sin(i*2+j)).srgb_to_linear())

static func forecourt(park):
	var table=preload("res://runtime/table.glb")
	for side in [-1,1]:
		for j in range(4):
			var p:=Vector3(187.6+sin(j*3.7)*0.65,0.024,side*(24.6+j*6))
			var cafe:Node3D=table.instantiate()
			park.city.add_child(cafe)
			cafe.position=p
			for k in range(2+j%2):
				var chair:Node3D=park.chair_model.instantiate()
				var bearing:=TAU*k/(2+j%2)+j*1.31
				park.city.add_child(chair)
				chair.position=p+Vector3(sin(bearing),0,cos(bearing))*1.03
				chair.rotation.y=bearing+PI
		for i in range(3):
			var lamp:=Vector3(186.5,0,side*(11.7+6.0*i))
			park.prim(park.city,lamp+Vector3.UP*1.9,Vector3(0.18,3.8,0.18),"425044")
			park.prim(park.city,lamp+Vector3.UP*3.88,Vector3.ONE*0.61,"light",true)

static func avenues(park):
	var trim:=preload("res://city/box_batch.gd").new()
	# Fifth Avenue signature terracotta-red dedicated BUS ONLY lane along the NYPL curb (Road sits at y=-0.560, x=207.5..222).
	trim.cuboid(Vector3(209.5,-0.546,0.0),Vector3(3.6,0.022,138.0),"8d4c52")
	trim.cuboid(Vector3(211.4,-0.538,0.0),Vector3(0.22,0.022,138.0),"ebe6d9")
	trim.cuboid(Vector3(207.6,-0.538,0.0),Vector3(0.18,0.022,138.0),"ebe6d9")
	# West 40th Street painted bike-lane stripe on south roadway edge.
	trim.cuboid(Vector3(56.0,-0.540,83.25),Vector3(276.0,0.022,0.20),"e2ddd0")
	# Crisp crosswalks and dashed lane markings along 40th/42nd St and 5th/6th Ave.
	for z in [-72.0,-94.0,72.0,88.0]:
		for s in range(-3,4):
			trim.cuboid(Vector3(215.0+s*2.3,-0.538,z),Vector3(1.05,0.025,4.2),"ece7da")
			trim.cuboid(Vector3(-99.0+s*2.3,-0.538,z),Vector3(1.05,0.025,4.2),"ece7da")
	for x in range(-78,195,18):
		for z in [-82.0,81.5]:
			trim.cuboid(Vector3(x,-0.542,z),Vector3(6.8,0.022,0.22),"dfd8c8")
	for z in range(-62,64,16):
		for x in [-98.4,217.2]:
			trim.cuboid(Vector3(x,-0.542,z),Vector3(0.22,0.022,6.4),"dfd8c8")
	# NYPL 42nd St & 40th St limestone terrace balustrade walls with stone planter urns.
	for sz in [-1.0,1.0]:
		trim.cuboid(Vector3(134.0,0.68,sz*68.2),Vector3(92.0,1.35,0.58),"d5cab3")
		trim.cuboid(Vector3(134.0,1.42,sz*68.2),Vector3(92.6,0.18,0.74),"e6dcc7")
		for x in [96.0,114.0,132.0,150.0,168.0]:
			trim.cuboid(Vector3(x,0.92,sz*68.2),Vector3(1.05,1.84,0.96),"ddd2bc")
			park.prim(park.city,Vector3(x,2.02,sz*68.2),Vector3(0.95,0.68,0.95),"537a49",true)
	preload("res://city/street_detail.gd").new().install(park)
	# Curbside avenue streetlamps around the park perimeter.
	for x in [-66.0,-22.0,22.0,66.0,124.0,168.0]:
		for side in [-1.0,1.0]:
			var base:=Vector3(31.0 if x==22.0 and side<0 else x,-0.39,side*72.6)
			trim.cuboid(base+Vector3.UP*3.3,Vector3(0.16,6.6,0.16),"3b4643")
			trim.cuboid(base+Vector3(0,6.5,side*0.75),Vector3(0.14,0.14,1.5),"3b4643")
			park.prim(park.city,base+Vector3(0,6.38,side*1.45),Vector3(0.36,0.22,0.48),"light")
	for z in [-52.0,-24.0,24.0,52.0]:
		for side_x in [-86.5,196.5]:
			var base:=Vector3(side_x,-0.39 if side_x<0 else 0.0,z)
			trim.cuboid(base+Vector3.UP*3.3,Vector3(0.16,6.6,0.16),"3b4643")
			var arm:float=-1.0 if side_x<0 else 1.0
			trim.cuboid(base+Vector3(arm*0.75,6.5,0),Vector3(1.5,0.14,0.14),"3b4643")
			park.prim(park.city,base+Vector3(arm*1.45,6.38,0),Vector3(0.48,0.22,0.36),"light")
	park.city.add_child(trim.finish(trim.boxes()))
