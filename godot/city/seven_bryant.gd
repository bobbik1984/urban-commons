extends RefCounted
# Metres, east / north. The two cones converge at the tenth-floor setback.
const SETBACK=150.0*0.3048
const RADIUS=24.0*0.3048
const ENTRANCE=6.35
const N=14
const STEEL=6
const WALL=11
const CURVE=12

static func radius(z:float,h:float)->float:
	if z<=SETBACK:return lerpf(RADIUS,0.18,clampf((z-ENTRANCE)/(SETBACK-ENTRANCE),0,1))
	return lerpf(0.18,10.6,(z-SETBACK)/(h-SETBACK))

# Each ring follows the west, north, curved northeast, east and south walls.
static func ring(bounds:Rect2,z:float,h:float,upper:bool)->PackedVector2Array:
	var hub:=bounds.end-Vector2(5.4,5.4)
	var r:=radius(z,h)
	var low:=bounds.position
	var end:=hub if upper else bounds.end
	var pts:=PackedVector2Array([low,Vector2(low.x,end.y)])
	if not upper:pts.append(Vector2(hub.x-r,end.y))
	for j in range(N+1):
		pts.append(hub-Vector2.from_angle(PI*0.5*j/N)*r)
	if not upper:pts.append(Vector2(end.x,hub.y-r))
	pts.append(Vector2(end.x,low.y))
	return pts

static func put(d,p:Vector2,z:float):
	d.vertex([p.x,p.y],z)

static func facade(d,upper:bool):
	var levels:=[SETBACK,d.height] if upper else [-0.61,ENTRANCE,SETBACK]
	var first:=2 if upper else 3
	for i in range(1,levels.size()):
		var bottom:float=levels[i-1]
		var top:float=levels[i]
		var a:=ring(d.extent,bottom,d.height,upper)
		var b:=ring(d.extent,top,d.height,upper)
		d.tone=Color("94adb8")
		for j in a.size():
			d.style=CURVE if j>=first and j<first+N else WALL
			var k:=(j+1)%a.size()
			put(d,a[j],bottom);put(d,b[j],top);put(d,b[k],top)
			put(d,a[j],bottom);put(d,b[k],top);put(d,a[k],bottom)
		if upper:
			d.style=STEEL
			d.tone=Color("a4b2b7")
			for j in Geometry2D.triangulate_polygon(b):put(d,b[j],top)

static func build(d):
	facade(d,false)
	facade(d,true)
	var hub:Vector2=d.extent.end-Vector2(5.4,5.4)
	var low:Vector2=d.extent.position
	# Two outdoor terraces. Stop short of the reentrant corner.
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var along:=Vector2(axis.y,axis.x)
		var width:float=(hub-low).dot(along)-0.18
		var center:=hub-along*(width*0.5+0.18)
		var size:Vector2=axis*5.4+along*width
		d.box(center+axis*2.7,SETBACK-0.36,0.36,size.x,size.y,"abb5b4")
		size=axis*0.16+along*width
		d.box(center+axis*5.31,SETBACK,0.65,size.x,size.y,"80999d")
		d.box(center+axis*5.31,SETBACK+0.65,0.12,size.x,size.y,"dde0d8")
	# Cantilevered saucer. The inward quadrant uses a blue skylight finish.
	d.style=STEEL
	for j in 48:
		var a:=Vector2.from_angle(TAU*j/48.0)*RADIUS
		var b:=Vector2.from_angle(TAU*(j+1)/48.0)*RADIUS
		d.tone=Color("608da4" if j>=24 and j<36 else "424849")
		put(d,hub,6.01);put(d,hub+a,6.39);put(d,hub+b,6.39)
		d.tone=Color("30363a")
		put(d,hub,5.34);put(d,hub+b,6.08);put(d,hub+a,6.08)
		d.tone=Color("b1b8b6")
		for pt in [[a,6.08],[b,6.08],[a,6.39],[a,6.39],[b,6.08],[b,6.39]]:
			put(d,hub+pt[0],pt[1])
	# Bronze jambs and paired pulls follow the curved entry glazing.
	for j in range(1,N):
		var a:=PI*0.5*j/N
		var radial:=Vector2.from_angle(a)
		var base:=hub-radial*(RADIUS-0.07)
		d.box(base,-0.39,6.04,0.095,0.095,"826444")
		if j in [5,7,9]:
			for side in [-1,1]:
				var handle:Vector2=base-radial.orthogonal()*side*0.104+radial*0.08
				d.box(handle,0.45,0.98,0.055,0.055,"f0c884")
	# Low benches on either side leave a clear diagonal approach.
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var along:=Vector2(axis.y,axis.x)
		var c:Vector2=hub+axis*3.1-along*5.76
		var size:Vector2=axis*3.6+along*0.64
		d.box(c,-0.39,0.37,size.x,size.y,"535553")
		d.box(c,-0.02,0.12,size.x,size.y,"bc9670")
