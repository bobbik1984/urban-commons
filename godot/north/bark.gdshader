shader_type spatial;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
float mark(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*0.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float patch_color(vec2 p) {
	vec2 t = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	vec2 i = floor(p);
	return mix(mix(mark(i),mark(i+vec2(0,1)),t.y),mix(mark(i+vec2(1,0)),mark(i+vec2(1)),t.y),t.x);
}
void fragment() {
	vec2 p = vec2(pos.x*1.2 + pos.z*0.67,pos.y*0.54);
	float scale = patch_color(p*7.5)+0.3*patch_color(p*26.0)+0.09*patch_color(p*74.0);
	ALBEDO = mix(vec3(0.174,0.115,0.074),vec3(0.31,0.274,0.17),smoothstep(0.48,0.52,scale));
	ALBEDO = mix(ALBEDO,vec3(0.55,0.456,0.318),smoothstep(0.73,0.75,scale));
	ROUGHNESS = 0.93;
}
