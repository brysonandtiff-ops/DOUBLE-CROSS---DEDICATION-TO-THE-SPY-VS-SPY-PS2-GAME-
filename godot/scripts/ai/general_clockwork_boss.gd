extends Node3D
class_name GeneralClockworkBoss
## Final-Minute Lockdown Boss across all 5 Chapters (press [K] anytime to unleash!).
## Phase 2 overdrive triggers at <= 50% HP: faster sweep + expanding shockwave pulses!
## Chapter 5 (stage_id == 4) unveils the Golden Overlord Crown for General Clockwork Mk.II.

var max_hp: float = 240.0
var hp: float = 240.0
var active_boss: bool = false
var current_phase: int = 1
var boss_display_name: String = "GENERAL CLOCKWORK"
var _stage_id: int = 0
var _stun_timer: float = 0.0
var _shockwave_timer: float = 6.0
var _laser_pivot: Node3D
var _crown_node: Node3D
var _shoulder_gears: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D

signal boss_hp_changed(current_hp: float, max_val: float)
signal boss_phase_changed(new_phase: int)
signal boss_defeated(world_pos: Vector3)

func _ready() -> void:
	add_to_group("boss_enemies")
	_build_mech_visuals()
	set_boss_enabled(false)

func configure_for_stage(stage_id: int, boss_title: String, target_max_hp: float) -> void:
	_stage_id = stage_id
	boss_display_name = boss_title
	max_hp = target_max_hp
	hp = max_hp
	if _crown_node != null:
		_crown_node.visible = (stage_id == 4)
	emit_signal("boss_hp_changed", hp, max_hp)

func set_boss_enabled(enabled: bool) -> void:
	active_boss = enabled
	visible = enabled
	hp = max_hp
	current_phase = 1
	_stun_timer = 0.0
	_shockwave_timer = 5.5
	if _eye_mat != null:
		_eye_mat.emission = Color("#FF5E1A")
		_eye_mat.emission_energy_multiplier = 2.6
	emit_signal("boss_hp_changed", hp, max_hp)

func _build_mech_visuals() -> void:
	var brass: StandardMaterial3D = StandardMaterial3D.new()
	brass.albedo_color = Color("#B68B4C")
	brass.metallic = 0.55
	brass.roughness = 0.40

	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.albedo_color = Color("#F5C542")
	gold.metallic = 0.85
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color("#FF9F1C")
	gold.emission_energy_multiplier = 1.2

	var dark_iron: StandardMaterial3D = StandardMaterial3D.new()
	dark_iron.albedo_color = Color("#1A2233")
	dark_iron.roughness = 0.65

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color("#FF3B30")
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color("#FF5E1A")
	_eye_mat.emission_energy_multiplier = 2.6

	for tx: float in [-1.05, 1.05]:
		var tread: MeshInstance3D = MeshInstance3D.new()
		tread.mesh = LowPolyMeshKit.make_box(Vector3(0.55, 0.75, 1.9), dark_iron)
		tread.position = Vector3(tx, 0.38, 0.0)
		add_child(tread)

	var torso: MeshInstance3D = MeshInstance3D.new()
	torso.mesh = LowPolyMeshKit.make_tapered_prism(0.95, 1.15, 1.65, 8, brass)
	torso.position = Vector3(0.0, 1.48, 0.0)
	add_child(torso)

	for sx: float in [-1.32, 1.32]:
		var gear: MeshInstance3D = MeshInstance3D.new()
		gear.mesh = LowPolyMeshKit.make_tapered_prism(0.52, 0.52, 0.28, 6, dark_iron)
		gear.rotation.z = deg_to_rad(90.0)
		gear.position = Vector3(sx, 2.02, 0.0)
		add_child(gear)
		_shoulder_gears.append(gear)

	var head: MeshInstance3D = MeshInstance3D.new()
	head.mesh = LowPolyMeshKit.make_octa_sphere(0.76, 1.35, 4, 8, brass)
	head.position = Vector3(0.0, 2.55, 0.0)
	add_child(head)

	# Chapter 5 Mk.II Golden Overlord Crown
	_crown_node = Node3D.new()
	_crown_node.position = Vector3(0.0, 3.30, 0.0)
	_crown_node.visible = false
	var c_base: MeshInstance3D = MeshInstance3D.new()
	c_base.mesh = LowPolyMeshKit.make_ring(0.45, 0.62, 8, gold)
	_crown_node.add_child(c_base)
	for si: int in range(5):
		var a: float = TAU * float(si) / 5.0
		var spike: MeshInstance3D = MeshInstance3D.new()
		spike.mesh = LowPolyMeshKit.make_tapered_prism(0.11, 0.02, 0.45, 4, gold)
		spike.position = Vector3(cos(a) * 0.52, 0.24, sin(a) * 0.52)
		_crown_node.add_child(spike)
	add_child(_crown_node)

	for ex: float in [-0.28, 0.28]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		eye.mesh = LowPolyMeshKit.make_octa_sphere(0.18, 0.32, 3, 6, _eye_mat)
		eye.position = Vector3(ex, 2.62, -0.64)
		add_child(eye)

	_laser_pivot = Node3D.new()
	_laser_pivot.position = Vector3(0.0, 0.65, 0.0)
	add_child(_laser_pivot)

	for side: float in [-1.0, 1.0]:
		var beam_area: Area3D = Area3D.new()
		beam_area.position = Vector3(side * 3.6, 0.0, 0.0)
		var bm: MeshInstance3D = MeshInstance3D.new()
		bm.mesh = LowPolyMeshKit.make_box(Vector3(5.6, 0.14, 0.14), _eye_mat)
		beam_area.add_child(bm)
		var bc: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = Vector3(5.6, 0.65, 0.35)
		bc.shape = bs
		beam_area.add_child(bc)
		beam_area.body_entered.connect(func(b: Node3D) -> void:
			if active_boss and _stun_timer <= 0.0 and b.is_in_group("spies") and b.has_method("apply_trap_stun"):
				b.call("apply_trap_stun", 1.1, Vector3(0.0, 8.5, 0.0), 22.0)
		)
		_laser_pivot.add_child(beam_area)

func _physics_process(delta: float) -> void:
	if not active_boss:
		return
	for g: MeshInstance3D in _shoulder_gears:
		g.rotation.x += delta * (4.2 if current_phase >= 2 else 1.8)
	if _crown_node != null and _crown_node.visible:
		_crown_node.rotation.y += delta * 1.4

	if _stun_timer > 0.0:
		_stun_timer -= delta
		_laser_pivot.visible = false
		return

	_laser_pivot.visible = true
	var stage_mult: float = 1.22 if _stage_id == 4 else 1.0
	var sweep_spd: float = (1.75 if current_phase >= 2 else 1.15) * stage_mult
	_laser_pivot.rotation.y += delta * sweep_spd

	if current_phase >= 2:
		_shockwave_timer -= delta
		if _shockwave_timer <= 0.0:
			_shockwave_timer = 4.2 if _stage_id == 4 else 5.5
			_emit_shockwave_pulse()

func _emit_shockwave_pulse() -> void:
	var mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(1.0, 0.28, 0.18, 0.90), "pulse_speed": 7.0, "fresnel_power": 1.6}
	)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = LowPolyMeshKit.make_ring(0.7, 1.1, 18, mat)
	ring.position = Vector3(0.0, 0.25, 0.0)
	add_child(ring)
	var tw: Tween = ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(6.8, 1.0, 6.8), 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)

	for node: Node in get_tree().get_nodes_in_group("spies"):
		var s: Node3D = node as Node3D
		if s != null and s.global_position.distance_to(global_position) < 6.4 and s.global_position.y < 1.2:
			if s.has_method("apply_trap_stun"):
				s.call("apply_trap_stun", 0.9, Vector3(0.0, 7.2, 0.0), 15.0)

func take_overload_hit(damage: float = 80.0) -> void:
	if not active_boss or hp <= 0.0:
		return
	hp = maxf(0.0, hp - damage)
	_stun_timer = 1.8
	emit_signal("boss_hp_changed", hp, max_hp)
	if hp > 0.0 and hp <= max_hp * 0.5 and current_phase < 2:
		current_phase = 2
		_shockwave_timer = 2.0
		if _eye_mat != null:
			_eye_mat.emission = Color("#FF1E42")
			_eye_mat.emission_energy_multiplier = 3.8
		emit_signal("boss_phase_changed", 2)
	if hp <= 0.0:
		active_boss = false
		visible = false
		emit_signal("boss_defeated", global_position)
