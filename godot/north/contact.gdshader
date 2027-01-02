shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment() {
	float r = length(UV - 0.5);
	ALBEDO = vec3(0.047,0.064,0.057);
	ALPHA = 0.41 * pow(max(0.0,1.0-2.0*r),1.55);
}
