extends Control
class_name MinimapRadar
## Tactical radar with mezzanine outline, rotating sweep, safes (showing owner-rigged dots),
## dropped intel, Master Briefcase diamond, Robot Guard, pulsing Boss icon, and distance meter.

var owner_spy: Node3D
var rival_spy: Node3D
var intel_node: Node3D
var guard_node: Node3D
var boss_node: Node3D
var accent_color: Color = Color("#2CE6FF")
var _sweep_angle: float = 0.0

func _process(delta: float) -> void:
	_sweep_angle = fmod(_sweep_angle + delta * 2.1, TAU)
	queue_redraw()

func _world_to_radar(pos: Vector3) -> Vector2:
	var half: Vector2 = size * 0.5
	var nx: float = clampf(pos.x / 12.0, -1.0, 1.0)
	var nz: float = clampf(pos.z / 9.0, -1.0, 1.0)
	return half + Vector2(nx * (half.x - 10.0), nz * (half.y - 10.0))

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var center: Vector2 = size * 0.5
	var radius: float = minf(center.x, center.y) - 4.0

	draw_circle(center, radius, Color(0.05, 0.08, 0.14, 0.90))
	draw_arc(center, radius * 0.55, 0.0, TAU, 28, Color(1, 1, 1, 0.10), 1.0)
	draw_line(Vector2(center.x, center.y - radius + 3), Vector2(center.x, center.y + radius - 3), Color(1, 1, 1, 0.10), 1.0)
	draw_line(Vector2(center.x - radius + 3, center.y), Vector2(center.x + radius - 3, center.y), Color(1, 1, 1, 0.10), 1.0)

	# Mezzanine balcony silhouette
	var m_tl: Vector2 = _world_to_radar(Vector3(-11.7, 2.6, -8.8))
	var m_br: Vector2 = _world_to_radar(Vector3(8.9, 2.6, -3.6))
	draw_rect(Rect2(m_tl, m_br - m_tl), Color(accent_color.r, accent_color.g, accent_color.b, 0.12), true)

	# Rotating radar scanner sweep line
	var sweep_tip: Vector2 = center + Vector2(cos(_sweep_angle), sin(_sweep_angle)) * (radius - 2.0)
	draw_line(center, sweep_tip, Color(accent_color.r, accent_color.g, accent_color.b, 0.42), 2.0)
	draw_arc(center, radius, 0.0, TAU, 40, accent_color, 2.2)

	if font != null:
		draw_string(font, Vector2(center.x - 3, 12), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, accent_color)

	# Emerald Extraction Pad ring
	var pad_pt: Vector2 = _world_to_radar(Vector3(-5.8, 2.8, -6.4))
	draw_arc(pad_pt, 5.2, 0.0, TAU, 16, Color("#2BFF88"), 1.8)

	var owner_pid: int = int(owner_spy.get("player_id")) if owner_spy != null and owner_spy.get("player_id") != null else 1

	# Safes (gold squares; pink outline if rigged by owner)
	for s: Node in get_tree().get_nodes_in_group("searchable_safes"):
		var sn: Node3D = s as Node3D
		if sn == null:
			continue
		var sp: Vector2 = _world_to_radar(sn.global_position)
		if bool(sn.get("has_intel")):
			draw_rect(Rect2(sp.x - 2.5, sp.y - 2.5, 5.0, 5.0), Color("#FFD080"), true)
		if int(sn.get("booby_trapped_by")) == owner_pid:
			draw_arc(sp, 4.4, 0.0, TAU, 10, Color("#FF2FA6"), 1.3)

	# Dropped intel items (green mini diamonds)
	for it: Node in get_tree().get_nodes_in_group("intel_items"):
		var inod: Node3D = it as Node3D
		if inod != null and inod != intel_node and inod.visible:
			var dp: Vector2 = _world_to_radar(inod.global_position)
			draw_circle(dp, 2.8, Color("#2BFF88"))

	# Secret Lore Dossier (pulsing gold diamond)
	for dos: Node in get_tree().get_nodes_in_group("secret_dossiers"):
		var dn: Node3D = dos as Node3D
		if dn != null and dn.visible:
			var dpt: Vector2 = _world_to_radar(dn.global_position)
			var dd: PackedVector2Array = PackedVector2Array([dpt + Vector2(0, -4), dpt + Vector2(4, 0), dpt + Vector2(0, 4), dpt + Vector2(-4, 0)])
			draw_colored_polygon(dd, Color("#FFD080"))

	# Spy Espresso Bar (emerald + cross)
	var ep: Vector2 = _world_to_radar(HotelEnvironmentBuilder.ESPRESSO_POS)
	draw_line(ep + Vector2(-3.5, 0), ep + Vector2(3.5, 0), Color("#2BFF88"), 1.8)
	draw_line(ep + Vector2(0, -3.5), ep + Vector2(0, 3.5), Color("#2BFF88"), 1.8)

	# Master Briefcase (amber diamond)
	var nearest_dist: float = -1.0
	if intel_node != null and intel_node.visible:
		var ip: Vector2 = _world_to_radar(intel_node.global_position)
		var d: PackedVector2Array = PackedVector2Array([ip + Vector2(0, -5), ip + Vector2(5, 0), ip + Vector2(0, 5), ip + Vector2(-5, 0)])
		draw_colored_polygon(d, Color("#FF9F1C"))
		if owner_spy != null:
			nearest_dist = owner_spy.global_position.distance_to(intel_node.global_position)

	# Robot Guard (brass dot + amber ring)
	if guard_node != null and guard_node.visible:
		var gp: Vector2 = _world_to_radar(guard_node.global_position)
		draw_circle(gp, 3.8, Color("#B68B4C"))
		draw_arc(gp, 5.2, 0.0, TAU, 12, Color(1.0, 0.62, 0.11, 0.5), 1.2)

	# General Clockwork Boss (pulsing crimson target!)
	if boss_node != null and boss_node.visible:
		var bp: Vector2 = _world_to_radar(boss_node.global_position)
		var pulse_r: float = 5.5 + sin(_sweep_angle * 4.0) * 1.8
		draw_circle(bp, 4.4, Color("#FF3B30"))
		draw_arc(bp, pulse_r, 0.0, TAU, 14, Color("#FF9F1C"), 1.6)

	# Rival Spy (hidden if cloaked or inside wardrobe!)
	if rival_spy != null and not bool(rival_spy.get("hidden_in_wardrobe")):
		var disg: Node = rival_spy.get_node_or_null("DisguiseSystem")
		var cloaked: bool = (disg != null and disg.has_method("is_radar_cloaked") and bool(disg.call("is_radar_cloaked")))
		if not cloaked:
			var rcol: Color = Color("#FF2FA6") if accent_color != Color("#FF2FA6") else Color("#2CE6FF")
			draw_circle(_world_to_radar(rival_spy.global_position), 3.8, rcol)

	# Owner Spy Directional Heading Chevron
	if owner_spy != null:
		var op: Vector2 = _world_to_radar(owner_spy.global_position)
		var yaw: float = -owner_spy.rotation.y - PI * 0.5
		var tip: Vector2 = op + Vector2(cos(yaw), sin(yaw)) * 6.5
		var lft: Vector2 = op + Vector2(cos(yaw + 2.4), sin(yaw + 2.4)) * 4.8
		var rgt: Vector2 = op + Vector2(cos(yaw - 2.4), sin(yaw - 2.4)) * 4.8
		draw_colored_polygon(PackedVector2Array([tip, lft, rgt]), accent_color)
		if nearest_dist < 0.0:
			nearest_dist = owner_spy.global_position.distance_to(Vector3(-5.8, 2.8, -6.4))

	if font != null and nearest_dist >= 0.0:
		var d_str: String = "%dm" % int(round(nearest_dist))
		draw_rect(Rect2(center.x - 18, size.y - 14, 36, 13), Color(0.05, 0.08, 0.14, 0.92), true)
		draw_string(font, Vector2(center.x - 11, size.y - 3), d_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#FF9F1C"))
