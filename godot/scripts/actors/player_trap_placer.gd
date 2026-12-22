extends Node
class_name PlayerTrapPlacer

@export var max_active_traps: int = 3
@export var cooldown_seconds: float = 2.4

var _cooldown: float = 0.0
var _trap_cycle: int = 1
var _active_traps: Array[Node] = []

signal trap_planted(owner_id: int, trap_label: String, world_pos: Vector3)

const LABELS: Dictionary = {
	1: "HOLO BANANA TRAP",
	2: "NEON MOUSETRAP",
	3: "CONFETTI BOMB",
}

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)

func clear_active_traps() -> void:
	for t: Node in _active_traps:
		if is_instance_valid(t):
			t.queue_free()
	_active_traps.clear()
	_cooldown = 0.0

func plant_trap(owner_spy: Node3D) -> bool:
	if _cooldown > 0.0 or owner_spy == null:
		return false
	var pid: int = int(owner_spy.get("player_id")) if owner_spy.get("player_id") != null else 1

	for safe_node: Node in get_tree().get_nodes_in_group("searchable_safes"):
		var s: Node3D = safe_node as Node3D
		if s != null and s.global_position.distance_to(owner_spy.global_position) < 2.2 and s.has_method("rig_booby_trap"):
			if bool(s.call("rig_booby_trap", pid)):
				_cooldown = cooldown_seconds
				return true

	_cooldown = cooldown_seconds
	_active_traps = _active_traps.filter(func(n: Node) -> bool: return is_instance_valid(n))
	if _active_traps.size() >= max_active_traps:
		var oldest: Node = _active_traps.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

	var trap_script: GDScript = load("res://scripts/world/trap_base.gd") as GDScript
	var trap: Area3D = Area3D.new()
	trap.set_script(trap_script)
	trap.set("trap_kind", _trap_cycle)
	trap.set("owner_id", pid)
	trap.set("rearm_seconds", 999.0)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.85
	col.shape = sph
	trap.add_child(col)

	trap.set("armed", false)
	owner_spy.get_parent().add_child(trap)
	var drop_pos: Vector3 = owner_spy.global_position - owner_spy.global_transform.basis.z * 0.9
	trap.global_position = drop_pos
	_active_traps.append(trap)

	var lbl: String = String(LABELS.get(_trap_cycle, "SABOTAGE TRAP"))
	_trap_cycle = (_trap_cycle % 3) + 1

	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(trap):
			trap.set("armed", true)
	)
	emit_signal("trap_planted", pid, lbl, drop_pos)
	return true
