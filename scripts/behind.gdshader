shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_inverted, shadows_disabled;
// Whoever is behind a full wall: only the part of them the wall hides, as a shade. Walks as scripts/toy.gdshader does.
void vertex() {
	if (UV.x != 0.0) {
		float a = sin(INSTANCE_CUSTOM.x) * UV.x * INSTANCE_CUSTOM.y;
		vec2 p = VERTEX.yz - vec2(UV.y, 0.0);
		VERTEX.yz = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)) + vec2(UV.y, 0.0);
	}
	VERTEX.y += abs(cos(INSTANCE_CUSTOM.x)) * 0.035 * INSTANCE_CUSTOM.y;
}
void fragment() {
	ALBEDO = mix(COLOR.rgb, vec3(0.1, 0.16, 0.26), 0.45);
	ALPHA = 0.42;
}
