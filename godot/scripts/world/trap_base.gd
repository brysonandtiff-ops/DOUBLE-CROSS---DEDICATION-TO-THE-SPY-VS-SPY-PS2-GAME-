extends Area3D
class_name TrapBase

enum TrapKind { SPRING_ARMCHAIR, HOLO_BANANA, NEON_MOUSETRAP, CONFETTI_BOMB }
@export var trap_kind: TrapKind = TrapKind.HOLO_BANANA
@export var armed: bool = true
@export var stun_duration: float = 1.35
@export var rearm_seconds: float = 4.0
@export var owner_id: int = 0

var _mesh_node: MeshInstance3D
signal trap_triggered(kind: int, victim: Node3D, world_pos: Vector3)
signal trap_reclaimed(reclaimer: Node3D, world_pos: Vector3)

func _ready() -> void:
	add_to_group("floor_traps")
	_build_trap_visual()
	body_entered.connect(_on_body_entered)

func _build_trap_visual() -> void:
	_mesh_node = MeshInstance3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.emission_enabled = true
	match trap_kind:
		TrapKind.SPRING_ARMCHAIR:
			mat.albedo_color = Color("#B68B4C")
			mat.emission = Color("#FF9F1C")
			mat.emission_energy_multiplier = 0.55
			_mesh_node.mesh = LowPolyMeshKit.make_box(Vector3(1.15, 0.9, 1.15), mat)
			_mesh_node.position.y = 0.45
		TrapKind.HOLO_BANANA:
			mat.albedo_color = Color("#2CE6FF")
			mat.emission = Color("#2CE6FF")
			mat.emission_energy_multiplier = 2.0
			_mesh_node.mesh = LowPolyMeshKit.make_tapered_prism(0.38, 0.08, 0.38, 6, mat)
			_mesh_node.position.y = 0.19
		TrapKind.NEON_MOUSETRAP:
			mat.albedo_color = Color("#B68B4C")
			mat.emission = Color("#FF2FA6")
			mat.emission_energy_multiplier = 1.8
			_mesh_node.mesh = LowPolyMeshKit.make_box(Vector3(1.05, 0.14, 0.72), mat)
			_mesh_node.position.y = 0.07
		TrapKind.CONFETTI_BOMB:
			mat.albedo_color = Color("#FF9F1C")
			mat.emission = Color("#FF9F1C")
			mat.emission_energy_multiplier = 1.7
			_mesh_node.mesh = LowPolyMeshKit.make_octa_sphere(0.30, 0.56, 3, 8, mat)
			_mesh_node.position.y = 0.28
	add_child(_mesh_node)

func get_prompt(actor: Node3D) -> String:
	if not armed:
		return ""
	var pid: int = int(actor.get("player_id")) if actor.get("player_id") != null else 1
	return "[SHIFT+%s] RECLAIM TRAP" % ("F" if pid == 1 else ".")

func reclaim_trap(actor: Node3D) -> bool:
	if not armed:
		return false
	armed = false
	if _mesh_node != null:
		_mesh_node.visible = false
	emit_signal("trap_reclaimed", actor, global_position)
	if rearm_seconds > 500.0:
		queue_free()
	else:
		get_tree().create_timer(rearm_seconds).timeout.connect(func() -> void:
			if is_instance_valid(self):
				armed = true
				if _mesh_node != null:
					_mesh_node.visible = true
		)
	return true

func _on_body_entered(body: Node3D) -> void:
	if not armed:
		return
	if body.is_in_group("spies"):
		var b_pid: int = int(body.get("player_id")) if body.get("player_id") != null else 0
		if owner_id != 0 and b_pid == owner_id:
			return
		var gs: Node = get_node_or_null("/root/GameSession")
		if owner_id != 0 and gs != null and int(gs.get("selected_mode")) == 1:
			return
		if body.has_method("apply_trap_stun"):
			fire_trap(body)
		return
	if body.has_method("apply_trap_stun"):
		fire_trap(body)
	elif body.has_method("take_overload_hit"):
		armed = false
		if _mesh_node != null:
			_mesh_node.visible = false
		body.call("take_overload_hit", 45.0)
		emit_signal("trap_triggered", trap_kind, body, global_position)
		if rearm_seconds > 500.0:
			queue_free()

func fire_from_chain(victim: Node3D) -> void:
	if victim != null and victim.has_method("apply_trap_stun"):
		fire_trap(victim)

func fire_trap(body: Node3D) -> void:
	armed = false
	if _mesh_node != null:
		_mesh_node.visible = false
	match trap_kind:
		TrapKind.SPRING_ARMCHAIR:
			body.call("apply_trap_stun", stun_duration, Vector3(0.0, 12.0, 0.0), 22.0)
		TrapKind.HOLO_BANANA:
			body.call("apply_trap_stun", stun_duration, Vector3(0.0, 5.2, 0.0), 10.0)
		TrapKind.NEON_MOUSETRAP:
			body.call("apply_trap_stun", stun_duration * 1.25, Vector3.ZERO, 25.0)
		TrapKind.CONFETTI_BOMB:
			body.call("apply_trap_stun", stun_duration, Vector3(0.0, 7.5, 0.0), 20.0)
	emit_signal("trap_triggered", trap_kind, body, global_position)
	if rearm_seconds > 500.0:
		queue_free()
		return
	await get_tree().create_timer(rearm_seconds).timeout
	if is_inside_tree():
		armed = true
		if _mesh_node != null:
			_mesh_node.visible = true
