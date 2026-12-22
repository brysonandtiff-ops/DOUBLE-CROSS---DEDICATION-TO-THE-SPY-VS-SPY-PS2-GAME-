shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 base_color : source_color = vec4(0.10, 0.13, 0.20, 1.0);
uniform vec4 trim_color : source_color = vec4(0.17, 0.90, 1.00, 1.0);
uniform float trim_intensity : hint_range(0.0, 4.0) = 1.75;
uniform float rim_power : hint_range(1.0, 8.0) = 3.2;
uniform float pulse_speed : hint_range(0.0, 10.0) = 2.0;
uniform float cloak_amount : hint_range(0.0, 1.0) = 0.0;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float fresnel = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), rim_power);
	float pulse = 0.88 + 0.12 * sin(TIME * pulse_speed);
	vec3 cloak_col = vec3(0.17, 1.0, 0.53);
	vec3 col = mix(base_color.rgb, cloak_col * 0.35, cloak_amount * 0.65);
	col = mix(col, vec3(1.0, 0.95, 0.82), hit_flash * 0.85);
	ALBEDO = col;
	ROUGHNESS = mix(0.84, 0.38, cloak_amount * 0.5);
	vec3 rim_tint = mix(trim_color.rgb, cloak_col, cloak_amount);
	EMISSION = rim_tint * fresnel * trim_intensity * pulse + vec3(1.0, 0.72, 0.28) * hit_flash * 1.4;
}
