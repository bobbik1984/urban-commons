extends "res://city/box_batch.gd"
# Bryant Park only. One instanced box batch per vehicle, with local +X forward.
const PAINT=["f6ab21","344851","e7e4da","fbb82b","893e33","292e36","bcc6c6"]
const BUS=[4,11]
const COUNT=20
const ASPHALT=-0.56
var wheel_mesh:=CylinderMesh.new()

func vehicle(i:int,mesh:BoxMesh)->MultiMeshInstance3D:
	parts.clear()
	paint.clear()
	var bus:=i in BUS
	var taxi:=not bus and i%7 in [0,3]
	var nose:=5.95 if bus else 2.28
	if bus:
		# Navy body and school-yellow rear panel, paired doors on the curb side.
		block(0,1.51,0,11.9,2.54,2.48,"164384")
		block(0,2.03,0,11.94,1.12,2.52,"172f40")
		block(-5.95,1.50,0,0.08,2.54,2.5,"f3b62d")
		block(-5.0,1.12,0,1.93,0.72,2.51,"eca82a")
		block(0,2.86,0,11.86,0.17,2.51,"d8dace")
		block(-0.9,3.07,0,7.6,0.27,2.14,"aab7bf")
		block(-2.35,3.23,0,3.05,0.065,1.94,"74838b")
		block(5.98,2.6,0,0.07,0.31,2.34,"202a30")
		block(6.02,2.6,-0.32,0.035,0.12,1.46,"fbc368")
		for j in range(8):
			block(-5.2+1.38*j,2.04,0,0.075,1.08,2.55,"486678")
		for x in [-1.85,5.12]:
			block(x,1.41,1.29,1.25,2.36,0.06,"162632")
			for s in [-1,1]:block(x+s*0.30,1.60,1.33,0.49,1.78,0.04,"3c5660")
		block(0,1.36,0,11.92,0.15,2.55,"4eafd2")
	else:
		var tint:String=PAINT[i%7]
		var van:=i%7 in [1,2,3]
		block(0,0.65,0,4.56,0.70,1.86,tint)
		block(-0.22,1.19,0,3.36 if van else 2.87,0.56,1.71,"243e4b")
		block(-0.25,1.49,0,3.32 if van else 2.62,0.13,1.73,tint)
		block(-0.18,1.21,0,0.10,0.56,1.75,"142738")
		block(2.29,0.62,0,0.04,0.31,0.9,"26313a")
		if taxi:
			block(-0.32,1.65,0,0.96,0.20,0.38,"f7eed8")
			block(0.27,0.76,0,0.32,0.30,1.89,"292b2b")
		for side in [-1,1]:
			block(0.58,1.16,side*0.96,0.18,0.11,0.23,tint)
		# Sloped windshield and rear glass.
		for end in [-1,1]:
			block(-0.22+end*(1.69 if van else 1.45),1.21,0,0.13,0.69,1.7,"354e55")
			parts[-1].basis=parts[-1].basis.rotated(Vector3.BACK,end*0.57)
	for side in [-1,1]:
		var z:float=side*(1.01 if bus else 0.68)
		block(nose+0.02,0.81,z,0.08,0.18,0.37,"fff1bf")
		block(-nose-0.04,0.83,z,0.09,0.25,0.29,"cf3933")
	var body:=finish(mesh)
	var r:=0.48 if bus else 0.34
	for side in [-1,1]:
		for end in [-1,1]:
			block(end*(3.56 if bus else 1.44),r,side*(1.19 if bus else 0.86),2*r,2*r,0.25,"22262c")
			block(end*(3.56 if bus else 1.44),r,side*(1.21 if bus else 0.88),r,r,0.25,"859298")
	for j in parts.size():
		parts[j].basis=parts[j].basis*Basis(Vector3.RIGHT,PI/2)
	body.add_child(finish(wheel_mesh))
	return body

func build(park):
	var mesh:=boxes()
	wheel_mesh.top_radius=0.5
	wheel_mesh.bottom_radius=0.5
	wheel_mesh.height=1.0
	wheel_mesh.radial_segments=10
	wheel_mesh.material=mesh.material
	for i in COUNT:
		var body:=vehicle(i,mesh)
		park.add_child(body)
		park.cars.append(body)

static func position_at(i:int,m:float)->Vector3:
	if i<0 or i>=COUNT or not is_finite(m):return Vector3.INF
	# Shared phase per lane keeps passing traffic separate even at high playback speeds.
	if i<8:
		var east:=i<4
		var t:=fposmod(m*0.18+(i%4)*0.25,1.0)
		var u:=minf(t*1.14,1.0)
		return Vector3(-75+260*u if east else 185-260*u,ASPHALT,79.4 if east else -79.5)
	var north:=i in [8,9,10,14,15,16]
	var outer:=i>=14 or i in [12,13]
	var x:float=(-95.1 if outer else -101.7) if north else (215.2 if outer else 209.4)
	var spacing:=float((i-8)%3)/3.0
	if not north:
		spacing=0.66 if i==11 else (i-12 if i<=13 else i-15)*0.2
	var phase:=fposmod(m*(0.214 if outer else 0.19)+spacing+(0.13 if outer else 0.0),1.0)
	return Vector3(x,ASPHALT,(66-132*phase)*(1 if north else -1))

static func move(cars:Array,m:float):
	for i in cars.size():
		cars[i].position=position_at(i,m)
		cars[i].rotation.y=(0.0 if i<4 else PI) if i<8 else (PI/2 if i in [8,9,10,14,15,16] else -PI/2)
