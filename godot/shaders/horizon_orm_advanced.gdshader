shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// HORIZON MASTER SHADER 2/5: Channel-packed ORM (R=AO, G=Roughness, B=Metallic) + dual-lobe Clearcoat.

uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.25;
uniform float clearcoat_roughness : hint_range(0.04, 1.0) = 0.15;

void fragment() {
	vec3 orm = texture(tex_orm, UV).rgb;
	ALBEDO = texture(tex_albedo, UV).rgb * albedo_tint.rgb;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(orm.g, 0.04, 1.0);
	METALLIC = orm.b;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	CLEARCOAT = clearcoat_amount;
	CLEARCOAT_ROUGHNESS = clearcoat_roughness;
}
