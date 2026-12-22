extends Node3D
class_name HotelEnvironmentBuilder
## Hotel Havoc V13 environment builder: 100% procedural ArrayMesh via LowPolyMeshKit,
## Art Deco fluted pillars, swaying lobby palms (horizon_foliage_wind), pulsing pads
## (horizon_scanner_pulse), detailed Neon Escape Chopper, floating signifiers, and clean reset.

var elevator_platform: AnimatableBody3D
var _elev_time: float = 0.0
var _vip_laser_gate: StaticBody3D
var _vault_hack_timer: float = 0.0
var _blackout_timer: float = 0.0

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

signal vault_hacked(actor: Node3D, world_pos: Vector3)
signal blackout_triggered(active: bool, world_pos: Vector3)
signal chandelier_dropped(actor: Node3D, impact_pos: Vector3)
signal cart_launched(actor: Node3D, world_pos: Vector3)
signal teleporter_used(spy: Node3D, malfunctioned: bool, dest_pos: Vector3)
signal laundry_chute_used(spy: Node3D, exit_pos: Vector3)
signal boss_pad_triggered(spy: Node3D, world_pos: Vector3)
signal extraction_entered(spy: Node3D, world_pos: Vector3)

func _ready() -> void:
	_populate_core_shell_meshes()
	_build_hotel_havoc_plus()

func _populate_core_shell_meshes() -> void:
	var navy_mat: StandardMaterial3D = _make_mat("#1A2233", 0.9)
	var floor_mi: MeshInstance3D = get_node_or_null("LobbyFloor/MeshInstance3D") as MeshInstance3D
	if floor_mi != null and floor_mi.mesh == null:
		floor_mi.mesh = LowPolyMeshKit.make_box(Vector3(24.0, 0.4, 18.0), navy_mat)
	var wall_mi: MeshInstance3D = get_node_or_null("NorthWall/MeshInstance3D") as MeshInstance3D
	if wall_mi != null and wall_mi.mesh == null:
		wall_mi.mesh = LowPolyMeshKit.make_box(Vector3(24.0, 5.4, 0.5), navy_mat)

func reset_environment() -> void:
	_vault_hack_timer = 0.0
	_blackout_timer = 0.0
	_chandelier_busy = false
	_cart_vel = Vector3.ZERO
	_teleporter_cooldown.clear()
	if _vip_laser_gate != null:
		_vip_laser_gate.position.y = 3.85
	if _chandelier_mesh != null:
		_chandelier_mesh.position = Vector3(0.0, 5.2, 2.6)
	if _cart_node != null:
		_cart_node.global_position = _cart_start_pos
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
	if elevator_platform != null:
		_elev_time += delta * 1.15
		var t: float = 0.5 - 0.5 * cos(_elev_time)
		elevator_platform.position.y = lerpf(0.12, 2.62, t)

	if _escape_chopper != null and _escape_chopper.visible:
		if _chopper_rotor != null:
			_chopper_rotor.rotation.y += delta * 20.0
		if _chopper_tail_rotor != null:
			_chopper_tail_rotor.rotation.x += delta * 26.0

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
	add_child(sb)
	return sb

func _build_hotel_havoc_plus() -> void:
	var navy_wall: StandardMaterial3D = _make_mat("#1A2233", 0.92)
	var carpet_teal: StandardMaterial3D = _make_mat("#16384C", 0.95)
	var brass: StandardMaterial3D = _make_mat("#B68B4C", 0.40, "", 0.0, 0.52)
	var wood_dark: StandardMaterial3D = _make_mat("#4A3222", 0.82)
	var neon_cyan: StandardMaterial3D = _make_mat("#2CE6FF", 0.28, "#2CE6FF", 2.0)
	var neon_magenta: StandardMaterial3D = _make_mat("#FF2FA6", 0.28, "#FF2FA6", 2.0)
	var amber_glow: StandardMaterial3D = _make_mat("#FF9F1C", 0.30, "#FF9F1C", 2.2)
	var emerald_glow: StandardMaterial3D = _make_mat("#2BFF88", 0.28, "#2BFF88", 2.2)

	var scan_emerald: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.17, 1.0, 0.53, 0.88), "pulse_speed": 3.0, "fresnel_power": 1.8}
	)
	var scan_cyan: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.17, 0.90, 1.0, 0.85), "pulse_speed": 2.6, "fresnel_power": 2.0}
	)
	var scan_mag: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(1.0, 0.18, 0.65, 0.85), "pulse_speed": 2.9, "fresnel_power": 2.0}
	)
	var wind_palm: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"albedo_tint": Color("#24A876"), "wind_strength": 0.10, "wind_speed": 1.8}
	)

	# Perimeter Walls & Art Deco Carpet
	_add_static_box(Vector3(0.5, 5.4, 18.0), Vector3(-12.0, 2.7, 0.0), navy_wall)
	_add_static_box(Vector3(0.5, 5.4, 18.0), Vector3(12.0, 2.7, 0.0), navy_wall)
	_add_static_box(Vector3(24.0, 0.9, 0.5), Vector3(0.0, 0.45, 9.0), navy_wall)
	_add_static_box(Vector3(10.0, 0.04, 14.0), Vector3(0.0, 0.02, 0.5), carpet_teal)
	_add_static_box(Vector3(10.3, 0.02, 14.3), Vector3(0.0, 0.01, 0.5), brass)

	# Glowing Perimeter Wainscot Trim Strips (Cyan west, Magenta east)
	_add_static_box(Vector3(0.08, 0.10, 17.6), Vector3(-11.72, 1.45, 0.0), neon_cyan)
	_add_static_box(Vector3(0.08, 0.10, 17.6), Vector3(11.72, 1.45, 0.0), neon_magenta)

	# Upper Mezzanine Balcony + Neon Edge + VIP Laser Vault
	_add_static_box(Vector3(20.6, 0.35, 5.2), Vector3(-1.4, 2.6, -6.2), navy_wall)
	_add_static_box(Vector3(20.6, 0.09, 0.12), Vector3(-1.4, 2.66, -3.56), neon_cyan)
	_add_static_box(Vector3(8.4, 0.95, 0.16), Vector3(-7.5, 3.25, -3.65), brass)
	_add_static_box(Vector3(5.8, 0.95, 0.16), Vector3(5.6, 3.25, -3.65), brass)
	_add_static_box(Vector3(0.32, 2.5, 3.2), Vector3(-2.3, 3.95, -7.1), brass)
	_add_static_box(Vector3(0.32, 2.5, 3.2), Vector3(2.3, 3.95, -7.1), brass)
	_vip_laser_gate = _add_static_box(Vector3(4.3, 2.2, 0.16), Vector3(0.0, 3.85, -5.5), neon_magenta)

	# Grand Central Staircase with Neon Runners
	_add_static_box(Vector3(3.4, 0.3, 5.6), Vector3(0.0, 1.3, -1.2), carpet_teal, Vector3(-28.0, 0.0, 0.0))
	_add_static_box(Vector3(0.18, 0.8, 5.6), Vector3(-1.75, 1.65, -1.2), brass, Vector3(-28.0, 0.0, 0.0))
	_add_static_box(Vector3(0.18, 0.8, 5.6), Vector3(1.75, 1.65, -1.2), brass, Vector3(-28.0, 0.0, 0.0))
	_add_static_box(Vector3(0.09, 0.09, 5.6), Vector3(-1.52, 1.48, -1.2), neon_cyan, Vector3(-28.0, 0.0, 0.0))
	_add_static_box(Vector3(0.09, 0.09, 5.6), Vector3(1.52, 1.48, -1.2), neon_magenta, Vector3(-28.0, 0.0, 0.0))

	# West Reception Desk + Hack Terminal
	_add_static_box(Vector3(3.8, 1.15, 1.3), Vector3(-6.2, 0.575, -1.2), wood_dark)
	_add_static_box(Vector3(3.86, 0.10, 1.36), Vector3(-6.2, 1.16, -1.2), brass)
	_add_static_box(Vector3(3.6, 0.08, 0.08), Vector3(-6.2, 0.65, -0.52), neon_magenta)
	_build_hack_terminal(Vector3(-6.2, 1.25, -1.0), neon_cyan)

	_build_blackout_fusebox(Vector3(11.3, 1.2, 1.2), amber_glow)
	_build_extraction_pad_and_chopper(Vector3(-5.8, 2.82, -6.4), scan_emerald, emerald_glow, brass, neon_cyan)
	_build_laundry_chute(Vector3(-10.8, 2.82, -5.2), Vector3(-10.2, 0.1, 6.2), neon_magenta, brass)
	_build_boss_overload_pad(Vector3(0.0, 0.06, 7.2), scan_cyan)

	# Fluted Art Deco Pillars with Brass Capitals & Neon Rings
	for px: float in [-5.2, 5.2]:
		var p_sb: StaticBody3D = StaticBody3D.new()
		p_sb.position = Vector3(px, 2.5, 3.2)
		var shaft: MeshInstance3D = MeshInstance3D.new()
		shaft.mesh = LowPolyMeshKit.make_tapered_prism(0.54, 0.48, 5.0, 8, navy_wall)
		p_sb.add_child(shaft)
		var cap: MeshInstance3D = MeshInstance3D.new()
		cap.mesh = LowPolyMeshKit.make_tapered_prism(0.50, 0.68, 0.42, 8, brass)
		cap.position.y = 2.30
		p_sb.add_child(cap)
		var ring: MeshInstance3D = MeshInstance3D.new()
		ring.mesh = LowPolyMeshKit.make_tapered_prism(0.56, 0.56, 0.14, 8, neon_cyan if px < 0.0 else neon_magenta)
		ring.position.y = -0.7
		p_sb.add_child(ring)
		var pcs: CollisionShape3D = CollisionShape3D.new()
		var pbs: BoxShape3D = BoxShape3D.new()
		pbs.size = Vector3(0.98, 5.0, 0.98)
		pcs.shape = pbs
		p_sb.add_child(pcs)
		add_child(p_sb)

	# Art Deco Swaying Lobby Palms (activates horizon_foliage_wind.gdshader!)
	for palm_pos: Vector3 in [Vector3(-9.8, 0.0, -0.5), Vector3(9.8, 0.0, -0.5), Vector3(-10.2, 0.0, 7.2), Vector3(10.2, 0.0, 7.2)]:
		_build_lobby_palm(palm_pos, brass, wind_palm)

	_build_moving_elevator(Vector3(10.3, 0.12, -5.8), brass, neon_cyan)
	_build_chandelier_trap(Vector3(0.0, 5.2, 2.6), Vector3(-3.2, 2.8, -3.9), brass, amber_glow)
	_build_room_service_cart(_cart_start_pos, brass, amber_glow)
	_build_teleporter_pair(Vector3(-9.8, 0.06, 6.8), Vector3(6.8, 2.82, -6.8), scan_cyan, scan_mag)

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
	add_child(root)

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
	add_child(chute)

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
	add_child(pad)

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
	add_child(fuse)

func _build_extraction_pad_and_chopper(pos: Vector3, scan_emerald: Material, emerald_mat: Material, brass_mat: Material, cyan_mat: Material) -> void:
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
	_add_signifier(extraction_pad, "EXTRACT", Vector3(0.0, 1.25, 0.0), Color("#2BFF88"))
	extraction_pad.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("spies"):
			emit_signal("extraction_entered", b, pos)
	)
	add_child(extraction_pad)

	# Upgraded Low-Poly Neon Escape Helicopter (fuselage, canopy, tail boom, skids, twin rotors)
	_escape_chopper = Node3D.new()
	_escape_chopper.position = Vector3(pos.x, 9.5, pos.z)
	_escape_chopper.visible = false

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

	var fin: MeshInstance3D = MeshInstance3D.new()
	fin.mesh = LowPolyMeshKit.make_box(Vector3(0.14, 0.85, 0.46), emerald_mat)
	fin.position = Vector3(0.0, 0.56, -3.0)
	_escape_chopper.add_child(fin)

	for sx: float in [-0.72, 0.72]:
		var skid: MeshInstance3D = MeshInstance3D.new()
		skid.mesh = LowPolyMeshKit.make_box(Vector3(0.12, 0.10, 2.4), emerald_mat)
		skid.position = Vector3(sx, -0.68, 0.05)
		_escape_chopper.add_child(skid)

	var mast: MeshInstance3D = MeshInstance3D.new()
	mast.mesh = LowPolyMeshKit.make_tapered_prism(0.10, 0.10, 0.38, 6, brass_mat)
	mast.position = Vector3(0.0, 0.62, 0.0)
	_escape_chopper.add_child(mast)

	_chopper_rotor = MeshInstance3D.new()
	_chopper_rotor.mesh = LowPolyMeshKit.make_box(Vector3(4.2, 0.05, 0.26), emerald_mat)
	_chopper_rotor.position.y = 0.80
	_escape_chopper.add_child(_chopper_rotor)

	_chopper_tail_rotor = MeshInstance3D.new()
	_chopper_tail_rotor.mesh = LowPolyMeshKit.make_box(Vector3(0.06, 0.82, 0.12), emerald_mat)
	_chopper_tail_rotor.position = Vector3(0.18, 0.62, -3.0)
	_escape_chopper.add_child(_chopper_tail_rotor)

	add_child(_escape_chopper)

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
	add_child(elevator_platform)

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
	add_child(term)

func _build_chandelier_trap(chand_pos: Vector3, lever_pos: Vector3, brass: Material, amber: Material) -> void:
	_chandelier_mesh = Node3D.new()
	_chandelier_mesh.position = chand_pos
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
	add_child(_chandelier_mesh)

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
	add_child(winch)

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
	add_child(_cart_node)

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
		add_child(pad)
