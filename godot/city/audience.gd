extends Node3D
# One instanced seated mesh and one blanket batch. Time comes from the simulation
# so paused shots, backwards scrubbing and selecting an individual stay in sync.
const SHIRTS:=["f8ead3","eb735b","1c293a","e5ddd0","28718a","c69440","724445","f7f3e1","323e51","436e57","eb9c86","708daa","353139","95648c"]
const FABRICS:=["a65647","c6ae87","435866","3a6661","8f5b67","596b91","8a7d61","e6d5b8"]
var bodies:=MultiMeshInstance3D.new()
var blankets:=MultiMeshInstance3D.new()

static func part(st:SurfaceTool,shape:Array,p:Vector3,size:Vector3,kind:int):
	for i in shape[Mesh.ARRAY_INDEX]:
		st.set_uv(Vector2(kind,0))
		st.set_normal((shape[Mesh.ARRAY_NORMAL][i]/size).normalized())
		st.add_vertex(p+shape[Mesh.ARRAY_VERTEX][i]*size)

static func sitter()->Mesh:
	var ball:=SphereMesh.new()
	ball.radial_segments=5
	ball.rings=1
	var shape:=ball.get_mesh_arrays()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	part(st,shape,Vector3(0,0.42,0),Vector3(0.38,0.69,0.49),0)
	part(st,shape,Vector3(-0.03,0.86,0),Vector3(0.29,0.33,0.29),2)
	part(st,shape,Vector3(0.02,0.93,0),Vector3(0.31,0.26,0.315),3)
	for side in [-1,1]:
		part(st,shape,Vector3(-0.31,0.15,0.155*side),Vector3(0.83,0.29,0.23),1)
		part(st,shape,Vector3(-0.09,0.43,0.245*side),Vector3(0.23,0.44,0.135),0)
	st.index()
	return st.commit()

func _init():
	for node in [bodies,blankets]:
		add_child(node)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=BoxMesh.new() if node==blankets else sitter()
		node.multimesh=mm
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://city/audience.gdshader")
		mat.set_shader_parameter("fabric",node==blankets)
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func arrange(d):
	visible=d.cinema!=null
	if not visible:return
	var seats:Array=d.reservations.film
	var mm:MultiMesh=bodies.multimesh
	mm.instance_count=seats.size()
	var rng:=RandomNumberGenerator.new()
	rng.seed=2387+d.day
	for i in seats.size():
		var a:Dictionary=seats[i]
		var p:Vector2=a.point
		var angle:float=(preload("res://city/places.gd").SCREEN-p).angle()-PI+rng.randf_range(-0.47,0.47)
		var size:=rng.randf_range(0.83,1.11)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*size),Vector3(p.x,0.106,-p.y)))
		mm.set_instance_color(i,Color(SHIRTS[rng.randi()%SHIRTS.size()]).srgb_to_linear())
		mm.set_instance_custom_data(i,Color(a.start,a.end,a.slot,rng.randf()))
	mm=blankets.multimesh
	mm.instance_count=d.cinema.mats.size()
	for i in mm.instance_count:
		var mat:Array=d.cinema.mats[i]
		var p:Vector2=mat[0]
		var basis:=Basis.from_scale(Vector3(1.21,0.013,mat[1])).rotated(Vector3.UP,rng.randf_range(-0.115,0.115))
		mm.set_instance_transform(i,Transform3D(basis,Vector3(p.x-0.12,0.089,-p.y)))
		mm.set_instance_color(i,Color(FABRICS[rng.randi()%FABRICS.size()]).srgb_to_linear())
		mm.set_instance_custom_data(i,Color(mat[2],mat[3],0,0))

func sample(m:float,slot:int,dusk:float):
	if not visible:return
	for node in [bodies,blankets]:
		node.material_override.set_shader_parameter("minute",m)
		node.material_override.set_shader_parameter("light_level",dusk)
	bodies.material_override.set_shader_parameter("following_slot",float(slot))
