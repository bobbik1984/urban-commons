extends RefCounted
# Existing illustrative Green Park geometry. Both the renderer and the
# bench exposure query consume this same seeded layout in Godot metres.
const CROWN_SIZE:=Vector3(8,6,7)
static var trees:Array=[]

static func layout()->Array:
	if not trees.is_empty():return trees
	var rand:=RandomNumberGenerator.new()
	rand.seed=1402
	for i in range(76):
		var p:=Vector3(rand.randf_range(-75,75),0,rand.randf_range(-58,58))
		if absf(p.z)<26 and absf(p.x)<45:continue
		var crowns:=PackedVector3Array()
		for j in 3:
			crowns.append(p+Vector3(j*2-2,6+rand.randf()*2,rand.randf()*3))
		trees.append({"base":p,"crowns":crowns,"variant":i%3})
	return trees

static func crown_size(leaves:float)->Vector3:
	return CROWN_SIZE*lerpf(0.18,1,leaves)

static func bench_mask(points:Array,sun:Vector3,leaves:float)->int:
	if sun.y<=0 or leaves<=0.1:return 0
	# Transform each ellipsoid to a unit sphere before testing the sun ray.
	var radii:=crown_size(leaves)*0.5
	var direction:=(sun/radii).normalized()
	var mask:=0
	for i in points.size():
		var eye:=Vector3(points[i].x,1,-points[i].y)
		for tree in layout():
			for crown in tree.crowns:
				var delta:Vector3=(crown-eye)/radii
				var along:=delta.dot(direction)
				if along>0 and delta.length_squared()-along*along<1:
					mask|=1<<i
					break
			if mask&(1<<i):break
	return mask
