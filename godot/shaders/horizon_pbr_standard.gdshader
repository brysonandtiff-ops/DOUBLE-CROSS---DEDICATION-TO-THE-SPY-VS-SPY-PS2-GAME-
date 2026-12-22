shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// HORIZON MASTER SHADER 1/5: Core PBR with baked AO, MikkTSpace normal scale & tint modulation.

uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float roughness_scalar : hint_range(0.04, 1.0) = 0.5;
uniform float metallic_scalar : hint_range(0.0, 1.0) = 0.0;
uniform float normal_scale : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec4 base = texture(tex_albedo, UV) * albedo_tint;
	ALBEDO = base.rgb;
	ROUGHNESS = roughness_scalar;
	METALLIC = metallic_scalar;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
}
