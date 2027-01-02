extends Node3D
# One metre-space rig. Local forward is -Z and the rest point is the pavement.
var pieces := {}
var phase: float
var style: int
var foot_ink := ShaderMaterial.new()
var coat: Color
var hair: Color
var skin: Color
const TROUSERS := Color("414c5b")
const SHOE := Color("49383a")
const CREAM := Color("f3e6c8")

func configure(id: int):
	phase = id * 2.46
	style = id % 3
	foot_ink.shader = preload("res://north/contact.gdshader")
	for tag in ["L","R"]:
		var shade := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.39,0.61)
		shade.mesh = plane
		shade.material_override = foot_ink
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shade)
		pieces[tag] = shade
	coat = [Color("508a89"), Color("ce7149"), Color("fff1d0"), Color("d9e4eb")][id % 4]
	hair = [Color("513529"), Color("2d292a"), Color("94593d")][id % 3]
	skin = [Color("c18966"), Color("915839"), Color("ebba92")][id % 3]

func piece(key: String, color: Color) -> MeshInstance3D:
	if not pieces.has(key):
		var node := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radial_segments = 10
		ball.rings = 6
		node.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		node.material_override = mat
		add_child(node)
		pieces[key] = node
	return pieces[key]

func oval(key: String, point: Vector3, size: Vector3, color: Color):
	var node := piece(key, color)
	node.position = point
	node.scale = size

func limb(key: String, a: Vector3, b: Vector3, width: float, color: Color):
	var node := piece(key, color)
	node.position = (a + b) / 2
	node.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	node.scale = Vector3(width, a.distance_to(b) + width * 0.5, width)

func pose(frame: Array, clock: float, food := true, empty := false, dropping := 0.0,grounded := false):
	var sit: float = frame[4]
	var carry: float = frame[5]
	var stride: float = sin(frame[6] * 4.8) * frame[7]
	# Stagger bites and pauses. All motion follows simulation time, including scrubs.
	var beat := fposmod(clock + phase, 5.6 + style * 0.96)
	var eat := float(food)*sit * (smoothstep(0.2,1.11,beat) - smoothstep(1.52,2.57,beat))
	var glance := sin(clock*0.92 + phase) + 0.38*sin(clock*0.43 - phase)
	var look := sit * (1.0-eat) * clampf(glance,-1.0,1.0) * 0.53
	var blink := smoothstep(0.0,0.10,absf(beat-3.4))
	var tilt := 0.17 * eat + 0.055 * sin(clock*1.53+phase)
	var hip := Vector3(0, lerpf(0.90, 0.129 if grounded else 0.5512, sit), 0)
	var shoulder := hip + Vector3(0, 0.404 + sin(clock * 2.4 + phase) * 0.006, -0.04 - eat*0.044 - carry*0.047)
	var head := shoulder + Vector3(0, 0.227, -0.02 - 0.03 * eat)
	var face := Basis(Vector3.UP,look)*Basis(Vector3.RIGHT,-tilt)
	oval("hips",hip,Vector3(0.33,0.188,0.25),TROUSERS)
	oval("torso",hip.lerp(shoulder,0.57),Vector3(0.376,0.504,0.286),coat)
	oval("belt",hip + Vector3.UP*0.053,Vector3(0.338,0.064,0.267),SHOE)
	limb("neck",shoulder,head,0.145,skin)
	oval("head",head,Vector3(0.25,0.313,0.265),skin)
	oval("hair",head + face*Vector3(0,0.092,0.029),Vector3(0.277,0.191,0.286),hair)
	oval("fringe",head + face*Vector3(-0.045,0.085,-0.082),Vector3(0.156,0.085,0.105),hair)
	if style == 1:
		oval("bun",head+face*Vector3(0,0.14,0.144),Vector3(0.134,0.143,0.134),hair)
		oval("back",head+face*Vector3(0,0.016,0.09),Vector3(0.254,0.244,0.167),hair)
	if style == 2:
		oval("curls",head+face*Vector3(0,0.092,0.006),Vector3(0.295,0.214,0.292),hair)
	oval("nose",head + face*Vector3(0,-0.012,-0.131),Vector3(0.038,0.042,0.037),skin)
	var lips := head + face*Vector3(0,-0.056,-0.126)
	oval("mouth",lips,Vector3(0.037,0.009,0.011),Color("894738"))
	oval("collar",shoulder + Vector3(0,0.026,0),Vector3(0.203,0.074,0.207),CREAM)
	var badge := shoulder + Vector3(0,-0.169,-0.129)
	oval("badge",badge,Vector3(0.069,0.083,0.018),CREAM)
	oval("stripe",badge+Vector3(0,0.019,-0.007),Vector3(0.056,0.019,0.011),Color("336064"))
	# The meal stays in the left hand while the right hand takes the chair back.
	var lunch := Vector3(0,-0.15, -0.24)*dropping + hip + Vector3(-0.143-0.146*carry,0.17+0.038*eat,-0.306+0.082*carry)
	for side in [-1.0, 1.0]:
		var tag := "Left" if side < 0 else "Right"
		limb("cord"+tag,shoulder+Vector3(side*0.075,0.021,-0.069),badge,0.011,Color("36536a"))
		oval("ear"+tag,head+face*Vector3(side*0.12,-0.01,0),Vector3(0.041,0.069,0.047),skin)
		var eye := head + face*Vector3(side*0.048,0.008,-0.122)
		oval("eye"+tag,eye,Vector3(0.017,0.006+0.018*blink,0.016),SHOE)
		if style == 0:
			limb("glasses"+tag,eye+face*Vector3(0,0.019,-0.006),head+face*Vector3(side*0.132,0.019,-0.038),0.012,SHOE)
			limb("rim"+tag,eye+face*Vector3(0,0.019,-0.006),head+face*Vector3(0,0.02,-0.143),0.012,SHOE)
		var step: float = stride*side
		var foot := Vector3(side*0.114,0.063+maxf(0.0,step)*0.093,-step*0.29-sit*(0.38+0.055*sin(phase+side)))
		var knee := Vector3(side*0.115,0.48+sit*0.066,-0.06-0.31*sit-0.115*step)
		if grounded:
			var relaxed:=0.5+0.5*sin(phase+side)
			knee=Vector3(side*(0.29+0.06*relaxed),0.19+relaxed*0.11,-0.30)
			foot=Vector3(-side*0.07,0.08+0.035*side,-0.45-relaxed*0.14)
		limb("thigh"+tag,hip+Vector3(side*0.087,0,0),knee,0.175,TROUSERS)
		limb("shin"+tag,knee,foot,0.13,TROUSERS)
		var shoe := foot + Vector3(0,0,-0.05)
		oval("shoe"+tag,shoe,Vector3(0.143,0.118,0.252),SHOE)
		oval("sole"+tag,shoe-Vector3.UP*0.042,Vector3(0.146,0.042,0.258),Color("b59773"))
		pieces["L" if side<0 else "R"].position = Vector3(shoe.x,0.002,shoe.z)
		var arm := shoulder + Vector3(side*0.161,0,0)
		var hand := lunch+Vector3(-0.07,-0.045,0.024)
		if side > 0:
			var scoop := lunch+Vector3(0.027,0.083,-0.018)
			var tip := scoop.lerp(lips+face*Vector3(0,0,-0.013),eat)
			tip.z -= 0.073*sin(PI*eat)
			var handle := Vector3(0.107,0.017-0.069*eat,-0.079).normalized()*0.142
			hand = (hip+Vector3(0.217,-0.096,step*0.19)).lerp(tip+handle,sit)
			hand = hand.lerp(Vector3(0.102,0.916,-0.307),carry)
			limb("spoon",hand,tip,0.013,CREAM)
			oval("spoon_tip",tip,Vector3(0.045,0.019,0.038),CREAM)
			pieces.spoon.visible = food and sit > 0.98
			pieces.spoon_tip.visible = food and sit > 0.98
		if side < 0 and not food:
			hand = hip + Vector3(-0.22,-0.1,step*0.21)
		if not food and sit>0.0:
			var rest:=knee+Vector3(0.0,0.10,0.03)
			if side>0:rest.y+=0.12*maxf(0.0,sin(clock*2.0+phase))
			hand=hand.lerp(rest,sit)
		var elbow := arm.lerp(hand,0.5) + Vector3(side*0.082,-0.135,0.09)
		limb("sleeve"+tag,arm,elbow,0.139,coat)
		limb("arm"+tag,elbow,hand,0.086,skin)
		limb("hem"+tag,arm.lerp(elbow,0.79),elbow,0.135,coat.lightened(0.15))
		if side < 0:
			limb("watch",elbow.lerp(hand,0.7),elbow.lerp(hand,0.78),0.095,SHOE)
		oval("hand"+tag,hand,Vector3.ONE*0.094,skin)
	for j in range(5):
		var a := j*2.4
		oval("meal"+str(j),lunch+Vector3(0.052*cos(a),0.075,0.05*sin(a)),Vector3(0.059,0.043,0.047),Color("de7745") if j%2 else Color("ecce87"))
	oval("box",lunch,Vector3(0.244,0.134,0.204),CREAM)
	oval("salad",lunch+Vector3(0,0.048,0),Vector3(0.188,0.075,0.161),Color("789646"))

	for key in ["meal0","meal1","meal2","meal3","meal4","salad"]:
		pieces[key].visible = food and not empty
	pieces.box.visible = food
	for key in ["paddle","handle"]:
		if pieces.has(key):
			pieces[key].visible = false

func paddle(clock: float,stroke: float):
	var arm: Vector3 = pieces.cordRight.position + Vector3(0.12,0.08,0.05)
	var elbow := arm+Vector3(0.105,-0.246,-0.055)
	var wrist := elbow+Vector3(-0.08,0.028+0.09*stroke,-0.205-0.058*stroke)
	limb("sleeveRight",arm,elbow,0.139,coat)
	limb("hemRight",arm.lerp(elbow,0.79),elbow,0.135,coat.lightened(0.15))
	limb("armRight",elbow,wrist,0.086,skin)
	pieces.handRight.position = wrist
	var blade := wrist+Vector3(0.035,0.119,-0.032)
	limb("handle",wrist,blade,0.032,Color("b88557"))
	oval("paddle",blade,Vector3(0.152,0.177,0.028),Color("bc4934"))
	pieces.paddle.rotation.z = 0.2*sin(clock)
	pieces.paddle.visible = true
	pieces.handle.visible = true

func invite(clock: float):
	var shoulder: Vector3 = pieces.cordLeft.position+Vector3(-0.12,0.08,0.05)
	var elbow := shoulder+Vector3(-0.2,-0.12,-0.14)
	var hand := elbow+Vector3(0.07*sin(clock*4.2),0.21,-0.16)
	limb("sleeveLeft",shoulder,elbow,0.139,coat)
	limb("hemLeft",shoulder.lerp(elbow,0.79),elbow,0.135,coat.lightened(0.15))
	limb("armLeft",elbow,hand,0.086,skin)
	limb("watch",elbow.lerp(hand,0.7),elbow.lerp(hand,0.78),0.095,SHOE)
	pieces.handLeft.position = hand
