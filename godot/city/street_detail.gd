extends "res://city/box_batch.gd"
# Local coordinates here are Godot x / up / z. Group small fittings into one draw.
const WALK=-0.39
func corner(park,x:float,z:float,side:float):
	# Cross-street mast arm, blades, pedestrian box and signal hoods.
	block(x,2.46,z,0.17,5.7,0.17,"374548")
	block(x,0.02,z,0.38,0.82,0.38,"283536")
	block(x+side*2.48,5.15,z,5.06,0.15,0.15,"344247")
	block(x+side*0.7,3.44,z,1.65,0.38,0.09,"15594b")
	block(x+side*0.7,3.45,z,1.19,0.064,0.11,"d6e3cb")
	block(x,3.93,z+0.67,0.1,0.38,1.64,"215548")
	block(x,3.95,z+0.67,0.13,0.064,1.0,"eee7cd")
	block(x+side*0.31,2.32,z,0.53,0.6,0.43,"eeac32")
	block(x+side*0.31,2.32,z,0.45,0.52,0.45,"263236")
	for d in [2.0,4.67]:
		var sx:float=x+side*d
		block(sx,4.54,z,0.46,1.18,0.42,"db9226")
		block(sx,4.54,z,0.38,1.06,0.44,"222f32")
		for j in 3:block(sx,4.87-j*0.33,z,0.21,0.20,0.5,["c34728","784929","2b6751"][j])
	park.prim(park.city,Vector3(x,5.48,z),Vector3(0.54,0.21,0.38),"light")

func food(park):
	var x:=-77.5
	var z:=-72.2
	block(x,0.34,z,3.15,0.91,1.28,"a9b8b9")
	block(x,0.84,z,3.32,0.15,1.41,"e3dbbf")
	block(x,1.18,z-0.45,3.12,0.56,0.28,"b94c25")
	for i in 9:
		block(x-1.39+i*0.347,1.18,z-0.60,0.29,0.41,0.04,["f0b543","f7d896","ce6728"][i%3])
	for side in [-1,1]:
		for j in [-1,1]:
			park.prim(park.city,Vector3(x+side*1.16,-0.15,z+j*0.58),Vector3(0.48,0.48,0.21),"273234",true)
		var pole:float=x+side*0.86
		block(pole,1.52,z,0.066,1.35,0.066,"5e5954")
		var cap:=CylinderMesh.new()
		cap.radial_segments=8
		cap.top_radius=0.06
		cap.bottom_radius=1.07
		cap.height=0.43
		var canopy:MeshInstance3D=park.prim(park.city,Vector3(pole,2.14,z),Vector3.ONE,"c3312c")
		canopy.mesh=cap
		park.prim(park.city,Vector3(pole,1.85,z-0.39),Vector3(1.06,0.064,0.08),"light")
	# Dress existing octagonal pavilion shells, retaining the original footprints.
	for c in [Vector2(-76.85,-56.34),Vector2(-69.62,-63.79)]:
		for side in [-1,1]:
			block(c.x,2.04,c.y+side*3.08,3.44,3.72,0.28,"244039")
			block(c.x,2.15,c.y+side*3.24,3.06,2.09,0.10,"476262")
			block(c.x,3.59,c.y+side*3.46,3.92,0.29,1.04,"1d493d")
			block(c.x,1.12,c.y+side*3.36,3.62,0.15,0.69,"b5a280")
			block(c.x+side*3.10,2,c.y,0.28,3.87,3.32,"244039")
			block(c.x+side*3.26,2,c.y,0.12,2.02,2.94,"41605b")
			for j in [-1,0,1]:
				block(c.x+j*0.91,2.15,c.y+side*3.31,0.07,2.10,0.08,"273d34")
				block(c.x+side*3.33,2,c.y+j*0.91,0.08,2.12,0.07,"273d34")
		var roof:=CylinderMesh.new()
		roof.radial_segments=8
		roof.top_radius=0.72
		roof.bottom_radius=3.82
		roof.height=1.05
		var top:MeshInstance3D=park.prim(park.city,Vector3(c.x,5.08,c.y),Vector3.ONE,"385b52")
		top.rotation.y=PI/8
		top.mesh=roof
		block(c.x,5.79,c.y,0.92,0.41,0.92,"28423f")

func install(park):
	food(park)
	for z in [-71.3,72.45]:
		corner(park,-85.3,z,-1.0)
		corner(park,203.8,z,1.0)
	for z in [-36.8,53.4]:
		# Fifth Avenue stop, shelter spine and backlit timetable.
		for j in [-1,1]:
			block(202.64,0.96,z+2.12*j,0.14,2.70,0.13,"495959")
		block(203.04,2.37,z,1.88,0.17,4.8,"597376")
		block(203.04,2.47,z,1.67,0.05,4.57,"a0babc")
		block(203.08,0.91,z+2.10,1.32,2.53,0.18,"334345")
		block(203.08,0.94,z+2.10,1.13,2.17,0.21,"d4b36c")
		block(203.08,1.38,z+2.10,1.12,0.92,0.24,"38718a")
		block(203.1,0.12,z,0.52,0.13,2.51,"987349")
		for j in [-1,1]:block(203.1,-0.16,z+j,0.14,0.48,0.1,"263438")
	# Stone flower urns and low hedge behind the library parapets.
	for s in [-1,1]:
		block(137,1.36,s*67.37,85.6,0.65,1.08,"46623a")
		for j in 8:
			var x:=99.0+j*11.0
			block(x,0.04,s*73.1,0.77,0.86,0.77,"9f9c86")
			block(x,0.55,s*73.1,1.07,0.23,1.07,"bcb69d")
			park.prim(park.city,Vector3(x,0.81,s*73.1),Vector3(1.2,0.78,1.2),"64834b",true)
	park.city.add_child(finish(boxes()))

# Sidewalk passers-by never enter the park, take seats or count towards attendance.
# Each segment ends at a street corner. Opposing flows use separate tracks.
const PATHS=[
	[-109.3,-68.0,0.0,57.0],[-111.0,10.0,0.0,55.0],
	[-83.9,-62.0,0.0,120.0],[201.0,-63.0,0.0,126.0],
	[-77.0,-95.6,265.0,0.0],[-76.0,-70.05,265.0,0.0],
	[-78.0,71.66,265.0,0.0],[3.0,86.75,152.0,0.0],
	[-129.0,88.2,13.6,0.0],[-110.0,98.0,0.0,33.0]
]
const COATS=["364462","b95036","253339","e7d6b8","3a6872","665263","ce9132","355462"]
static func street_life(park,m:float):
	var mm:MultiMesh=park.crowd.multimesh
	var busy:=smoothstep(360,540,m)*(1.0-smoothstep(1070,1350,m))
	# Cull distant blocks before updating their instance transforms.
	var focus:=Vector3(park.focused.x,0,-park.focused.y)
	var reach:float=park.width*(0.68+0.22/maxf(0.2,sin(deg_to_rad(park.tilt))))+6.0
	var far_view:bool=park.width>155
	for k in PATHS.size():
		var p:Array=PATHS[k]
		var start:=Vector3(p[0],WALK,p[1])
		var path:=Vector3(p[2],0,p[3])
		var length:=path.length()
		var fwd:=path/length
		var across:=Vector3(-fwd.z,0,fwd.x)
		var count:=maxi(3,int(length/6.3))
		if Geometry3D.get_closest_point_to_segment(focus,start,start+path).distance_to(focus)>reach:continue
		for i in count:
			var id:=i+37*k
			if (id*31)%100>30+70*busy:continue
			if far_view and id%3==1:continue
			if park.draw_count+5>mm.instance_count:return
			var sign_f:=1.0 if i%2 else -1.0
			var dist:=m*sign_f*(4.6+fmod(k*1.59,1.7))
			var t:=fposmod((i+0.65*sin(id*4.21))/count+dist/length,1.0)
			var at:=start+path*t+across*(sign_f*0.42+0.13*sin(id*1.76))
			if at.distance_squared_to(focus)>reach*reach:continue
			if k==5 and at.x>15.1 and at.x<26.8:at.y=0.01
			var size:=0.93+0.11*absf(sin(id*3.1))
			var head:=at+Vector3.UP*1.52*size
			park.dot(at+Vector3.UP*1.04*size,Vector3(0.45,0.69,0.4)*size,Color(COATS[(id*7)%8]))
			park.dot(head,Vector3.ONE*0.31*size,Color("ad7955" if id%3 else "d7a582"))
			if far_view:
				park.dot(at+Vector3.UP*0.39,Vector3(0.30,0.8,0.22),Color("28323e"))
				continue
			park.dot(head+Vector3.UP*0.09-fwd*sign_f*0.05,Vector3(0.33,0.20,0.31)*size,Color("332b28"))
			var foot:=across*0.103+fwd*0.15*sin(4.5*dist+id)
			for s in [-1,1]:
				park.dot(at+Vector3.UP*0.39*size+s*foot,Vector3(0.175,0.8,0.19)*size,Color("28323e"))
