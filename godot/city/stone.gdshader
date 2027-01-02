shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform float dusk;
varying vec3 world_pos;
varying vec3 world_nrm;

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
	world_nrm=NORMAL;
	COLOR.rgb=pow(COLOR.rgb,vec3(2.18));
}

void fragment(){
	vec3 c=COLOR.rgb;
	bool is_glass=COLOR.b>COLOR.r && COLOR.g>0.095;
	if(is_glass){
		ALBEDO=c;
		ROUGHNESS=0.22;
		SPECULAR=0.62;
		EMISSION=vec3(0.78,0.49,0.20)*dusk*0.68;
	}else{
		// Beaux-Arts Vermont marble ashlar coursing and subtle stone grain.
		vec2 uv_wall=abs(world_nrm.y)>0.75 ? world_pos.xz : vec2(abs(world_nrm.x)>abs(world_nrm.z) ? world_pos.z : world_pos.x,world_pos.y);
		vec2 uv=uv_wall/vec2(1.55,0.68);
		uv.x+=mod(floor(uv.y),2.0)*0.5;
		vec2 id=floor(uv);
		vec2 f=fract(uv);
		vec2 fw=max(fwidth(uv),vec2(0.0005));
		float clarity=1.0-smoothstep(0.18,0.52,max(fw.x,fw.y));
		vec2 j=1.0-smoothstep(vec2(0.0),max(vec2(0.018),fw*1.25),min(f,1.0-f));
		float seam=max(j.x,j.y)*clarity;
		float block_var=hash21(id);
		float grain=vnoise(uv_wall*1.9);
		float plinth_ao=smoothstep(0.0,2.6,world_pos.y);
		c*=(0.955+0.085*block_var)*(0.95+0.09*grain);
		c*=mix(0.91,1.0,plinth_ao);
		c*=1.0-0.11*seam;
		ALBEDO=c;
		ROUGHNESS=mix(0.78,0.90,grain);
		SPECULAR=0.22;
	}
}
