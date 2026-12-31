extends Node
class_name GadgetSystem
## 6 fully distinct comedy spy gadgets with procedural ArrayMesh visuals & HORIZON shaders.

enum GadgetKind {
	HOLO_UMBRELLA,
	BOXING_GLOVE,
	MAGNETIC_BRIEFCASE,
	HOLO_CLONE,
	INFLATABLE_DISGUISE,
	RC_DECOY,
}

const GADGET_NAMES: Dictionary = {
	GadgetKind.HOLO_UMBRELLA: "Holo Umbrella Shield",
	GadgetKind.BOXING_GLOVE: "Extending Boxing Glove",
	GadgetKind.MAGNETIC_BRIEFCASE: "Magnetic Briefcase",
	GadgetKind.HOLO_CLONE: "Holo Cloning Device",
	GadgetKind.INFLATABLE_DISGUISE: "Inflatable Bounce Suit",
	GadgetKind.RC_DECOY: "RC Decoy Bot",
}

@export var equipped_gadget: GadgetKind = GadgetKind.HOLO_UMBRELLA
var shield_visual: Node3D
var shield_active: bool = false
var _remaining_cooldown: float = 0.0
var _shield_timer: float = 0.0

signal gadget_activated(kind: int, gadget_name: String, user: Node3D)
signal gadget_cycled(gadget_index: int, gadget_name: String)

func _process(delta: float) -> void:
	if _remaining_cooldown > 0.0:
		_remaining_cooldown = maxf(0.0, _remaining_cooldown - delta)
	if _shield_timer > 0.0:
		_shield_timer = maxf(0.0, _shield_timer - delta)
		if _shield_timer == 0.0:
			shield_active = false
			if shield_visual != null:
				shield_visual.visible = false

func get_cooldown_ratio() -> float:
	return clampf(_remaining_cooldown / 3.0, 0.0, 1.0)

func reset_cooldown() -> void:
	_remaining_cooldown = 0.0
	_shield_timer = 0.0
	shield_active = false
	if shield_visual != null:
		shield_visual.visible = false

func get_equipped_id() -> int:
	return int(equipped_gadget)

func get_equipped_name() -> String:
	return String(GADGET_NAMES.get(equipped_gadget, "Gadget"))

func set_gadget_by_id(gid: int) -> void:
	equipped_gadget = clampi(gid, 0, 5) as GadgetKind
	emit_signal("gadget_cycled", int(equipped_gadget), get_equipped_name())

func cycle_gadget() -> String:
	var next_id: int = (int(equipped_gadget) + 1) % 6
	equipped_gadget = next_id as GadgetKind
	var gname: String = get_equipped_name()
	emit_signal("gadget_cycled", next_id, gname)
	return gname

func activate(user: Node3D) -> bool:
	if _remaining_cooldown > 0.0 or user == null:
		return false
	_remaining_cooldown = 3.0

	match equipped_gadget:
		GadgetKind.HOLO_UMBRELLA:
			shield_active = true
			_shield_timer = 2.5
			if shield_visual != null:
				shield_visual.visible = true
		GadgetKind.BOXING_GLOVE:
			_fire_boxing_glove(user)
		GadgetKind.MAGNETIC_BRIEFCASE:
			_fire_magnetic_pulse(user)
		GadgetKind.HOLO_CLONE:
			_spawn_holo_decoy(user)
		GadgetKind.INFLATABLE_DISGUISE:
			if user.get("bounce_suit_timer") != null:
				user.set("bounce_suit_timer", 3.5)
			shield_active = true
			_shield_timer = 1.8
		GadgetKind.RC_DECOY:
			_spawn_rc_decoy_bot(user)

	emit_signal("gadget_activated", equipped_gadget, get_equipped_name(), user)
	return true

func _fire_boxing_glove(user: Node3D) -> void:
	var fwd: Vector3 = -user.global_transform.basis.z.normalized()
	var punch_pos: Vector3 = user.global_position + Vector3(0.0, 2.35, 0.0) + fwd * 0.8
	var glove_root: Node3D = Node3D.new()
	var spring_mat: StandardMaterial3D = StandardMaterial3D.new()
	spring_mat.albedo_color = Color("#B68B4C")
	var glove_mat: StandardMaterial3D = StandardMaterial3D.new()
	glove_mat.albedo_color = Color("#FF3B30")
	glove_mat.emission_enabled = true
	glove_mat.emission = Color("#FF5E1A")
	glove_mat.emission_energy_multiplier = 1.8

	var fist: MeshInstance3D = MeshInstance3D.new()
	fist.mesh = LowPolyMeshKit.make_octa_sphere(0.36, 0.65, 3, 8, glove_mat)
	glove_root.add_child(fist)
	var arm: MeshInstance3D = MeshInstance3D.new()
	arm.mesh = LowPolyMeshKit.make_tapered_prism(0.08, 0.08, 2.4, 6, spring_mat)
	arm.rotation.x = deg_to_rad(90.0)
	arm.position.z = 1.2
	glove_root.add_child(arm)

	user.get_parent().add_child(glove_root)
	glove_root.global_position = punch_pos
	glove_root.look_at(punch_pos + fwd, Vector3.UP)
	var tw: Tween = glove_root.create_tween()
	tw.tween_property(glove_root, "global_position", punch_pos + fwd * 3.1, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(glove_root, "global_position", punch_pos, 0.18)
	tw.tween_callback(glove_root.queue_free)

	var is_coop: bool = (GameSession.selected_mode == 1)
	if not is_coop:
		for node: Node in get_tree().get_nodes_in_group("spies"):
			var sp: Node3D = node as Node3D
			if sp != null and sp != user and user.global_position.distance_to(sp.global_position) < 4.0:
				var dir: Vector3 = (sp.global_position - user.global_position).normalized() + Vector3(0.0, 0.55, 0.0)
				if sp.has_method("apply_trap_stun"):
					sp.call("apply_trap_stun", 1.25, dir * 11.2, 25.0)
	for boss: Node in get_tree().get_nodes_in_group("boss_enemies"):
		var bn: Node3D = boss as Node3D
		if bn != null and bn.visible and user.global_position.distance_to(bn.global_position) < 4.5 and bn.has_method("take_overload_hit"):
			bn.call("take_overload_hit", 60.0 if is_coop else 50.0)
	for p: Node in get_tree().get_nodes_in_group("interactive_props"):
		var pn: Node3D = p as Node3D
		if pn != null and user.global_position.distance_to(pn.global_position) < 3.6 and pn.has_method("interact"):
			pn.call("interact", user)

func _fire_magnetic_pulse(user: Node3D) -> void:
	var col: Color = user.get("accent_color") if user.get("accent_color") != null else Color("#2CE6FF")
	var ring_mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(col.r, col.g, col.b, 0.85), "pulse_speed": 6.0, "fresnel_power": 1.6}
	)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = LowPolyMeshKit.make_ring(0.6, 1.0, 16, ring_mat)
	user.get_parent().add_child(ring)
	ring.global_position = user.global_position + Vector3(0.0, 1.1, 0.0)
	var tw: Tween = ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(7.5, 1.0, 7.5), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)

	for obj: Node in get_tree().get_nodes_in_group("intel_items"):
		var item: Node3D = obj as Node3D
		if item != null and item.visible and user.global_position.distance_to(item.global_position) < 8.5:
			item.global_position = item.global_position.lerp(user.global_position, 0.88)

	# In Versus/1P AI, Magnet can yank one intel item or the Master Briefcase from a nearby rival!
	if GameSession.selected_mode != 1:
		for node: Node in get_tree().get_nodes_in_group("spies"):
			var rival: Node3D = node as Node3D
			if rival == null or rival == user or user.global_position.distance_to(rival.global_position) >= 4.8:
				continue
			if bool(rival.get("carrying_master_case")) and rival.has_method("set_carrying_master_case") and user.has_method("set_carrying_master_case"):
				rival.call("set_carrying_master_case", false)
				user.call("set_carrying_master_case", true)
			elif rival.has_method("pop_one_intel_item") and user.has_method("give_intel_item"):
				var stolen: String = String(rival.call("pop_one_intel_item"))
				if stolen != "":
					user.call("give_intel_item", stolen)

func _spawn_holo_decoy(user: Node3D) -> void:
	var col: Color = user.get("accent_color") if user.get("accent_color") != null else Color("#2CE6FF")
	var holo_mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(col.r, col.g, col.b, 0.72), "pulse_speed": 4.2, "fresnel_power": 2.2}
	)
	var decoy: MeshInstance3D = MeshInstance3D.new()
	decoy.mesh = LowPolyMeshKit.make_tapered_prism(0.24, 0.52, 2.95, 6, holo_mat)
	user.get_parent().add_child(decoy)
	var spawn_pos: Vector3 = user.global_position - user.global_transform.basis.z * 1.5
	decoy.global_position = spawn_pos + Vector3(0.0, 1.48, 0.0)
	_lure_guard_to(spawn_pos)
	var tw: Tween = decoy.create_tween()
	tw.tween_interval(4.5)
	tw.tween_callback(decoy.queue_free)

func _spawn_rc_decoy_bot(user: Node3D) -> void:
	var col: Color = user.get("accent_color") if user.get("accent_color") != null else Color("#2CE6FF")
	var bot: Area3D = Area3D.new()
	bot.name = "RCDecoyBot"
	var body_mat: StandardMaterial3D = StandardMaterial3D.new()
	body_mat.albedo_color = Color("#1A2233")
	body_mat.emission_enabled = true
	body_mat.emission = col
	body_mat.emission_energy_multiplier = 1.6
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = LowPolyMeshKit.make_box(Vector3(0.55, 0.34, 0.72), body_mat)
	mesh.position.y = 0.22
	bot.add_child(mesh)
	var beacon: MeshInstance3D = MeshInstance3D.new()
	beacon.mesh = LowPolyMeshKit.make_octa_sphere(0.14, 0.28, 2, 6, body_mat)
	beacon.position.y = 0.52
	bot.add_child(beacon)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.55
	cs.shape = sph
	bot.add_child(cs)

	user.get_parent().add_child(bot)
	var fwd: Vector3 = -user.global_transform.basis.z.normalized()
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	var spawn_pos: Vector3 = user.global_position + fwd * 1.15
	bot.global_position = Vector3(spawn_pos.x, maxf(0.08, spawn_pos.y), spawn_pos.z)
	_lure_guard_to(bot.global_position)

	bot.body_entered.connect(func(b: Node3D) -> void:
		if b != user and b.is_in_group("spies") and b.has_method("apply_trap_stun"):
			b.call("apply_trap_stun", 1.0, Vector3(0.0, 6.2, 0.0), 12.0)
			if is_instance_valid(bot):
				bot.queue_free()
	)
	var tw: Tween = bot.create_tween()
	tw.tween_property(bot, "global_position", bot.global_position + fwd * 10.5, 2.6)
	tw.tween_callback(bot.queue_free)

func _lure_guard_to(pos: Vector3) -> void:
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if g.has_method("summon_to_alarm"):
			g.call("summon_to_alarm", pos)
