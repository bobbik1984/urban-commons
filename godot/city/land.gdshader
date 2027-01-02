shader_type spatial;
render_mode diffuse_lambert;
uniform float gold;
uniform float snow;
uniform float wet;
uniform float foliage;
uniform bool crown;
uniform bool earth;
uniform bool trunk;
uniform vec3 camera_eye;
uniform float near_span;
varying vec3 world_pos;

float hash21(vec2 p){
	vec3 q=fract(vec3(p.xyx)*0.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float vnoise(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),u.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),u.x),u.y);
}

void vertex(){
	world_pos=VERTEX;
	vec3 base = pow(COLOR.rgb,vec3(2.18));
	if(crown){
		VERTEX.x += 0.06*sin(TIME*1.6+VERTEX.z*0.6+VERTEX.x);
		float patch = fract(sin(floor(float(VERTEX_ID)/42.0)*14.29)*327.13);
		if(patch>foliage) VERTEX=vec3(0.0,-20.0,0.0);
		base=mix(vec3(.021,.105,.062),vec3(.33,.54,.149),smoothstep(.19,.53,base.g));
		base*=.80+.28*patch;
		base=mix(base,vec3(.58,.13+.25*patch,.029),gold);
	}
	if(earth || crown){
		base=mix(base,vec3(.74,.81,.92),.86*snow);
		base*=1.0-.23*wet;
	}
	COLOR.rgb=base;
}

void fragment(){
	// Cut only foreground obstructions in the camera pass. Keep the canopy shadow.
	if(near_span>0.0 && distance(INV_VIEW_MATRIX[3].xyz,camera_eye)<0.1){
		vec2 screen=abs(VERTEX.xy)/max(0.01,-VERTEX.z);
		if(trunk){
			// Test at ground level so the side of the view cannot slice a trunk vertically.
			float base_depth=-VERTEX.z+world_pos.y*INV_VIEW_MATRIX[2].y;
			if(base_depth<near_span*1.53) discard;
		}else if(-VERTEX.z<near_span*1.8 && screen.x<0.29 && VERTEX.y/-VERTEX.z<0.108+0.035*cos(world_pos.x*0.7+world_pos.z*0.38)) discard;
	}
	vec3 c=COLOR.rgb;
	if(crown){
		// Painterly leaf-cluster texture to soften smooth canopy geometry.
		vec2 lp=world_pos.xz*0.85+vec2(world_pos.y*0.62,-world_pos.y*0.48);
		float dapple=vnoise(lp*1.6)*0.6+vnoise(lp*4.2)*0.4;
		float sun_top=smoothstep(3.2,11.5,world_pos.y);
		c*=mix(0.84,1.12,dapple);
		c=mix(c*0.92,c*vec3(1.06,1.04,0.92),sun_top*dapple);
	}
	ALBEDO=c;
	ROUGHNESS=crown ? 0.94 : 0.88;
	SPECULAR=crown ? 0.08 : 0.16;
}
