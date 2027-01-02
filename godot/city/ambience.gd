extends AudioStreamPlayer
# The simulation can scrub or run at 60x. Audio follows wall time and only
# borrows scene parameters, never the visitors' random number generators.
const RATE:=16000
const STEP:=1.0/RATE
var rng:=RandomNumberGenerator.new()
var desired:=Vector4.ZERO
var mix_level:=Vector4.ZERO
var phase:=0.0
var phrase:=0
var chirp_left:=0
var chirp_len:=1
var bird_wait:=0
var pitch:=0.0
var sweep:=0.0
var bird_pan:=0.0
var car_wait:=0
var pass_len:=1
var pass_left:=0
var side:=1.0
var wind:=0.0
var bass:=0.0
var leaves:=0.0
var right:=0.0
var splash:=0.0
var gust:=0.0
var gust_target:=0.0
var gust_left:=0
var garden:=0.0
var water_pan:=0.0
var pan_goal:=0.0

func _init():
	rng.randomize()
	bird_wait=rng.randi_range(RATE,5*RATE)
	car_wait=rng.randi_range(RATE,4*RATE)
	var generator:=AudioStreamGenerator.new()
	generator.mix_rate=RATE
	generator.buffer_length=0.24
	stream=generator

func listen(d,m:float,focus:Vector2,width:float,yaw:float):
	var daylight:=smoothstep(340,440,m)*(1.0-smoothstep(1100,1240,m))
	var trees:float=d.date.leaves
	var f:=Vector2(-49,0)-focus
	var reach:=clampf(width*0.13,4,32)
	var water:=0.0 if d.site.london or d.date.ice!="off" or d.snow else 1.0-smoothstep(3,23+reach,f.length())
	var road:=minf(absf(absf(focus.y)-81),minf(absf(focus.x+98),absf(focus.x-215)))
	var street:=0.14 if d.site.london else 0.24+0.76*(1-smoothstep(3,64+reach,road))
	garden=daylight*(0.2+0.8*trees)*(0.07 if d.rain else 1.0)*(1.0-street*0.55)
	pan_goal=clampf(f.dot(Vector2(-sin(yaw),cos(yaw)))/maxf(15,width*0.5),-0.76,0.76)
	desired=Vector4(0.28+trees*0.72,street*(0.40+daylight*0.60),water,1.0 if d.rain else 0.0)
	if d.snow:desired*=0.54

func next_call():
	if phrase==0:
		phrase=rng.randi_range(1,4)
		bird_pan=rng.randf_range(-0.85,0.85)
		pitch=rng.randf_range(1600,3350)
		if rng.randf()>garden:
			phrase=0
			bird_wait=rng.randi_range(2*RATE,6*RATE)
			return
	phrase-=1
	chirp_len=rng.randi_range(1100,3850)
	chirp_left=chirp_len
	sweep=rng.randf_range(-1150,780)
	pitch=clampf(pitch+rng.randf_range(-300,380),1570,3550)
	bird_wait=chirp_len+(rng.randi_range(740,3900) if phrase else rng.randi_range(4*RATE,14*RATE))

func samples(count:int)->PackedVector2Array:
	var out:=PackedVector2Array()
	out.resize(count)
	for i in count:
		if gust_left<=0:
			gust_target=rng.randf_range(0.22,1.0)
			gust_left=rng.randi_range(10500,86000)
		gust_left-=1
		gust+=(gust_target-gust)*0.00009
		if bird_wait<=0:next_call()
		bird_wait-=1
		if car_wait<=0:
			pass_len=rng.randi_range(32000,76000)
			pass_left=pass_len
			side=1.0 if rng.randf()<0.5 else -1.0
			car_wait=pass_len+rng.randi_range(13000,124000)
		car_wait-=1
		mix_level=mix_level.lerp(desired,0.00011)
		water_pan+=(pan_goal-water_pan)*0.00011
		var a:=rng.randf()*2.0-1.0
		var b:=rng.randf()*2.0-1.0
		var c:=rng.randf()*2.0-1.0
		wind+=0.032*(a-wind)
		bass+=0.019*(c-bass)
		leaves+=0.32*(a-leaves)
		right+=0.37*(b-right)
		splash+=0.45*(c-splash)
		var breeze:float=mix_level.x*gust
		var air:=wind*breeze*0.095+bass*(0.075+0.21*mix_level.y)
		var high:=breeze*0.015+mix_level.w*0.049
		var frame:=Vector2(air+high*leaves,air+high*right)
		frame+=Vector2(a,b)*mix_level.w*0.017
		var fountain:float=mix_level.z*(splash*0.052+0.015*c)
		frame+=Vector2(1-water_pan,1+water_pan)*fountain+Vector2(leaves,right)*mix_level.z*0.018
		if pass_left>0:
			var t:=1.0-float(pass_left)/pass_len
			var drive:float=sin(PI*t)
			var pan:float=(2*t-1)*side
			frame+=Vector2(1-pan,1+pan)*(bass*0.42+splash*0.052)*mix_level.y*drive*drive
			pass_left-=1
		if chirp_left>0:
			var t:=1.0-float(chirp_left)/chirp_len
			phase=fposmod(phase+TAU*STEP*(pitch+sweep*t+155*sin(t*7.2)),TAU)
			var bird:=sin(PI*t)*sin(phase)*0.034*garden
			frame+=Vector2(1-bird_pan,1+bird_pan)*bird
			chirp_left-=1
		out[i]=frame.clamp(Vector2(-0.9,-0.9),Vector2(0.9,0.9))
	return out

func _process(_dt:float):
	if not playing:return
	var playback:=get_stream_playback() as AudioStreamGeneratorPlayback
	if playback:
		var count:=playback.get_frames_available()
		if count>0:playback.push_buffer(samples(count))
