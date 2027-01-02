extends RefCounted
var parts:=[]
var paint:=[]

func block(x:float,y:float,z:float,l:float,h:float,w:float,tint:String):
	parts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(l,h,w)),Vector3(x,y,z)))
	paint.append(Color(tint).srgb_to_linear())

func finish(mesh:Mesh)->MultiMeshInstance3D:
	var node:=MultiMeshInstance3D.new()
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=parts.size()
	for j in parts.size():
		batch.set_instance_transform(j,parts[j])
		batch.set_instance_color(j,paint[j])
	parts.clear()
	paint.clear()
	node.multimesh=batch
	return node

static func boxes()->BoxMesh:
	var mesh:=BoxMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=0.52
	mesh.material=mat
	return mesh

func cuboid(p:Vector3,size:Vector3,tint:String):
	block(p.x,p.y,p.z,size.x,size.y,size.z,tint)
