shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;
// HORIZON MASTER SHADER 4/5: World-space Fresnel edge highlight & scanner pulse ring.

uniform vec4 pulse_color : source_color = vec4(0.0, 0.839, 1.0, 1.0);
uniform float pulse_speed : hint_range(0.1, 8.0) = 2.4;
uniform float fresnel_power : hint_range(0.5, 8.0) = 3.0;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), fresnel_power);
	float wave = 0.5 + 0.5 * sin(TIME * pulse_speed - UV.y * 12.0);
	ALBEDO = pulse_color.rgb * (fresnel * 1.4 + wave * 0.35);
	ALPHA = clamp(fresnel * 0.85 + wave * 0.15, 0.0, 1.0) * pulse_color.a;
}
