extends RefCounted
# A shared twig with folded leaves. Empty space between the blades stays open
# to the directional light. Geometry and shadow passes use the same vertices.
static func build() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stem in range(4):
		var a := stem*2.4
		var axis := Vector3(cos(a),0.24*sin(stem*1.64)-0.09,sin(a))
		var side := Vector3(-sin(a),0,cos(a))
		var end := axis*0.51
		surface.set_color(Color("7f7246"))
		surface.set_normal(Vector3.UP)
		for p in [side*0.008,-side*0.008,end]:
			surface.add_vertex(p)
		for j in range(5):
			var root := end*(0.12+0.164*j)
			var sign_side := -1.0 if j%2 else 1.0
			var along := (axis*0.56+side*sign_side*0.83).normalized()
			var width := Vector3.UP.cross(along).normalized()
			var tip := root + along*(0.29-0.016*j) + Vector3.UP*(0.11*cos(a+1.7*j))
			var mid := root.lerp(tip,0.45) - Vector3.UP*0.019
			var left := mid - width*0.086
			var right := mid + width*0.086
			var tone := 0.8+0.05*j
			surface.set_color(Color(tone,tone,0.93*tone))
			for edge in [left,right]:
				var normal: Vector3 = (edge-root).cross(tip-root).normalized()
				surface.set_normal(normal if normal.y > 0 else -normal)
				for p in [root,edge,tip]:
					surface.add_vertex(p)
	var mesh := surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://north/canopy.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh
