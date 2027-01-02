shader_type spatial;
varying vec2 ground;
void vertex() {
	ground = VERTEX.xz;
}
// Fixed stone, joints and grass only. Godot shades the surface from the scene.
void fragment() {
	vec2 tile = ground / 0.62;
	vec2 edge = abs(fract(tile + 0.5) - 0.5);
	vec2 width = max(fwidth(tile), vec2(0.0001));
	vec2 joint = 1.0 - smoothstep(vec2(0.0), width + 0.006, edge);
	float seam = max(joint.x, joint.y);
	vec3 stone = vec3(0.56,0.517,0.448) * (1.0 - 0.145 * seam);
	ALBEDO = mix(stone,vec3(0.35,0.51,0.16),smoothstep(10.2,10.4,ground.y));
	ROUGHNESS = 0.94;
}
