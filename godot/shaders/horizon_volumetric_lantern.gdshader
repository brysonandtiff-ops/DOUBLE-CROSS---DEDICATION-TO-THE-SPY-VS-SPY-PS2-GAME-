shader_type spatial;
render_mode blend_add, depth_draw_never, cull_front, unshaded;
// HORIZON MASTER SHADER 5/5: Volumetric cone/lantern beam with atmospheric absorption & temporal jitter.

uniform vec4 beam_color : source_color = vec4(0.984, 0.749, 0.141, 0.42);
uniform float absorption : hint_range(0.1, 4.0) = 1.35;
uniform float jitter_amount : hint_range(0.0, 0.15) = 0.03;

void fragment() {
	float axial_fade = pow(clamp(1.0 - UV.y, 0.0, 1.0), absorption);
	float edge_soft = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.75);
	float temporal = 1.0 - jitter_amount * fract(sin(dot(SCREEN_UV + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = beam_color.rgb * axial_fade * temporal;
	ALPHA = clamp(axial_fade * edge_soft * beam_color.a, 0.0, 1.0);
}
