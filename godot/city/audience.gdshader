shader_type spatial;
render_mode unshaded;
uniform float minute;
uniform float following_slot = -1.0;
uniform float light_level;
uniform bool fabric;
void vertex(){
	float phase=INSTANCE_CUSTOM.w;
	if(minute<INSTANCE_CUSTOM.x || minute>=INSTANCE_CUSTOM.y || (!fabric && abs(INSTANCE_CUSTOM.z-following_slot)<0.25)){
		VERTEX=vec3(0.);
	}else if(!fabric){
		float lean=sin(phase*23.0+minute*0.37)*0.047+0.39*(phase-0.45);
		VERTEX.x+=VERTEX.y*lean;
		VERTEX.z+=VERTEX.y*0.06*sin(phase*31.0+minute*0.62);
		if(UV.x>2.5) COLOR.rgb=mix(vec3(.021,.012,.01),vec3(.22,.119,.048),fract(phase*13.3));
		else if(UV.x>1.5) COLOR.rgb=mix(vec3(.25,.102,.054),vec3(.87,.6,.36),fract(phase*7.9));
		else if(UV.x>.5) COLOR.rgb=mix(vec3(.026,.04,.071),vec3(.32,.27,.19),phase*phase);
	}
	// Soft screen light on the shoulders. Avoid per-fragment tests against
	// every street lamp for the many small, distant seated figures.
	float rim=smoothstep(0.0,0.9,NORMAL.y);
	float wash=0.5+0.5*sin(phase*52.1);
	float evening=fabric ? 0.34 : 0.27+0.31*rim+0.18*wash;
	COLOR.rgb*=mix(0.76+0.37*rim,evening,light_level);
}
void fragment(){
	ALBEDO=COLOR.rgb;
}
