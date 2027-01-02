extends Node3D
# Compact study court. Positions in the walk are illustrative, dimensions in metres.
const Park := preload("res://north/park.gd")
const Walk := preload("res://north/walk.gd")
const Visitor := preload("res://north/visitor.gd")
const FRAME := Color("28504a")
const WHITE := Color("fff3cf")
var host := Visitor.new()
var ball := MeshInstance3D.new()

func box(center: Vector3,size: Vector3,color: Color):
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	m.material_override = material
	m.position = center
	add_child(m)

func _ready():
	position = Park.point(Walk.TABLE.x,Walk.TABLE.y,0.016)
	for x in [-1.04,1.04]:
		for z in [-0.58,0.58]:
			box(Vector3(x,0.36,z),Vector3(0.066,0.72,0.066),FRAME)
		box(Vector3(x,0.23,0),Vector3(0.06,0.055,1.18),FRAME)
	box(Vector3(0,0.708,0),Vector3(2.74,0.096,1.525),FRAME)
	box(Vector3(0,0.758,0),Vector3(2.74,0.005,1.525),Color("427497"))
	for z in [-0.743,0.0,0.743]:
		box(Vector3(0,0.763,z),Vector3(2.73,0.004,0.018),WHITE)
	for sign_x in [-1,1]:
		box(Vector3(sign_x*1.351,0.763,0),Vector3(0.02,0.004,1.5),WHITE)
		box(Vector3(0,0.826,sign_x*0.8),Vector3(0.025,0.2,0.026),FRAME)
	for i in range(5):
		box(Vector3(0,0.78+i*0.028,0),Vector3(0.008,0.011,1.6),FRAME)
	box(Vector3(0,0.914,0),Vector3(0.016,0.018,1.62),WHITE)
	host.configure(1)
	add_child(host)
	host.position.x = -1.85
	host.rotation.y = -PI/2
	ball.mesh = SphereMesh.new()
	ball.scale = Vector3.ONE*0.061
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ffce49")
	ball.material_override = paint
	add_child(ball)
	var bin := Vector3(Walk.BIN.x-Walk.TABLE.x,0,Walk.TABLE.y-Walk.BIN.y)
	for i in range(16):
		var slat := bin+Vector3(cos(i*PI/8),0,sin(i*PI/8))*0.256
		box(slat+Vector3.UP*0.414,Vector3(0.068,0.82,0.068),FRAME)
	for h in [0.08,0.76,0.84]:
		box(bin+Vector3.UP*h,Vector3(0.52,0.045,0.52),FRAME.darkened(0.45))

func rally(sim,clock: float,people: Dictionary,minute: float):
	var playing: bool = sim.player>=0 and sim.agents[sim.player].state=="play"
	host.visible = sim.open
	ball.visible = playing
	host.pose([0,0,0,0,0,0,0,0],clock,false)
	var phase := 0.0
	if playing:
		phase = (minute-Walk.START-sim.agents[sim.player].since/float(Walk.T))/0.43
	var f := fposmod(phase,1.0)
	var right := int(phase)%2==1
	var direction := -1.0 if right else 1.0
	# Each shot clears the net and bounces once on the receiving half.
	var h := 1.255+0.33*f-1.348*f*f if f<0.72 else 0.793+2.025*(f-0.72)-1.34*pow(f-0.72,2)
	ball.position = Vector3(direction*lerpf(-1.49,1.49,f),h,direction*lerpf(0.215,-0.215,f))
	host.paddle(clock,cos(PI*phase) if playing else -1.0)
	if not playing and sim.open:
		for a in sim.agents.values():
			if a.state=="watch":
				host.invite(clock)
				break
	if playing:
		people[sim.player].paddle(clock,-cos(PI*phase))
