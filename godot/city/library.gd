extends RefCounted
# Relief on the retained graybox. Metres in each elevation's own tangent plane.
const MASONRY="e6d9be"
const TRIM="f9edd5"
const SHADE="a59076"
const GLASS="536364"
const METAL="38484b"
var v:=PackedVector3Array()
var c:=PackedColorArray()
var idx:=PackedInt32Array()
var face:Vector3
var origin:Vector3
var along:Vector3

func plane(p:Vector3,n:Vector3):
	origin=p
	face=n
	along=n.cross(Vector3.UP)

func quad(a:Vector2,b:Vector2,d:Vector2,e:Vector2,z:float,tint:String):
	var start:=v.size()
	for q in [a,b,d,e]:
		v.append(origin+q.x*along+q.y*Vector3.UP+z*face)
		c.append(Color(tint))
	for i in [0,1,2,2,3,0]:idx.append(start+i)

func panel(x:float,y:float,w:float,h:float,z:float,tint:String):
	var a:=Vector2(x-w/2,y)
	quad(a,a+Vector2(w,0),a+Vector2(w,h),a+Vector2(0,h),z,tint)

func arch(x:float,y:float,w:float,h:float,z:float,tint:String):
	var r:=w*0.5
	var spring:=y+h-r
	panel(x,y,w,h-r,z,tint)
	var prev:=Vector2(x+r,spring)
	for i in range(1,17):
		var p:=Vector2(x,spring)+Vector2.from_angle(i*PI/16)*r
		quad(Vector2(p.x,spring),Vector2(prev.x,spring),prev,p,z,tint)
		prev=p

func opening(x:float,y:float,w:float,h:float,portal:=false):
	arch(x,y-0.2,w+0.72,h+0.64,0.08,TRIM)
	arch(x,y,w,h,0.13,SHADE)
	arch(x,y,w-0.4,h-0.23,0.18,METAL if portal else GLASS)
	var spring:=y+h-w*0.5
	for j in [-1,0,1]:
		panel(x+j*w*0.21,y,0.12,h-0.42-absf(j)*w*0.06,0.22,MASONRY if not portal else SHADE)
	for level in [spring,lerpf(y,spring,0.5)]:
		panel(x,level,w,0.16,0.24,TRIM if not portal else SHADE)
	if portal:
		panel(x,y,w-0.4,4.1,0.27,"493c2c")
		for j in [-1,0,1]:
			panel(x+j*w*0.266,y+0.12,w*0.19,3.56,0.31,"202e2f")
			panel(x+j*w*0.266,y+0.12,0.1,3.56,0.35,"b5945c")
	panel(x,y-0.25,w+0.68,0.28,0.26,TRIM)

func build(park):
	var trim:=preload("res://city/box_batch.gd").new()
	# West: book stack slots below the nine reading room arches.
	plane(Vector3(86.74,0,0),Vector3.LEFT)
	panel(0,0.82,117.6,27.45,0,MASONRY)
	for j in range(-4,5):
		opening(j*9.4,18.95,6.18,8.12)
	for j in range(-13,14):
		var x:=j*3.24
		panel(x,3.14,1.52,14.74,0.10,SHADE)
		panel(x,3.25,1.22,14.48,0.15,GLASS)
		panel(x,3.25,0.07,14.48,0.21,METAL)
		for row in range(1,7):panel(x,3.25+row*2.06,1.23,0.10,0.21,METAL)
	for side in [-1,1]:
		for i in range(3):
			var x:float=side*(46.9+4.36*i)
			opening(x,6,2.74,6.1)
			panel(x,14.4,2.5,3.4,0.15,GLASS)
	for h in [1.8,18.3,27.72]:
		panel(0,h,118,0.33,0.32,TRIM)
		panel(0,h-0.18,118,0.18,0.31,SHADE)
	# Fifth Avenue loggia, projecting central attic, flanking bays and columns.
	plane(Vector3(178.44,0,-1),Vector3.RIGHT)
	for x in [-8.5,0.0,8.5]:opening(x,1.86,6.23,16.65,true)
	trim.cuboid(Vector3(179.1,0.94,-1),Vector3(2.3,1.86,29),"d8cbb2")
	trim.cuboid(Vector3(177,24,-1),Vector3(7,4,34),MASONRY)
	trim.cuboid(Vector3(177,26.24,-1),Vector3(7.8,0.5,35.4),TRIM)
	for x in [-13,-11,-4,-2,2,4,11,13]:
		for h in [2.0,19.9,20.65]:
			trim.cuboid(Vector3(178.5,h,x-1),Vector3(1.64,0.51,1.64),TRIM)
	plane(Vector3(170.21,0,-1),Vector3.RIGHT)
	for sign_x in [-1,1]:
		for j in range(5):
			var x:float=sign_x*(23.6+j*5.72)
			opening(x,5.15,3.1,8.1)
			panel(x,15.32,2.76,3.49,0.14,GLASS)
			panel(x,15.32,0.14,3.49,0.19,TRIM)
		for i in range(6):
			var q:float=sign_x*(20.74+5.72*i)
			trim.cuboid(Vector3(170.5,12.7,q-1),Vector3(1.1,16.13,1.04),TRIM)
	for side in [-1,1]:
		plane(Vector3(128.5,0,60.2*side),Vector3(0,0,side))
		panel(0,0,80,27.6,0,MASONRY)
		for j in range(-5,6):
			opening(j*7.06,0.3 if j==0 else 5.0,3.81,12.4 if j==0 else 7.7,j==0)
			panel(j*7.06,15,3.5,4.2,0.12,GLASS)
			panel(j*7.06,15,0.16,4.2,0.16,MASONRY)
		for y in [4.35,20.25,27.2]:panel(0,y,80,0.32,0.40,TRIM)
	# Recessed lettering band and end pavilions facing Fifth Avenue.
	plane(Vector3(180.53,0,-1),Vector3.RIGHT)
	panel(0,22.5,30,2.88,0.05,SHADE)
	panel(0,22.69,29.6,2.5,0.1,MASONRY)
	for x in [-54.5,54.5]:
		trim.cuboid(Vector3(170.08,13.85,x),Vector3(1.98,27.7,9.8),MASONRY)
		trim.cuboid(Vector3(170.33,27.93,x),Vector3(2.95,0.59,10.46),TRIM)
		plane(Vector3(171.1,0,x),Vector3.RIGHT)
		opening(0,5,4,8.72)
		panel(0,15,3.65,4.18,0.13,GLASS)
	for sign_z in [-1,1]:
		for j in range(5):
			var z:float=sign_z*(5.0+j*9.0)
			trim.cuboid(Vector3(112,32.1,z),Vector3(13.1,0.72,6.4),"889c97")
			trim.cuboid(Vector3(112,32.52,z),Vector3(13.3,0.12,0.34),"ddd1bb")
			for rib in [-2.0,2.0]:
				trim.cuboid(Vector3(112,32.48,z+rib),Vector3(13.2,0.08,0.14),"6f847d")
		# East interior light-court skylight frames on the upper roof deck.
		var cz:float=sign_z*23.5
		trim.cuboid(Vector3(152.2,32.08,cz),Vector3(11.6,0.58,28.0),TRIM)
		trim.cuboid(Vector3(152.2,32.38,cz),Vector3(9.4,0.18,25.6),"7b908b")
		for k in range(-3,4):
			trim.cuboid(Vector3(152.2,32.49,cz+k*3.6),Vector3(9.6,0.08,0.18),"5a6f69")
	# Verdigris copper mansard cap, ridge cresting and clerestory bays on the central roof monitor.
	trim.cuboid(Vector3(132.0,37.88,0),Vector3(23.6,0.72,94.6),"6f8b80")
	trim.cuboid(Vector3(132.0,38.48,0),Vector3(19.2,0.68,91.0),"627d72")
	trim.cuboid(Vector3(132.0,38.94,0),Vector3(1.1,0.38,91.4),"8da89c")
	for side_x in [120.38,143.62]:
		for j in range(-7,8):
			trim.cuboid(Vector3(side_x,34.8,j*5.9),Vector3(0.24,3.1,3.4),"5c6f70")
			trim.cuboid(Vector3(side_x,34.8,j*5.9+2.95),Vector3(0.42,3.4,0.55),TRIM)
	# Perimeter marble roof balustrade piers facing Bryant Park and Fifth Avenue.
	for j in range(-12,13):
		var bz:float=j*4.65
		trim.cuboid(Vector3(87.2,28.95,bz),Vector3(0.55,1.05,0.55),TRIM)
		if absf(bz)>19.0:
			trim.cuboid(Vector3(170.0,28.95,bz),Vector3(0.55,1.05,0.55),TRIM)
	trim.cuboid(Vector3(87.2,29.52,0),Vector3(0.68,0.22,115.0),TRIM)
	# Six allegorical attic figures above the Fifth Avenue portico cornice.
	for z in [-14.0,-12.0,-4.0,2.0,10.0,12.0]:
		trim.cuboid(Vector3(179.35,26.82,z),Vector3(1.15,0.68,1.15),TRIM)
		trim.cuboid(Vector3(179.35,28.05,z),Vector3(0.76,1.88,0.82),MASONRY)
		park.prim(park.city,Vector3(179.35,29.24,z),Vector3(0.48,0.52,0.48),TRIM,true)
	# Patience & Fortitude: stylized recumbent marble lions flanking the Fifth Avenue stairs.
	for z in [-16.0,14.0]:
		trim.cuboid(Vector3(183.1,2.08,z),Vector3(5.6,1.16,2.1),TRIM)
		trim.cuboid(Vector3(183.3,2.78,z),Vector3(4.9,0.28,1.85),"efe2c7")
		trim.cuboid(Vector3(182.7,3.38,z),Vector3(2.35,0.96,1.12),"efe2c7")
		park.prim(park.city,Vector3(181.65,3.25,z),Vector3(1.05,0.86,1.18),MASONRY,true)
		park.prim(park.city,Vector3(183.85,3.62,z),Vector3(1.22,1.26,1.32),TRIM,true)
		park.prim(park.city,Vector3(184.42,3.88,z),Vector3(0.84,0.82,0.86),"f5ead4",true)
		for paw in [-0.36,0.36]:
			trim.cuboid(Vector3(184.62,3.04,z+paw),Vector3(1.38,0.36,0.36),"efe2c7")
	# Truth & Beauty marble niche fountains and twin ceremonial bronze flagpoles on Fifth Avenue.
	for side_z in [-1.0,1.0]:
		var fz:float=-1.0+side_z*21.2
		trim.cuboid(Vector3(171.25,2.5,fz),Vector3(1.1,4.9,4.2),TRIM)
		trim.cuboid(Vector3(171.82,2.65,fz),Vector3(0.32,3.4,2.4),SHADE)
		trim.cuboid(Vector3(172.35,0.82,fz),Vector3(1.75,0.92,3.5),TRIM)
		trim.cuboid(Vector3(172.38,1.32,fz),Vector3(1.35,0.12,2.9),"5c9ba1")
		var pz:float=-1.0+side_z*18.6
		trim.cuboid(Vector3(186.0,0.68,pz),Vector3(1.32,1.36,1.32),TRIM)
		trim.cuboid(Vector3(186.0,1.55,pz),Vector3(0.74,0.42,0.74),"4e5851")
		trim.cuboid(Vector3(186.0,9.4,pz),Vector3(0.16,15.6,0.16),"45504a")
		park.prim(park.city,Vector3(186.0,17.35,pz),Vector3(0.36,0.36,0.36),"c9a255",true)
		trim.cuboid(Vector3(186.0,15.6,pz+side_z*1.15),Vector3(0.08,1.45,2.2),"a84239" if side_z<0 else "2e5678")
	for j in range(10):
		trim.cuboid(Vector3(86.27,23.16,(j-4.5)*9.4),Vector3(0.94,8.6,0.88),TRIM)
	trim.cuboid(Vector3(86.13,18.46,0),Vector3(1.62,0.49,118),TRIM)
	trim.cuboid(Vector3(86.24,27.8,0),Vector3(1.66,0.66,118),TRIM)
	park.layer("LibraryRelief",v,c,idx)
	park.city.add_child(trim.finish(trim.boxes()))
