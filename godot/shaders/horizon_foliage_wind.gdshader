shader_type spatial;
render_mode depth_prepass_alpha, cull_disabled, diffuse_burley, specular_schlick_ggx;
// HORIZON MASTER SHADER 3/5: Dual-phase wind vertex displacement & branch sway.

uniform vec4 foliage_tint : source_color = vec4(0.22, 0.68, 0.38, 1.0);
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform float wind_speed : hint_range(0.0, 6.0) = 1.8;
uniform float wind_strength : hint_range(0.0, 1.0) = 0.14;

void vertex() {
	float height_mask = clamp(VERTEX.y, 0.0, 4.0) * 0.25;
	float primary_wave = sin(TIME * wind_speed + NODE_POSITION_WORLD.x * 0.7 + VERTEX.x * 1.3);
	float secondary_gust = cos(TIME * (wind_speed * 1.6) + NODE_POSITION_WORLD.z * 0.9);
	VERTEX.x += (primary_wave * 0.7 + secondary_gust * 0.3) * wind_strength * height_mask;
	VERTEX.z += (secondary_gust * 0.5) * wind_strength * height_mask;
}

void fragment() {
	vec4 tex = texture(tex_albedo, UV) * foliage_tint;
	ALBEDO = tex.rgb;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 0.65;
}
