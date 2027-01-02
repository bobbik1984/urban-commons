extends Node3D

# WebGL street grid in metres -> Godot. The GLBs already include this axis change.
static func point(x: float, y: float, z: float) -> Vector3:
	return Vector3(x - 15.0, z, 38.5 - y)

var seats := {}
var foliage := []
var near_leaves := StandardMaterial3D.new()
var spray := preload("res://north/spray.gd").build()
var view_center := Vector3.ZERO
var tree_shadows := true
var bark := ShaderMaterial.new()
var ink := StandardMaterial3D.new()
var light := DirectionalLight3D.new()
var rng := RandomNumberGenerator.new()
const LEAVES := [Color("396438"),Color("74913c"),Color("22513a"),Color("95aa4b")]

func setup(data: Dictionary, chair: PackedScene, table: PackedScene):
	rng.seed = 12404
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("e5e7d5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("ccdce8")
	env.environment.ambient_light_energy = 0.64
	add_child(env)
	add_child(light)
	light.light_color = Color("ffe1a9")
	light.light_energy = 1.02
	var bounce := DirectionalLight3D.new()
	add_child(bounce)
	bounce.light_color = Color("d9efe6")
	bounce.light_energy = 0.33
	bounce.look_at(Vector3(-0.51,-0.72,-0.9))
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://north/contact.gdshader")
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 60.0
	light.shadow_normal_bias = 0.45
	light.shadow_bias = 0.024
	light.shadow_blur = 1.4
	var paving := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(72,55)
	paving.mesh = floor_mesh
	paving.position.y = 0.016
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://north/paving.gdshader")
	bark.shader = preload("res://north/bark.gdshader")
	paving.material_override = stone
	add_child(paving)
	for s in data.seats:
		var node := chair.instantiate() as Node3D
		seats[int(s.id)] = node
		add_child(node)
		node.position = point(s.x, s.y, s.z)
		node.rotation.y = s.angle
		contact(node,shade,1.25)
	for t in data.tables:
		var node := table.instantiate() as Node3D
		add_child(node)
		node.position = point(t.x, t.y, t.z)
		contact(node,shade,1.45)
		if t.props:
			var book := MeshInstance3D.new()
			var cover := BoxMesh.new()
			cover.size = Vector3(0.166,0.028,0.209)
			book.mesh = cover
			ink.albedo_color = Color("576775")
			book.material_override = ink
			add_child(book)
			book.position = node.position+Vector3(-0.09,0.726,0.025)
			book.rotation.y = 0.26
			var page := MeshInstance3D.new()
			var page_mesh := BoxMesh.new()
			page_mesh.size = Vector3(0.157,0.004,0.199)
			page.mesh = page_mesh
			book.add_child(page)
			page.position.y = 0.015
			for line in range(6):
				var print_line := MeshInstance3D.new()
				var stripe := BoxMesh.new()
				stripe.size = Vector3(0.119 if line<5 else 0.071,0.0008,0.004)
				print_line.mesh = stripe
				print_line.material_override = ink
				book.add_child(print_line)
				print_line.position = Vector3(0.0 if line<5 else -0.024,0.0175,0.021*line-0.06)
			rod(node.position + Vector3(0.16,0.712,-0.08),node.position + Vector3(0.16,0.832,-0.08),0.046,Color("bd713c"))
			rod(node.position + Vector3(0.16,0.832,-0.08),node.position + Vector3(0.16,0.847,-0.08),0.051,Color("fff4da"))
	near_leaves.vertex_color_use_as_albedo = true
	for tree in data.trees:
		grow(tree)
		# A darker soil patch grounds the stems without changing any seat or tree anchor.
		var bed := rod(point(tree.x,tree.y,0.011),point(tree.x,tree.y,0.033),0.87,Color("4c4932"))
		contact(bed,shade,2.8)
	scatter_leaves()
	build_shadow_casters(data.buildings)

func contact(node: Node3D, shade: ShaderMaterial, diameter: float):
	var ao := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*diameter
	ao.mesh = plane
	ao.material_override = shade
	ao.position.y = 0.002
	ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ao)

func set_tree_shadows(enabled: bool):
	tree_shadows = enabled
	frame_canopy(view_center)

func frame_canopy(center: Vector3):
	view_center = center
	for tree in foliage:
		var base: Vector3 = tree.origin
		var in_front := base.z > center.z+1.0 and absf(base.x-center.x) < 4.5
		for part in tree.pieces:
			part.visible = tree_shadows or not in_front
			if not tree_shadows:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif in_front:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			else:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func sunlight(value: Dictionary):
	var yaw := deg_to_rad(value.yaw)
	var alt := deg_to_rad(value.altitude)
	light.look_at(-Vector3(cos(yaw)*cos(alt),sin(alt),-sin(yaw)*cos(alt)),Vector3.UP)

func rod(a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 8
	cylinder.rings = 1
	cylinder.height = a.distance_to(b)
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius * 1.16
	piece.mesh = cylinder
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	piece.material_override = mat
	piece.position = (a+b)/2
	piece.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	add_child(piece)
	return piece

func grow(tree: Dictionary):
	var base := point(tree.x,tree.y,0.016)
	var fork := base + Vector3(0.12,2.6,-0.15)
	var pieces := [rod(base,fork,0.23,Color("90745a"))]
	foliage.append({"origin":base,"pieces":pieces})
	pieces[0].material_override = bark
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = spray
	batch.instance_count = tree.lobes.size()*48
	var index := 0
	for lobe in tree.lobes:
		var center := point(lobe[0],lobe[1],lobe[2])
		var branch = rod(fork,center,0.095,Color("836549"))
		branch.material_override = bark
		pieces.append(branch)
		for j in range(48):
			var offset := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
			offset *= lobe[3]*pow(rng.randf(),0.333)
			var size: float = lobe[3]*rng.randf_range(0.22,0.66)
			var basis := Basis.IDENTITY.scaled(Vector3.ONE*size)
			basis = basis.rotated(Vector3.RIGHT,0.68*sin(j*7.95+tree.id)).rotated(Vector3.UP,j*2.4+tree.id)
			batch.set_instance_transform(index,Transform3D(basis,center+offset-base))
			batch.set_instance_color(index,LEAVES[rng.randi_range(0,3)])
			index += 1
	var crown := MultiMeshInstance3D.new()
	crown.multimesh = batch
	crown.position = base
	pieces.append(crown)
	add_child(crown)
	batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var foliage_mesh := SphereMesh.new()
	foliage_mesh.radial_segments = 5
	foliage_mesh.rings = 2
	foliage_mesh.material = near_leaves
	batch.mesh = foliage_mesh
	var count := 216 if absf(base.x)<9.0 and absf(base.z)<10.0 else 66
	batch.instance_count = count
	index = 0
	for j in range(count):
		var a := j*2.4+sin(j*27.6)*0.35
		var radius := rng.randf_range(0.29,0.95)
		var pos := base + Vector3(cos(a),0,sin(a))*radius
		pos.y += 0.105
		var flower := j%9 == 0
		var scale_factor := 0.081 if flower else 0.368+0.121*sin(7.1*j)
		if flower:
			pos.y += 0.142+0.092*absf(sin(j))
		var shape := Vector3.ONE if flower else Vector3(0.32,1.29,0.16)
		var axes := Basis.IDENTITY.scaled(shape*scale_factor).rotated(Vector3.RIGHT,0.86+0.51*cos(j*7.5)).rotated(Vector3.UP,a+sin(j*5.2))
		batch.set_instance_transform(index,Transform3D(axes,pos))
		batch.set_instance_color(index,[Color("ffe4ad"),Color("bd5f71"),Color("e48652")][int(j/9)%3] if flower else LEAVES[j%3])
		index += 1
	# Preserve the crown seed sequence when the ground cover budget changes.
	for unused in range(278-count):
		rng.randf()
	var cluster := MultiMeshInstance3D.new()
	cluster.multimesh = batch
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cluster)

func scatter_leaves():
	# Small drifting pairs of fallen leaves, more frequent at tree pits.
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var leaf := SphereMesh.new()
	leaf.radial_segments = 6
	leaf.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	leaf.material = mat
	batch.mesh = leaf
	batch.instance_count = 430
	for j in range(batch.instance_count):
		var x := rng.randf_range(-11.0,11.0)
		var z := rng.randf_range(-5.0,10.0)
		var shape := Vector3(0.044,0.008,0.093)*rng.randf_range(0.56,1.3)
		var axis := Basis.IDENTITY.scaled(shape).rotated(Vector3.UP,rng.randf()*TAU)
		batch.set_instance_transform(j,Transform3D(axis,Vector3(x,0.021,z)))
		batch.set_instance_color(j,[Color("b09554"),Color("899b49"),Color("c2aa63"),Color("829245")][j%4])
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = batch
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)

func build_shadow_casters(buildings: Array):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for building in buildings:
		var h: float = building.height
		for loop in building.loops:
			for i in range(loop.size()):
				var a: Array = loop[i]
				var b: Array = loop[(i+1)%loop.size()]
				for p in [[a,0],[b,0],[b,h],[a,0],[b,h],[a,h]]:
					surface.add_vertex(point(p[0][0],p[0][1],p[1]))
		for triangle in building.cap:
			for v in triangle:
				surface.add_vertex(point(v[0],v[1],h))
	var blocks := MeshInstance3D.new()
	blocks.mesh = surface.commit()
	blocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blocks.material_override = mat
	add_child(blocks)
