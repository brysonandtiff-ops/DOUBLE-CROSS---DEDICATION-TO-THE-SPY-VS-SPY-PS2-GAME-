extends Node3D
class_name HotelEnvironmentBuilder
## DOUBLE CROSS V15 Multi-Venue Environment Builder.
## Builds all 5 Playable Chapters with 100% procedural ArrayMesh via LowPolyMeshKit,
## stylized PBR/ORM textures activating ALL 5/5 canonical HORIZON shaders in-scene,
## 3D overhead Venue Marquee Sign, Atrium Medallion, Spy Espresso Recovery Bar,
## unique interactive stage set-pieces, extraction vehicles, and Secret Dossiers.

const HotelGala = preload("res://scripts/world/hotel_gala.gd")
var _gala := HotelGala.new()
var active_stage_id: int = 0
var elevator_platform: AnimatableBody3D
var _elev_time: float = 0.0
var _vip_laser_gate: StaticBody3D
var _vault_hack_timer: float = 0.0
var _blackout_timer: float = 0.0

var _stage_dynamic_root: Node3D
var _chandelier_mesh: Node3D
var _chandelier_busy: bool = false
var _cart_node: Area3D
var _cart_start_pos: Vector3 = Vector3(5.8, 0.0, 4.8)
var _cart_vel: Vector3 = Vector3.ZERO
var _teleporter_cooldown: Dictionary = {}

var extraction_pad: Area3D
var _extract_ring: MeshInstance3D
var _escape_chopper: Node3D
var _chopper_rotor: MeshInstance3D
var _chopper_tail_rotor: MeshInstance3D
var _chopper_landed: bool = false
var _chopper_tween: Tween

var _animated_props: Array[Dictionary] = []
var _parallax_nodes: Array[Node3D] = []
var _hazard_timer: float = 4.2
var _espresso_ready: bool = true
var _espresso_timer: float = 0.0
var _espresso_cup: MeshInstance3D
var _piano_cooldown: float = 0.0
var _brake_cooldown: float = 0.0
var _dossier_pickup: SecretDossierPickup

const ESPRESSO_POS: Vector3 = Vector3(6.6, 0.0, -1.2)

signal stage_built(stage_id: int, venue_name: String)
signal vault_hacked(actor: Node3D, world_pos: Vector3)
signal blackout_triggered(active: bool, world_pos: Vector3)
signal chandelier_dropped(actor: Node3D, impact_pos: Vector3)
signal cart_launched(actor: Node3D, world_pos: Vector3)
signal teleporter_used(spy: Node3D, malfunctioned: bool, dest_pos: Vector3)
signal laundry_chute_used(spy: Node3D, exit_pos: Vector3)
signal boss_pad_triggered(spy: Node3D, world_pos: Vector3)
signal extraction_entered(spy: Node3D, world_pos: Vector3)
signal bumper_bounced(spy: Node3D, world_pos: Vector3)
signal dossier_collected(spy: Node3D, lore_id: String, lore_title: String, world_pos: Vector3)
signal espresso_collected(spy: Node3D, world_pos: Vector3)
signal piano_played(spy: Node3D, world_pos: Vector3)
signal vent_boosted(spy: Node3D, world_pos: Vector3)
signal train_brake_pulled(actor: Node3D, world_pos: Vector3)

func _ready() -> void:
	_stage_dynamic_root = Node3D.new()
	_stage_dynamic_root.name = "StageDynamicRoot"
	add_child(_stage_dynamic_root)
	build_stage(get_node("/root/GameSession").selected_stage)

func build_stage(stage_id: int) -> void:
	active_stage_id = clampi(stage_id, 0, StoryCampaignData.CHAPTERS.size() - 1)
	var ch: Dictionary = StoryCampaignData.get_chapter(active_stage_id)
	var pal: Dictionary = ch["palette"]

	_clear_dynamic_stage()
	_apply_shell_materials(pal)
	_build_shared_core(ch, pal)
	_build_venue_marquee(ch, pal)
	_build_atrium_medallion(pal)
	_build_espresso_bar(ESPRESSO_POS, pal)

	match active_stage_id:
		0: _build_hotel_havoc_area(pal)
		1: _build_underlab_area(pal)
		2: _build_orient_express_area(pal)
		3: _build_carnival_area(pal)
		4: _build_skyvault_hq_area(pal)

	_spawn_secret_dossier(ch)
	_build_extraction_vehicle(active_stage_id, Vector3(-5.8, 2.82, -6.4), pal)
	emit_signal("stage_built", active_stage_id, String(ch["title"]))

func _clear_dynamic_stage() -> void:
	if _chopper_tween != null and _chopper_tween.is_valid():
		_chopper_tween.kill()
	elevator_platform = null
	_vip_laser_gate = null
	_chandelier_mesh = null
	_cart_node = null
	extraction_pad = null
	_extract_ring = null
	_escape_chopper = null
	_chopper_rotor = null
	_chopper_tail_rotor = null
	_chopper_landed = false
	_chandelier_busy = false
	_vault_hack_timer = 0.0
	_blackout_timer = 0.0
	_cart_vel = Vector3.ZERO
	_teleporter_cooldown.clear()
	_animated_props.clear()
	_parallax_nodes.clear()
	_dossier_pickup = null
	_espresso_cup = null
	_espresso_ready = true
	_espresso_timer = 0.0
	_piano_cooldown = 0.0
	_brake_cooldown = 0.0
	_hazard_timer = 4.2

	if _stage_dynamic_root != null:
		for child: Node in _stage_dynamic_root.get_children():
			_stage_dynamic_root.remove_child(child)
			child.queue_free()

func _apply_shell_materials(pal: Dictionary) -> void:
	var col_fa: Color = Color(String(pal["floor_a"]))
	var col_fb: Color = Color(String(pal["floor_b"]))
	var col_wall: Color = Color(String(pal["wall"]))
	var col_trim_a: Color = Color(String(pal["trim_a"]))

	var floor_tex: ImageTexture = LowPolyMeshKit.make_checker_texture(col_fa, col_fb, 8) if active_stage_id != 1 and active_stage_id != 3 else LowPolyMeshKit.make_stripe_texture(col_fa, col_fb, 8)
	var floor_mat: ShaderMaterial = LowPolyMeshKit.make_pbr_material(floor_tex, Color.WHITE, 0.70, 0.12)

	var wall_tex: ImageTexture = LowPolyMeshKit.make_checker_texture(col_wall, col_wall.lightened(0.10), 4)
	var wall_mat: ShaderMaterial = LowPolyMeshKit.make_orm_material(wall_tex, 0.90, 0.65, 0.22, col_trim_a, 0.09)

	var floor_mi: MeshInstance3D = get_node_or_null("LobbyFloor/MeshInstance3D") as MeshInstance3D
	if floor_mi != null:
		floor_mi.mesh = LowPolyMeshKit.make_box(Vector3(24.0, 0.4, 18.0), floor_mat)
	var wall_mi: MeshInstance3D = get_node_or_null("NorthWall/MeshInstance3D") as MeshInstance3D
	if wall_mi != null:
		wall_mi.mesh = LowPolyMeshKit.make_box(Vector3(24.0, 5.4, 0.5), wall_mat)

func reset_environment() -> void:
	_vault_hack_timer = 0.0
	_blackout_timer = 0.0
	_chandelier_busy = false
	_cart_vel = Vector3.ZERO
	_teleporter_cooldown.clear()
	_hazard_timer = 4.2
	_espresso_ready = true
	_espresso_timer = 0.0
	_piano_cooldown = 0.0
	_brake_cooldown = 0.0
	if _espresso_cup != null:
		_espresso_cup.visible = true
	if _vip_laser_gate != null:
		_vip_laser_gate.position.y = 3.85
	if _chandelier_mesh != null:
		_chandelier_mesh.position = Vector3(0.0, 5.2, 2.6)
	if _cart_node != null:
		_cart_node.global_position = _cart_start_pos
	if _dossier_pickup != null and is_instance_valid(_dossier_pickup):
		_dossier_pickup.reset_dossier()
	for cam: Node in get_tree().get_nodes_in_group("cctv_cameras"):
		if cam.has_method("set_powered"):
			cam.call("set_powered", true)
	set_escape_chopper_ready(false)

func set_escape_chopper_ready(ready_flag: bool) -> void:
	if _escape_chopper == null:
		return
	if _chopper_landed == ready_flag and _escape_chopper.visible == ready_flag:
		return
	_chopper_landed = ready_flag
	if _chopper_tween != null and _chopper_tween.is_valid():
		_chopper_tween.kill()
	_escape_chopper.visible = ready_flag
	if ready_flag:
		_escape_chopper.position.y = 9.5
		_chopper_tween = create_tween()
		_chopper_tween.tween_property(_escape_chopper, "position:y", 3.45, 0.95).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	if _piano_cooldown > 0.0:
		_piano_cooldown = maxf(0.0, _piano_cooldown - delta)
	if _brake_cooldown > 0.0:
		_brake_cooldown = maxf(0.0, _brake_cooldown - delta)
	if not _espresso_ready:
		_espresso_timer -= delta
		if _espresso_timer <= 0.0:
			_espresso_ready = true
			if _espresso_cup != null:
				_espresso_cup.visible = true
	elif _espresso_cup != null:
		_espresso_cup.rotation.y += delta * 2.2

	if elevator_platform != null:
		_elev_time += delta * 1.15
		var t: float = 0.5 - 0.5 * cos(_elev_time)
		elevator_platform.position.y = lerpf(0.12, 2.62, t)

	if _escape_chopper != null and _escape_chopper.visible:
		if _chopper_rotor != null:
			_chopper_rotor.rotation.y += delta * 20.0
		if _chopper_tail_rotor != null:
			_chopper_tail_rotor.rotation.x += delta * 26.0

	for ap: Dictionary in _animated_props:
		var node: Node3D = ap.get("node", null) as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var axis: String = String(ap.get("axis", "y"))
		var spd: float = float(ap.get("speed", 1.0))
		match axis:
			"x": node.rotation.x += delta * spd
			"z": node.rotation.z += delta * spd
			_: node.rotation.y += delta * spd

	for pnode: Node3D in _parallax_nodes:
		if not is_instance_valid(pnode):
			continue
		pnode.position.x -= delta * 16.0
		if pnode.position.x < -19.0:
			pnode.position.x += 38.0

	if active_stage_id == 1:
		_hazard_timer -= delta
		if _hazard_timer <= 0.0:
			_hazard_timer = 5.4
			_pulse_underlab_tesla()

	if _vault_hack_timer > 0.0:
		_vault_hack_timer -= delta
		if _vault_hack_timer <= 0.0 and _blackout_timer <= 0.0 and _vip_laser_gate != null:
			_vip_laser_gate.position.y = 3.85

	if _blackout_timer > 0.0:
		_blackout_timer -= delta
		if _blackout_timer <= 0.0:
			if _vault_hack_timer <= 0.0 and _vip_laser_gate != null:
				_vip_laser_gate.position.y = 3.85
			for cam: Node in get_tree().get_nodes_in_group("cctv_cameras"):
				if cam.has_method("set_powered"):
					cam.call("set_powered", true)
			emit_signal("blackout_triggered", false, Vector3.ZERO)

	if _cart_node != null and _cart_vel.length_squared() > 0.05:
		_cart_node.global_position += _cart_vel * delta
		_cart_vel = _cart_vel.move_toward(Vector3.ZERO, 8.5 * delta)
		if absf(_cart_node.global_position.x) > 10.5:
			_cart_vel.x = -_cart_vel.x * 0.6
		if absf(_cart_node.global_position.z) > 7.8:
			_cart_vel.z = -_cart_vel.z * 0.6

	if _extract_ring != null:
		_extract_ring.rotation.y += delta * 2.0

func _pulse_underlab_tesla() -> void:
	var mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.0, 0.90, 1.0, 0.85), "pulse_speed": 7.0, "fresnel_power": 1.6}
	)
	for cx: float in [-7.6, 7.6]:
		var origin: Vector3 = Vector3(cx, 0.25, 3.8)
		var ring: MeshInstance3D = MeshInstance3D.new()
		ring.mesh = LowPolyMeshKit.make_ring(0.4, 0.72, 14, mat)
		ring.position = origin
		_stage_dynamic_root.add_child(ring)
		var tw: Tween = ring.create_tween()
		tw.tween_property(ring, "scale", Vector3(4.5, 1.0, 4.5), 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(ring.queue_free)
		for node: Node in get_tree().get_nodes_in_group("spies"):
			var sp: Node3D = node as Node3D
			if sp != null and sp.global_position.distance_to(origin) < 2.9 and sp.global_position.y < 1.1:
				if sp.has_method("apply_trap_stun"):
					sp.call("apply_trap_stun", 0.65, Vector3(0.0, 5.2, 0.0), 8.0)

func _make_mat(hex: String, rough: float = 0.88, emit_hex: String = "", emit_energy: float = 1.0, metal: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	if emit_hex != "":
		m.emission_enabled = true
		m.emission = Color(emit_hex)
		m.emission_energy_multiplier = emit_energy
	return m

func _add_signifier(parent: Node3D, text_val: String, pos: Vector3, col: Color) -> void:
	var lbl: Label3D = Label3D.new()
	lbl.text = text_val
	lbl.modulate = col
	lbl.outline_modulate = Color("#080B12")
	lbl.outline_size = 6
	lbl.font_size = 24
	lbl.pixel_size = 0.012
	if active_stage_id == 0:
		lbl.visibility_range_end = 11.5
		lbl.visibility_range_end_margin = 0.5
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = pos
	parent.add_child(lbl)

func _add_static_box(sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var sb: StaticBody3D = StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees = rot_deg
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = LowPolyMeshKit.make_box(sz, mat)
	sb.add_child(mi)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	sb.add_child(cs)
	_stage_dynamic_root.add_child(sb)
	return sb

func _add_visual_box(sz: Vector3, pos: Vector3, mat: Material, parent: Node3D = null, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = LowPolyMeshKit.make_box(sz, mat)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	var host: Node3D = parent if parent != null else _stage_dynamic_root
	host.add_child(mi)
	return mi

# ---------- V15: OVERHEAD 3D MARQUEE SIGN, ATRIUM MEDALLION & ESPRESSO BAR ----------
func _build_venue_marquee(ch: Dictionary, pal: Dictionary) -> void:
	var marquee: Node3D = Node3D.new()
	marquee.name = "StageMarqueeSign"
	marquee.position = Vector3(0.0, 6.2, -8.5)
	var backing: StandardMaterial3D = _make_mat("#0B101A", 0.5, "", 0.0, 0.5)
	var trim_a: StandardMaterial3D = _make_mat(String(pal["trim_a"]), 0.25, String(pal["trim_a"]), 2.2)
	var trim_b: StandardMaterial3D = _make_mat(String(pal["trim_b"]), 0.25, String(pal["trim_b"]), 2.2)
	_add_visual_box(Vector3(9.4, 1.35, 0.35), Vector3.ZERO, backing, marquee)
	_add_visual_box(Vector3(9.6, 0.12, 0.42), Vector3(0.0, 0.72, 0.0), trim_a, marquee)
	_add_visual_box(Vector3(9.6, 0.12, 0.42), Vector3(0.0, -0.72, 0.0), trim_b, marquee)
	var lbl: Label3D = Label3D.new()
	lbl.text = "%s • %s" % [String(ch["code"]), String(ch["title"])]
	lbl.modulate = Color("#FFD080")
	lbl.outline_modulate = Color("#080B12")
	lbl.outline_size = 10
	lbl.font_size = 46
	lbl.pixel_size = 0.015
	lbl.position = Vector3(0.0, 0.0, 0.26)
	marquee.add_child(lbl)
	_stage_dynamic_root.add_child(marquee)

func _build_atrium_medallion(pal: Dictionary) -> void:
	var med: Node3D = Node3D.new()
	med.name = "AtriumMedallion"
	med.position = Vector3(0.0, 0.06, 2.2)
	var scan_mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(String(pal["trim_a"])), "pulse_speed": 2.0, "fresnel_power": 1.6}
	)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = LowPolyMeshKit.make_ring(2.15, 2.48, 18, scan_mat)
	med.add_child(ring)
	var inner: MeshInstance3D = MeshInstance3D.new()
	inner.mesh = LowPolyMeshKit.make_ring(1.25, 1.48, 12, _make_mat(String(pal["accent"]), 0.35, "", 0.0, 0.7))
	med.add_child(inner)
	_stage_dynamic_root.add_child(med)
	_animated_props.append({"node": med, "axis": "y", "speed": 0.45})

func _build_espresso_bar(pos: Vector3, pal: Dictionary) -> void:
	var bar: Area3D = Area3D.new()
	bar.name = "SpyEspressoBar"
	bar.position = pos
	var wood: StandardMaterial3D = _make_mat("#3D271C", 0.78)
	var brass: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.35, "", 0.0, 0.6)
	var em: StandardMaterial3D = _make_mat("#2BFF88", 0.22, "#2BFF88", 2.4)
	_add_visual_box(Vector3(2.0, 1.05, 1.0), Vector3(0.0, 0.525, 0.0), wood, bar)
	_add_visual_box(Vector3(2.1, 0.10, 1.1), Vector3(0.0, 1.06, 0.0), brass, bar)
	_espresso_cup = MeshInstance3D.new()
	_espresso_cup.mesh = LowPolyMeshKit.make_tapered_prism(0.24, 0.30, 0.42, 8, em)
	_espresso_cup.position = Vector3(0.0, 1.38, 0.0)
	bar.add_child(_espresso_cup)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.45
	cs.shape = sph
	bar.add_child(cs)
	_add_signifier(bar, "ESPRESSO +35 HP", Vector3(0.0, 2.05, 0.0), Color("#2BFF88"))
	bar.body_entered.connect(func(b: Node3D) -> void:
		if _espresso_ready and b.is_in_group("spies") and b.has_method("heal_spy"):
			_espresso_ready = false
			_espresso_timer = 16.0
			if _espresso_cup != null:
				_espresso_cup.visible = false
			b.call("heal_spy", 35.0, 4.5)
			emit_signal("espresso_collected", b, bar.global_position)
	)
	_stage_dynamic_root.add_child(bar)

func _build_shared_core(ch: Dictionary, pal: Dictionary) -> void:
	var wall_col: String = String(pal["wall"])
	var trim_a_hex: String = String(pal["trim_a"])
	var trim_b_hex: String = String(pal["trim_b"])
	var carpet_hex: String = String(pal["carpet"])
	var accent_hex: String = String(pal["accent"])

	var wall_mat: ShaderMaterial = LowPolyMeshKit.make_orm_material(
		LowPolyMeshKit.make_checker_texture(Color(wall_col), Color(wall_col).lightened(0.09), 4),
		0.92, 0.72, 0.16
	)
	var carpet_mat: StandardMaterial3D = _make_mat(carpet_hex, 0.94)
	var accent_mat: StandardMaterial3D = _make_mat(accent_hex, 0.38, "", 0.0, 0.52)
	var trim_a: StandardMaterial3D = _make_mat(trim_a_hex, 0.28, trim_a_hex, 2.0)
	var trim_b: StandardMaterial3D = _make_mat(trim_b_hex, 0.28, trim_b_hex, 2.0)
	var amber_glow: StandardMaterial3D = _make_mat("#FF9F1C", 0.30, "#FF9F1C", 2.2)
	var emerald_glow: StandardMaterial3D = _make_mat("#2BFF88", 0.28, "#2BFF88", 2.2)
	var wood_dark: StandardMaterial3D = _make_mat("#4A3222", 0.82)

	var scan_emerald: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.17, 1.0, 0.53, 0.88), "pulse_speed": 3.0, "fresnel_power": 1.8}
	)
	var scan_a: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(trim_a_hex), "pulse_speed": 2.6, "fresnel_power": 2.0}
	)
	var scan_b: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(trim_b_hex), "pulse_speed": 2.9, "fresnel_power": 2.0}
	)

	_add_static_box(Vector3(0.5, 5.4, 18.0), Vector3(-12.0, 2.7, 0.0), wall_mat)
	_add_static_box(Vector3(0.5, 5.4, 18.0), Vector3(12.0, 2.7, 0.0), wall_mat)
	_add_static_box(Vector3(24.0, 0.9, 0.5), Vector3(0.0, 0.45, 9.0), wall_mat)
	_add_static_box(Vector3(10.0, 0.04, 14.0), Vector3(0.0, 0.02, 0.5), carpet_mat)
	_add_static_box(Vector3(10.3, 0.02, 14.3), Vector3(0.0, 0.01, 0.5), accent_mat)

	_add_static_box(Vector3(0.08, 0.12, 17.6), Vector3(-11.72, 1.45, 0.0), trim_a)
	_add_static_box(Vector3(0.08, 0.12, 17.6), Vector3(11.72, 1.45, 0.0), trim_b)

	_add_static_box(Vector3(20.6, 0.35, 5.2), Vector3(-1.4, 2.6, -6.2), wall_mat)
	_add_static_box(Vector3(20.6, 0.09, 0.12), Vector3(-1.4, 2.66, -3.56), trim_a)
	_add_static_box(Vector3(8.4, 0.95, 0.16), Vector3(-7.5, 3.25, -3.65), accent_mat)
	_add_static_box(Vector3(5.8, 0.95, 0.16), Vector3(5.6, 3.25, -3.65), accent_mat)
	_add_static_box(Vector3(0.32, 2.5, 3.2), Vector3(-2.3, 3.95, -7.1), accent_mat)
	_add_static_box(Vector3(0.32, 2.5, 3.2), Vector3(2.3, 3.95, -7.1), accent_mat)
	_vip_laser_gate = _add_static_box(Vector3(4.3, 2.2, 0.16), Vector3(0.0, 3.85, -5.5), trim_b)
	if active_stage_id == 0:
		var gate_visual := _vip_laser_gate.get_child(0) as MeshInstance3D
		gate_visual.mesh = _gala.laser_grid(trim_b)

	# At the hotel the balcony lies north (-Z). The upper landing must face it.
	var incline := Vector3(28.0 if active_stage_id == 0 else -28.0, 0.0, 0.0)
	_add_static_box(Vector3(3.4, 0.3, 5.6), Vector3(0.0, 1.3, -1.2), carpet_mat, incline)
	_add_static_box(Vector3(0.18, 0.8, 5.6), Vector3(-1.75, 1.65, -1.2), accent_mat, incline)
	_add_static_box(Vector3(0.18, 0.8, 5.6), Vector3(1.75, 1.65, -1.2), accent_mat, incline)
	_add_static_box(Vector3(0.09, 0.09, 5.6), Vector3(-1.52, 1.48, -1.2), trim_a, incline)
	_add_static_box(Vector3(0.09, 0.09, 5.6), Vector3(1.52, 1.48, -1.2), trim_b, incline)

	_add_static_box(Vector3(3.8, 1.15, 1.3), Vector3(-6.2, 0.575, -1.2), wood_dark)
	_add_static_box(Vector3(3.86, 0.10, 1.36), Vector3(-6.2, 1.16, -1.2), accent_mat)
	_add_static_box(Vector3(3.6, 0.08, 0.08), Vector3(-6.2, 0.65, -0.52), trim_b)
	_build_hack_terminal(Vector3(-6.2, 1.25, -1.0), trim_a)

	_build_blackout_fusebox(Vector3(11.3, 1.2, 1.2), amber_glow)
	_build_extraction_pad(Vector3(-5.8, 2.82, -6.4), scan_emerald, emerald_glow, String(ch["extraction_name"]).to_upper())
	_build_laundry_chute(Vector3(-10.8, 2.82, -5.2), Vector3(-10.2, 0.1, 6.2), trim_b, accent_mat)
	_build_boss_overload_pad(Vector3(0.0, 0.06, 7.2), scan_a)
	_build_moving_elevator(Vector3(10.3, 0.12, -5.8), accent_mat, trim_a)
	_build_chandelier_trap(Vector3(0.0, 5.2, 2.6), Vector3(-3.2, 2.8, -3.9), accent_mat, amber_glow)
	_build_room_service_cart(_cart_start_pos, accent_mat, amber_glow)
	_build_teleporter_pair(Vector3(-9.8, 0.06, 6.8), Vector3(6.8, 2.82, -6.8), scan_a, scan_b)

# ---------- STAGE 0: HOTEL HAVOC (ART DECO + SKYLINE + GRAND NEON PIANO) ----------
func _build_hotel_havoc_area(pal: Dictionary) -> void:
	var wall_mat: StandardMaterial3D = _make_mat(String(pal["wall"]), 0.90)
	var brass: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.38, "", 0.0, 0.55)
	var cyan: StandardMaterial3D = _make_mat("#2CE6FF", 0.25, "#2CE6FF", 2.0)
	var mag: StandardMaterial3D = _make_mat("#FF2FA6", 0.25, "#FF2FA6", 2.0)
	var wind_palm: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"albedo_tint": Color("#24A876"), "wind_strength": 0.11, "wind_speed": 1.9}
	)

	for px: float in [-5.2, 5.2]:
		_build_fluted_pillar(Vector3(px, 2.5, 3.2), wall_mat, brass, cyan if px < 0.0 else mag)
	for palm_pos: Vector3 in [Vector3(-9.8, 0.0, -0.5), Vector3(9.8, 0.0, -0.5), Vector3(-10.2, 0.0, 7.2), Vector3(10.2, 0.0, 7.2)]:
		_build_lobby_palm(palm_pos, brass, wind_palm)

	# Interactive Grand Neon Piano lure prop
	var piano: Area3D = Area3D.new()
	piano.name = "GrandNeonPiano"
	piano.position = Vector3(-8.2, 0.0, 4.2)
	_gala.add_lobby(_stage_dynamic_root, piano.position)
	_add_visual_box(Vector3(1.9, 0.049, 0.04), Vector3(0, 0.81, 0.6), mag, piano)
	var pcs: CollisionShape3D = CollisionShape3D.new()
	var psph: SphereShape3D = SphereShape3D.new()
	psph.radius = 1.45
	pcs.shape = psph
	piano.add_child(pcs)
	_add_signifier(piano, "PIANO LURE!", Vector3(0.0, 1.65, 0.0), Color("#2CE6FF"))
	piano.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and _piano_cooldown <= 0.0:
			_piano_cooldown = 4.0
			emit_signal("piano_played", b, piano.global_position)
	)
	_stage_dynamic_root.add_child(piano)

	for i: int in HotelGala.SKYLINE.size():
		var tx: float = -12.0 + float(i) * 4.0
		var th: float = HotelGala.SKYLINE[i]
		_add_visual_box(Vector3(2.8, th, 1.4), Vector3(tx, th * 0.5 - 1.5, -13.5), _make_mat("#0F1726", 0.85))
		_add_visual_box(Vector3(2.9, 0.22, 1.5), Vector3(tx, th - 1.8, -13.5), cyan if i % 2 == 0 else mag)

# ---------- STAGE 1: CLOCKWORK UNDERLAB (REACTOR + TESLA + CRYO-VENT PAD) ----------
func _build_underlab_area(pal: Dictionary) -> void:
	var steel: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.42, "", 0.0, 0.72)
	var cyan: StandardMaterial3D = _make_mat("#00E5FF", 0.25, "#00E5FF", 2.3)
	var amber: StandardMaterial3D = _make_mat("#FF9F1C", 0.25, "#FF9F1C", 2.2)
	var wind_moss: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"albedo_tint": Color("#1FE0B2"), "wind_strength": 0.08, "wind_speed": 2.4}
	)
	var core_scan: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.0, 0.90, 1.0, 0.85), "pulse_speed": 4.2, "fresnel_power": 1.6}
	)

	for vp: Vector3 in [Vector3(-10.2, 1.8, -1.8), Vector3(10.2, 1.8, -1.8), Vector3(-10.2, 1.8, 4.2), Vector3(10.2, 1.8, 4.2)]:
		var vat: MeshInstance3D = MeshInstance3D.new()
		vat.mesh = LowPolyMeshKit.make_tapered_prism(0.55, 0.55, 3.4, 8, core_scan)
		vat.position = vp
		_stage_dynamic_root.add_child(vat)
		_add_visual_box(Vector3(1.3, 0.35, 1.3), vp + Vector3(0, -1.65, 0), steel)
		_add_visual_box(Vector3(1.3, 0.35, 1.3), vp + Vector3(0, 1.65, 0), steel)

	for tx: float in [-7.6, 7.6]:
		var coil: MeshInstance3D = MeshInstance3D.new()
		coil.mesh = LowPolyMeshKit.make_tapered_prism(0.32, 0.16, 2.5, 6, steel)
		coil.position = Vector3(tx, 1.25, 3.8)
		_stage_dynamic_root.add_child(coil)
		var orb: MeshInstance3D = MeshInstance3D.new()
		orb.mesh = LowPolyMeshKit.make_octa_sphere(0.38, 0.72, 3, 8, cyan)
		orb.position = Vector3(tx, 2.65, 3.8)
		_stage_dynamic_root.add_child(orb)
		_add_signifier(orb, "TESLA!", Vector3(0, 0.85, 0), Color("#00E5FF"))

	# Interactive Cryo-Vent Launch Pad to Mezzanine
	var vent: Area3D = Area3D.new()
	vent.name = "CryoVentPad"
	vent.position = Vector3(-7.6, 0.08, -2.5)
	var vm: MeshInstance3D = MeshInstance3D.new()
	vm.mesh = LowPolyMeshKit.make_tapered_prism(1.0, 0.9, 0.16, 10, core_scan)
	vent.add_child(vm)
	var vcs: CollisionShape3D = CollisionShape3D.new()
	var vsph: SphereShape3D = SphereShape3D.new()
	vsph.radius = 1.05
	vcs.shape = vsph
	vent.add_child(vcs)
	_add_signifier(vent, "VENT BOOST ▲", Vector3(0.0, 0.95, 0.0), Color("#00E5FF"))
	vent.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and b is CharacterBody3D:
			var cb: CharacterBody3D = b as CharacterBody3D
			cb.velocity.y = 14.2
			emit_signal("vent_boosted", cb, vent.global_position)
	)
	_stage_dynamic_root.add_child(vent)

	var reactor: MeshInstance3D = MeshInstance3D.new()
	reactor.mesh = LowPolyMeshKit.make_ring(2.1, 2.9, 14, amber)
	reactor.position = Vector3(0.0, 6.2, -10.5)
	reactor.rotation.x = deg_to_rad(90.0)
	_stage_dynamic_root.add_child(reactor)
	_animated_props.append({"node": reactor, "axis": "z", "speed": 1.4})

	_build_lobby_palm(Vector3(-9.6, 0.0, 7.4), steel, wind_moss)
	_build_lobby_palm(Vector3(9.6, 0.0, 7.4), steel, wind_moss)

# ---------- STAGE 2: NEON ORIENT EXPRESS (PARALLAX + EMERGENCY BRAKE LEVER) ----------
func _build_orient_express_area(pal: Dictionary) -> void:
	var brass: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.35, "", 0.0, 0.62)
	var gold: StandardMaterial3D = _make_mat("#FFD080", 0.28, "#FFD080", 2.0)
	var mag: StandardMaterial3D = _make_mat("#FF2FA6", 0.28, "#FF2FA6", 2.0)
	var red_mat: StandardMaterial3D = _make_mat("#FF3B30", 0.25, "#FF3B30", 2.3)
	var wood: StandardMaterial3D = _make_mat("#3B1E1A", 0.78)
	var wind_plant: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"albedo_tint": Color("#2EBD78"), "wind_strength": 0.14, "wind_speed": 3.8}
	)

	for ax: float in [-8.0, -2.5, 2.5, 8.0]:
		_add_visual_box(Vector3(0.45, 5.4, 0.55), Vector3(ax, 2.7, 8.6), wood)
		_add_visual_box(Vector3(0.55, 0.35, 17.6), Vector3(ax, 5.45, 0.0), brass)

	for lx: float in [-5.2, 5.2]:
		_build_fluted_pillar(Vector3(lx, 2.5, 3.2), wood, brass, gold)

	# Interactive Emergency Brake Lever
	var brake: Area3D = Area3D.new()
	brake.name = "EmergencyBrakeLever"
	brake.position = Vector3(8.2, 0.0, 3.6)
	_add_visual_box(Vector3(0.7, 0.6, 0.7), Vector3(0.0, 0.3, 0.0), brass, brake)
	var lever: MeshInstance3D = _add_visual_box(Vector3(0.14, 1.15, 0.14), Vector3(0.0, 1.0, 0.0), red_mat, brake, Vector3(0, 0, -22))
	var bcs: CollisionShape3D = CollisionShape3D.new()
	var bsph: SphereShape3D = SphereShape3D.new()
	bsph.radius = 1.25
	bcs.shape = bsph
	brake.add_child(bcs)
	_add_signifier(lever, "BRAKE JOLT!", Vector3(0.0, 0.95, 0.0), Color("#FF3B30"))
	brake.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and _brake_cooldown <= 0.0:
			_brake_cooldown = 10.0
			for other: Node in get_tree().get_nodes_in_group("spies"):
				var sp: Node3D = other as Node3D
				if sp != null and sp != b and not bool(sp.get("is_sneaking_input")) and sp.has_method("apply_trap_stun"):
					sp.call("apply_trap_stun", 1.1, Vector3(-9.0, 5.5, 0.0), 12.0)
			emit_signal("train_brake_pulled", b, brake.global_position)
	)
	_stage_dynamic_root.add_child(brake)

	for i: int in range(12):
		var spire: Node3D = Node3D.new()
		spire.position = Vector3(-18.0 + float(i) * 3.2, 0.0, -12.6 - float(i % 2) * 2.2)
		var h: float = 4.5 + float((i * 3) % 7)
		_add_visual_box(Vector3(1.1, h, 1.0), Vector3(0.0, h * 0.5 - 1.2, 0.0), _make_mat("#160F1C", 0.9), spire)
		_add_visual_box(Vector3(1.2, 0.22, 1.1), Vector3(0.0, h - 1.4, 0.0), mag if i % 2 == 0 else gold, spire)
		_stage_dynamic_root.add_child(spire)
		_parallax_nodes.append(spire)

	_build_lobby_palm(Vector3(-9.8, 0.0, -0.5), brass, wind_plant)
	_build_lobby_palm(Vector3(9.8, 0.0, -0.5), brass, wind_plant)

# ---------- STAGE 3: FUNHOUSE MIRAGE (FERRIS WHEEL + CAROUSEL + BUMPERS) ----------
func _build_carnival_area(pal: Dictionary) -> void:
	var cyan: StandardMaterial3D = _make_mat("#2CE6FF", 0.25, "#2CE6FF", 2.2)
	var yellow: StandardMaterial3D = _make_mat("#FFE066", 0.25, "#FFE066", 2.1)
	var mag: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.25, String(pal["accent"]), 2.3)
	var wind_ribbon: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"albedo_tint": Color("#FF4FB8"), "wind_strength": 0.16, "wind_speed": 3.0}
	)

	var wheel_pivot: Node3D = Node3D.new()
	wheel_pivot.position = Vector3(0.0, 6.4, -12.8)
	var rim: MeshInstance3D = MeshInstance3D.new()
	rim.mesh = LowPolyMeshKit.make_ring(4.2, 4.7, 16, cyan)
	rim.rotation.x = deg_to_rad(90.0)
	wheel_pivot.add_child(rim)
	for gi: int in range(8):
		var a: float = TAU * float(gi) / 8.0
		var gondola: MeshInstance3D = MeshInstance3D.new()
		gondola.mesh = LowPolyMeshKit.make_box(Vector3(0.75, 0.75, 0.65), yellow if gi % 2 == 0 else mag)
		gondola.position = Vector3(cos(a) * 4.4, sin(a) * 4.4, 0.0)
		wheel_pivot.add_child(gondola)
	_stage_dynamic_root.add_child(wheel_pivot)
	_animated_props.append({"node": wheel_pivot, "axis": "z", "speed": 0.55})

	# Rotating Central Neon Carousel Ring
	var carousel: MeshInstance3D = MeshInstance3D.new()
	carousel.name = "NeonCarouselRing"
	carousel.mesh = LowPolyMeshKit.make_ring(2.8, 3.3, 16, yellow)
	carousel.position = Vector3(0.0, 0.10, 2.2)
	_stage_dynamic_root.add_child(carousel)
	_animated_props.append({"node": carousel, "axis": "y", "speed": -1.2})

	for bx: float in [-5.8, 5.8]:
		var bumper: Area3D = Area3D.new()
		bumper.name = "CarnivalBumper"
		bumper.position = Vector3(bx, 0.0, 3.2)
		var bm: MeshInstance3D = MeshInstance3D.new()
		bm.mesh = LowPolyMeshKit.make_tapered_prism(0.88, 1.08, 1.65, 8, mag)
		bm.position.y = 0.825
		bumper.add_child(bm)
		var cap: MeshInstance3D = MeshInstance3D.new()
		cap.mesh = LowPolyMeshKit.make_tapered_prism(1.12, 0.35, 0.38, 8, yellow)
		cap.position.y = 1.78
		bumper.add_child(cap)
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sph: SphereShape3D = SphereShape3D.new()
		sph.radius = 1.25
		cs.shape = sph
		bumper.add_child(cs)
		_add_signifier(bumper, "BOUNCE +25!", Vector3(0.0, 2.35, 0.0), Color("#FFE066"))
		bumper.body_entered.connect(func(b: Node3D) -> void:
			if b.is_in_group("spies") and b is CharacterBody3D:
				var cb: CharacterBody3D = b as CharacterBody3D
				var push: Vector3 = (cb.global_position - bumper.global_position).normalized()
				cb.velocity = Vector3(push.x * 11.5, 11.5, push.z * 11.5)
				emit_signal("bumper_bounced", cb, bumper.global_position)
		)
		_stage_dynamic_root.add_child(bumper)

	for pp: Vector3 in [Vector3(-9.8, 0.0, -0.5), Vector3(9.8, 0.0, -0.5)]:
		_build_lobby_palm(pp, yellow, wind_ribbon)

# ---------- STAGE 4: AEGIS SKY-VAULT HQ (HOLO GLOBE + ORBITAL LASER SWEEP) ----------
func _build_skyvault_hq_area(pal: Dictionary) -> void:
	var obsidian: StandardMaterial3D = _make_mat("#0B0F18", 0.35, "", 0.0, 0.65)
	var gold: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.30, "#F5C542", 1.1, 0.80)
	var cyan: StandardMaterial3D = _make_mat("#2CE6FF", 0.25, "#2CE6FF", 2.2)
	var laser_mat: StandardMaterial3D = _make_mat("#FF3B30", 0.2, "#FF3B30", 2.8)
	var globe_scan: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.17, 0.90, 1.0, 0.72), "pulse_speed": 2.4, "fresnel_power": 1.6}
	)
	var wind_holo: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"albedo_tint": Color("#2CE6FF"), "wind_strength": 0.07, "wind_speed": 2.0}
	)

	var globe: MeshInstance3D = MeshInstance3D.new()
	globe.mesh = LowPolyMeshKit.make_octa_sphere(2.8, 5.6, 5, 10, globe_scan)
	globe.position = Vector3(0.0, 6.2, -11.4)
	_stage_dynamic_root.add_child(globe)
	_animated_props.append({"node": globe, "axis": "y", "speed": 0.65})

	var orbit_ring: MeshInstance3D = MeshInstance3D.new()
	orbit_ring.mesh = LowPolyMeshKit.make_ring(3.2, 3.55, 16, gold)
	orbit_ring.position = Vector3(0.0, 6.2, -11.4)
	orbit_ring.rotation_degrees = Vector3(22.0, 0.0, 14.0)
	_stage_dynamic_root.add_child(orbit_ring)
	_animated_props.append({"node": orbit_ring, "axis": "y", "speed": -1.1})

	# Interactive Jumpable/Dashable Orbital Floor Laser Sweep
	var sweep_pivot: Node3D = Node3D.new()
	sweep_pivot.name = "OrbitalLaserSweep"
	sweep_pivot.position = Vector3(0.0, 0.45, 2.2)
	var bar_area: Area3D = Area3D.new()
	bar_area.position = Vector3(3.2, 0.0, 0.0)
	var bmesh: MeshInstance3D = MeshInstance3D.new()
	bmesh.mesh = LowPolyMeshKit.make_box(Vector3(5.8, 0.14, 0.14), laser_mat)
	bar_area.add_child(bmesh)
	var bcs: CollisionShape3D = CollisionShape3D.new()
	var bbs: BoxShape3D = BoxShape3D.new()
	bbs.size = Vector3(5.8, 0.45, 0.28)
	bcs.shape = bbs
	bar_area.add_child(bcs)
	bar_area.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and b.has_method("apply_trap_stun"):
			b.call("apply_trap_stun", 0.9, Vector3(0.0, 6.8, 0.0), 15.0)
	)
	sweep_pivot.add_child(bar_area)
	_stage_dynamic_root.add_child(sweep_pivot)
	_animated_props.append({"node": sweep_pivot, "axis": "y", "speed": 0.95})

	for mx: float in [-5.2, 5.2]:
		_build_fluted_pillar(Vector3(mx, 2.5, 3.2), obsidian, gold, cyan)
	for sx: float in [-10.0, 10.0]:
		_add_visual_box(Vector3(0.95, 4.6, 1.6), Vector3(sx, 2.3, -2.0), obsidian)
		_add_visual_box(Vector3(1.02, 0.16, 1.68), Vector3(sx, 3.2, -2.0), gold)
		_add_visual_box(Vector3(1.02, 0.16, 1.68), Vector3(sx, 1.8, -2.0), cyan)

	_build_lobby_palm(Vector3(-9.8, 0.0, 7.2), gold, wind_holo)
	_build_lobby_palm(Vector3(9.8, 0.0, 7.2), gold, wind_holo)

func _build_fluted_pillar(pos: Vector3, shaft_mat: Material, cap_mat: Material, ring_mat: Material) -> void:
	var p_sb: StaticBody3D = StaticBody3D.new()
	p_sb.position = pos
	var shaft: MeshInstance3D = MeshInstance3D.new()
	shaft.mesh = LowPolyMeshKit.make_tapered_prism(0.54, 0.48, 5.0, 8, shaft_mat)
	p_sb.add_child(shaft)
	var cap: MeshInstance3D = MeshInstance3D.new()
	cap.mesh = LowPolyMeshKit.make_tapered_prism(0.50, 0.68, 0.42, 8, cap_mat)
	cap.position.y = 2.30
	p_sb.add_child(cap)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = LowPolyMeshKit.make_tapered_prism(0.56, 0.56, 0.14, 8, ring_mat)
	ring.position.y = -0.7
	p_sb.add_child(ring)
	var pcs: CollisionShape3D = CollisionShape3D.new()
	var pbs: BoxShape3D = BoxShape3D.new()
	pbs.size = Vector3(0.98, 5.0, 0.98)
	pcs.shape = pbs
	p_sb.add_child(pcs)
	_stage_dynamic_root.add_child(p_sb)

func _build_lobby_palm(pos: Vector3, brass_mat: Material, wind_mat: Material) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	var pot: MeshInstance3D = MeshInstance3D.new()
	pot.mesh = LowPolyMeshKit.make_tapered_prism(0.32, 0.44, 0.65, 6, brass_mat)
	pot.position.y = 0.325
	root.add_child(pot)
	for i: int in range(6):
		var frond: MeshInstance3D = MeshInstance3D.new()
		frond.mesh = LowPolyMeshKit.make_palm_frond(0.95, 0.24, wind_mat)
		frond.position.y = 0.68
		frond.rotation.y = TAU * float(i) / 6.0
		frond.rotation.x = deg_to_rad(24.0)
		root.add_child(frond)
	_stage_dynamic_root.add_child(root)

func _spawn_secret_dossier(ch: Dictionary) -> void:
	_dossier_pickup = SecretDossierPickup.new()
	_dossier_pickup.name = "SecretDossierPickup"
	_dossier_pickup.lore_id = String(ch.get("lore_id", "lore_hotel_guestbook"))
	_dossier_pickup.lore_title = String(ch.get("lore_title", "Secret Dossier"))
	_dossier_pickup.position = ch.get("dossier_pos", Vector3(-1.2, 3.3, -6.2))
	_dossier_pickup.dossier_collected.connect(func(spy: Node3D, lid: String, ltitle: String, pos: Vector3) -> void:
		emit_signal("dossier_collected", spy, lid, ltitle, pos)
	)
	_stage_dynamic_root.add_child(_dossier_pickup)

func _build_laundry_chute(top_pos: Vector3, basket_pos: Vector3, mag_mat: Material, brass_mat: Material) -> void:
	var chute: Area3D = Area3D.new()
	chute.name = "MezzanineLaundryChute"
	chute.position = top_pos
	var hatch: MeshInstance3D = MeshInstance3D.new()
	hatch.mesh = LowPolyMeshKit.make_tapered_prism(0.65, 0.72, 0.55, 8, mag_mat)
	chute.add_child(hatch)
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.95
	col.shape = sph
	chute.add_child(col)
	_add_signifier(chute, "CHUTE", Vector3(0.0, 0.95, 0.0), Color("#FF2FA6"))
	_stage_dynamic_root.add_child(chute)

	_add_static_box(Vector3(1.3, 0.55, 1.3), basket_pos + Vector3(0, 0.25, 0), brass_mat)
	chute.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies"):
			b.global_position = basket_pos + Vector3(0, 0.65, 0)
			var disg: Node = b.get_node_or_null("DisguiseSystem")
			if disg != null and disg.has_method("set_disguise"):
				disg.call("set_disguise", 1)
			emit_signal("laundry_chute_used", b, basket_pos)
	)

func _build_boss_overload_pad(pos: Vector3, scan_mat: Material) -> void:
	var pad: Area3D = Area3D.new()
	pad.name = "BossOverloadPad"
	pad.position = pos
	var pm: MeshInstance3D = MeshInstance3D.new()
	pm.mesh = LowPolyMeshKit.make_tapered_prism(1.05, 0.95, 0.14, 10, scan_mat)
	pad.add_child(pm)
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.05
	col.shape = sph
	pad.add_child(col)
	_add_signifier(pad, "OVERLOAD", Vector3(0.0, 0.85, 0.0), Color("#2CE6FF"))
	pad.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies"):
			emit_signal("boss_pad_triggered", b, pos)
	)
	_stage_dynamic_root.add_child(pad)

func _build_blackout_fusebox(pos: Vector3, amber_mat: Material) -> void:
	var fuse: Area3D = Area3D.new()
	fuse.name = "BlackoutFusebox"
	fuse.position = pos
	var bm: MeshInstance3D = MeshInstance3D.new()
	bm.mesh = LowPolyMeshKit.make_box(Vector3(0.35, 0.95, 0.75), amber_mat)
	fuse.add_child(bm)
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.6
	col.shape = sph
	fuse.add_child(col)
	_add_signifier(fuse, "FUSEBOX", Vector3(-0.3, 1.05, 0.0), Color("#FF9F1C"))
	fuse.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and _blackout_timer <= 0.5:
			_blackout_timer = 10.0
			if _vip_laser_gate != null:
				_vip_laser_gate.position.y = -5.0
			for cam: Node in get_tree().get_nodes_in_group("cctv_cameras"):
				if cam.has_method("set_powered"):
					cam.call("set_powered", false)
			emit_signal("blackout_triggered", true, pos)
	)
	_stage_dynamic_root.add_child(fuse)

func _build_extraction_pad(pos: Vector3, scan_emerald: Material, emerald_mat: Material, label_txt: String) -> void:
	extraction_pad = Area3D.new()
	extraction_pad.name = "ExtractionPad"
	extraction_pad.position = pos
	_extract_ring = MeshInstance3D.new()
	_extract_ring.mesh = LowPolyMeshKit.make_ring(0.95, 1.55, 16, scan_emerald)
	_extract_ring.position.y = 0.05
	extraction_pad.add_child(_extract_ring)
	var h_bar: MeshInstance3D = MeshInstance3D.new()
	h_bar.mesh = LowPolyMeshKit.make_box(Vector3(0.85, 0.04, 0.14), emerald_mat)
	h_bar.position.y = 0.03
	extraction_pad.add_child(h_bar)
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.45
	col.shape = sph
	extraction_pad.add_child(col)
	_add_signifier(extraction_pad, label_txt, Vector3(0.0, 1.25, 0.0), Color("#2BFF88"))
	extraction_pad.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies"):
			emit_signal("extraction_entered", b, pos)
	)
	_stage_dynamic_root.add_child(extraction_pad)

func _build_extraction_vehicle(stage_id: int, pos: Vector3, pal: Dictionary) -> void:
	var brass_mat: StandardMaterial3D = _make_mat(String(pal["accent"]), 0.35, "", 0.0, 0.6)
	var emerald_mat: StandardMaterial3D = _make_mat("#2BFF88", 0.25, "#2BFF88", 2.2)
	var cyan_mat: StandardMaterial3D = _make_mat(String(pal["trim_a"]), 0.25, String(pal["trim_a"]), 2.0)

	_escape_chopper = Node3D.new()
	_escape_chopper.position = Vector3(pos.x, 9.5, pos.z)
	_escape_chopper.visible = false

	match stage_id:
		1:
			var pod: MeshInstance3D = MeshInstance3D.new()
			pod.mesh = LowPolyMeshKit.make_tapered_prism(0.85, 0.55, 2.2, 8, brass_mat)
			_escape_chopper.add_child(pod)
			_chopper_rotor = MeshInstance3D.new()
			_chopper_rotor.mesh = LowPolyMeshKit.make_tapered_prism(0.18, 0.85, 0.9, 6, emerald_mat)
			_chopper_rotor.position.y = -1.3
			_escape_chopper.add_child(_chopper_rotor)
		3:
			var basket: MeshInstance3D = MeshInstance3D.new()
			basket.mesh = LowPolyMeshKit.make_box(Vector3(1.1, 0.75, 1.1), brass_mat)
			_escape_chopper.add_child(basket)
			var env: MeshInstance3D = MeshInstance3D.new()
			env.mesh = LowPolyMeshKit.make_octa_sphere(1.5, 2.4, 5, 10, cyan_mat)
			env.position.y = 2.0
			_escape_chopper.add_child(env)
		4:
			var body: MeshInstance3D = MeshInstance3D.new()
			body.mesh = LowPolyMeshKit.make_box(Vector3(1.2, 0.45, 3.0), brass_mat)
			_escape_chopper.add_child(body)
			var wing: MeshInstance3D = MeshInstance3D.new()
			wing.mesh = LowPolyMeshKit.make_tapered_prism(2.1, 0.2, 0.14, 3, emerald_mat)
			wing.position.y = 0.08
			_escape_chopper.add_child(wing)
		_:
			var cabin: MeshInstance3D = MeshInstance3D.new()
			cabin.mesh = LowPolyMeshKit.make_box(Vector3(1.55, 0.95, 2.25), brass_mat)
			_escape_chopper.add_child(cabin)
			var canopy: MeshInstance3D = MeshInstance3D.new()
			canopy.mesh = LowPolyMeshKit.make_tapered_prism(0.72, 0.45, 0.92, 6, cyan_mat)
			canopy.rotation.x = deg_to_rad(90.0)
			canopy.position = Vector3(0.0, 0.05, 1.22)
			_escape_chopper.add_child(canopy)
			var tail: MeshInstance3D = MeshInstance3D.new()
			tail.mesh = LowPolyMeshKit.make_box(Vector3(0.32, 0.32, 2.15), brass_mat)
			tail.position = Vector3(0.0, 0.22, -2.05)
			_escape_chopper.add_child(tail)
			_chopper_rotor = MeshInstance3D.new()
			_chopper_rotor.mesh = LowPolyMeshKit.make_box(Vector3(4.2, 0.05, 0.26), emerald_mat)
			_chopper_rotor.position.y = 0.80
			_escape_chopper.add_child(_chopper_rotor)
			_chopper_tail_rotor = MeshInstance3D.new()
			_chopper_tail_rotor.mesh = LowPolyMeshKit.make_box(Vector3(0.06, 0.82, 0.12), emerald_mat)
			_chopper_tail_rotor.position = Vector3(0.18, 0.62, -3.0)
			_escape_chopper.add_child(_chopper_tail_rotor)

	_stage_dynamic_root.add_child(_escape_chopper)

func _build_moving_elevator(pos: Vector3, brass: Material, neon_cyan: Material) -> void:
	_add_static_box(Vector3(0.18, 5.4, 0.18), Vector3(pos.x - 1.2, 2.7, pos.z - 1.2), brass)
	_add_static_box(Vector3(0.18, 5.4, 0.18), Vector3(pos.x + 1.2, 2.7, pos.z - 1.2), brass)
	elevator_platform = AnimatableBody3D.new()
	elevator_platform.position = pos
	var plat_mesh: MeshInstance3D = MeshInstance3D.new()
	plat_mesh.mesh = LowPolyMeshKit.make_box(Vector3(2.3, 0.24, 2.3), brass)
	elevator_platform.add_child(plat_mesh)
	var rim: MeshInstance3D = MeshInstance3D.new()
	rim.mesh = LowPolyMeshKit.make_box(Vector3(2.36, 0.08, 2.36), neon_cyan)
	rim.position.y = 0.12
	elevator_platform.add_child(rim)
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.3, 0.24, 2.3)
	col.shape = shape
	elevator_platform.add_child(col)
	_stage_dynamic_root.add_child(elevator_platform)

func _build_hack_terminal(pos: Vector3, neon_cyan: Material) -> void:
	var term: Area3D = Area3D.new()
	term.name = "ReceptionHackTerminal"
	term.position = pos
	var screen: MeshInstance3D = MeshInstance3D.new()
	screen.mesh = LowPolyMeshKit.make_box(Vector3(0.65, 0.45, 0.12), neon_cyan)
	term.add_child(screen)
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.65
	col.shape = sph
	term.add_child(col)
	_add_signifier(term, "HACK VAULT", Vector3(0.0, 0.72, 0.0), Color("#2CE6FF"))
	term.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and _vault_hack_timer <= 0.5:
			_vault_hack_timer = 8.0
			if _vip_laser_gate != null:
				_vip_laser_gate.position.y = -5.0
			emit_signal("vault_hacked", b, Vector3(-6.2, 1.5, -1.0))
	)
	_stage_dynamic_root.add_child(term)

func _build_chandelier_trap(chand_pos: Vector3, lever_pos: Vector3, brass: Material, amber: Material) -> void:
	_chandelier_mesh = Node3D.new()
	_chandelier_mesh.position = chand_pos
	if active_stage_id == 0:
		_chandelier_mesh.name = "GalaChandelier"
		_gala.add_chandelier(_chandelier_mesh)
	else:
		var outer_tier: MeshInstance3D = MeshInstance3D.new()
		outer_tier.mesh = LowPolyMeshKit.make_tapered_prism(1.5, 1.12, 0.42, 10, brass)
		_chandelier_mesh.add_child(outer_tier)
		var inner_glow: MeshInstance3D = MeshInstance3D.new()
		inner_glow.mesh = LowPolyMeshKit.make_tapered_prism(1.0, 0.55, 0.48, 8, amber)
		inner_glow.position.y = -0.18
		_chandelier_mesh.add_child(inner_glow)
		for i: int in range(6):
			var bulb: MeshInstance3D = MeshInstance3D.new()
			bulb.mesh = LowPolyMeshKit.make_octa_sphere(0.14, 0.28, 3, 6, amber)
			var a: float = TAU * float(i) / 6.0
			bulb.position = Vector3(cos(a) * 1.25, 0.22, sin(a) * 1.25)
			_chandelier_mesh.add_child(bulb)
	_stage_dynamic_root.add_child(_chandelier_mesh)

	var winch: Area3D = Area3D.new()
	winch.name = "ChandelierWinch"
	winch.position = lever_pos
	var wm: MeshInstance3D = MeshInstance3D.new()
	wm.mesh = LowPolyMeshKit.make_box(Vector3(0.45, 0.85, 0.45), brass)
	winch.add_child(wm)
	var wc: CollisionShape3D = CollisionShape3D.new()
	var ws: SphereShape3D = SphereShape3D.new()
	ws.radius = 1.3
	wc.shape = ws
	winch.add_child(wc)
	_add_signifier(winch, "DROP!", Vector3(0.0, 0.92, 0.0), Color("#FF9F1C"))
	winch.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies") and not _chandelier_busy:
			_drop_chandelier(b)
	)
	_stage_dynamic_root.add_child(winch)

func _drop_chandelier(actor: Node3D) -> void:
	_chandelier_busy = true
	var impact: Vector3 = Vector3(_chandelier_mesh.position.x, 0.35, _chandelier_mesh.position.z)
	var tw: Tween = create_tween()
	tw.tween_property(_chandelier_mesh, "position:y", 0.35, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	for node: Node in get_tree().get_nodes_in_group("spies"):
		var s: Node3D = node as Node3D
		if s != null and s.global_position.distance_to(impact) < 2.8 and s.has_method("apply_trap_stun"):
			s.call("apply_trap_stun", 1.7, Vector3(0.0, 9.5, 0.0), 30.0)
	for g: Node in get_tree().get_nodes_in_group("guards"):
		var gn: Node3D = g as Node3D
		if gn != null and gn.global_position.distance_to(impact) < 2.8 and gn.has_method("apply_trap_stun"):
			gn.call("apply_trap_stun", 2.5)
	for boss: Node in get_tree().get_nodes_in_group("boss_enemies"):
		var bn: Node3D = boss as Node3D
		if bn != null and bn.visible and bn.global_position.distance_to(impact) < 3.6 and bn.has_method("take_overload_hit"):
			bn.call("take_overload_hit", 120.0)
	emit_signal("chandelier_dropped", actor, impact)
	await get_tree().create_timer(3.2).timeout
	if is_instance_valid(_chandelier_mesh):
		var tw_up: Tween = create_tween()
		tw_up.tween_property(_chandelier_mesh, "position:y", 5.2, 1.1)
		await tw_up.finished
	_chandelier_busy = false

func _build_room_service_cart(pos: Vector3, brass: Material, amber: Material) -> void:
	_cart_node = Area3D.new()
	_cart_node.name = "RoomServiceCart"
	_cart_node.position = pos
	var base: MeshInstance3D = MeshInstance3D.new()
	base.mesh = LowPolyMeshKit.make_box(Vector3(1.1, 0.78, 1.5), brass)
	base.position.y = 0.45
	_cart_node.add_child(base)
	var cloche: MeshInstance3D = MeshInstance3D.new()
	cloche.mesh = LowPolyMeshKit.make_octa_sphere(0.36, 0.50, 3, 8, amber)
	cloche.position = Vector3(0.0, 0.92, 0.0)
	_cart_node.add_child(cloche)
	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.15
	col.shape = sph
	_cart_node.add_child(col)
	_cart_node.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies"):
			if _cart_vel.length() < 1.2:
				var fwd: Vector3 = -b.global_transform.basis.z
				fwd.y = 0.0
				_cart_vel = fwd.normalized() * 14.5
				emit_signal("cart_launched", b, _cart_node.global_position)
			elif b.has_method("apply_trap_stun"):
				b.call("apply_trap_stun", 1.2, Vector3(0.0, 8.5, 0.0), 20.0)
		elif b.is_in_group("guards") and _cart_vel.length() >= 1.2 and b.has_method("apply_trap_stun"):
			b.call("apply_trap_stun", 2.4)
	)
	_stage_dynamic_root.add_child(_cart_node)

func _build_teleporter_pair(pos_a: Vector3, pos_b: Vector3, cyan_mat: Material, mag_mat: Material) -> void:
	var pads: Array[Vector3] = [pos_a, pos_b]
	for idx: int in range(2):
		var pad: Area3D = Area3D.new()
		pad.position = pads[idx]
		var pm: MeshInstance3D = MeshInstance3D.new()
		pm.mesh = LowPolyMeshKit.make_tapered_prism(0.95, 0.85, 0.14, 10, cyan_mat if idx == 0 else mag_mat)
		pad.add_child(pm)
		var pc: CollisionShape3D = CollisionShape3D.new()
		var ps: SphereShape3D = SphereShape3D.new()
		ps.radius = 0.9
		pc.shape = ps
		pad.add_child(pc)
		_add_signifier(pad, "WARP", Vector3(0.0, 0.78, 0.0), Color("#2CE6FF") if idx == 0 else Color("#FF2FA6"))
		var target_pos: Vector3 = pads[1 - idx]
		pad.body_entered.connect(func(b: Node3D) -> void:
			if not b.is_in_group("spies") or _teleporter_cooldown.has(b):
				return
			_teleporter_cooldown[b] = true
			b.global_position = target_pos + Vector3(0.0, 0.25, 0.0)
			var glitch: bool = (randi() % 4 == 0)
			if glitch and b.has_method("apply_trap_stun"):
				b.call("apply_trap_stun", 1.1, Vector3(0.0, 6.5, 0.0), 10.0)
			emit_signal("teleporter_used", b, glitch, target_pos)
			await get_tree().create_timer(1.6).timeout
			_teleporter_cooldown.erase(b)
		)
		_stage_dynamic_root.add_child(pad)
