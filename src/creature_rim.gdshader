shader_type spatial;
// Colored fresnel rim as a next pass over the painted
// StandardMaterial3D skin. StandardMaterial rim has amount
// and tint but no color channel, so the bloodline hue
// lives here: pure creatures rim in their own lit color,
// chimeras in the second bloodline so rim and signature
// ring agree, forbidden in gold. Additive and depth-write
// free, so the painted pattern, clearcoat, status tells,
// and hit flash overlay underneath are untouched. One
// shared program, no texture fetch, per-creature params.
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 rim_color : source_color = vec4(1.0, 0.82, 0.30, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.4;
uniform float rim_power : hint_range(1.0, 5.0) = 2.6;

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, rim_power);
	ALBEDO = rim_color.rgb;
	ALPHA = fresnel * rim_strength;
}
