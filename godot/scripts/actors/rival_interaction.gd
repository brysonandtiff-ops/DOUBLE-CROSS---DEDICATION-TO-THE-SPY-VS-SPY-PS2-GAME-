extends Area3D
class_name RivalInteraction

@export var bump_force: float = 6.8
signal rival_bumped(attacker: Node3D, victim: Node3D)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	var owner_spy: Node3D = get_parent() as Node3D
	if owner_spy == null or body == owner_spy or not body.is_in_group("spies"):
		return
	var owner_bounce: bool = float(owner_spy.get("bounce_suit_timer")) > 0.0 if owner_spy.get("bounce_suit_timer") != null else false
	var force_mult: float = 1.85 if owner_bounce else 1.0
	var dmg: float = 14.0 if owner_bounce else 5.0
	var stun_t: float = 0.95 if owner_bounce else 0.50
	var push_dir: Vector3 = (body.global_position - owner_spy.global_position).normalized()
	push_dir.y = 0.45 if owner_bounce else 0.38
	if body.has_method("apply_trap_stun"):
		body.call("apply_trap_stun", stun_t, push_dir * bump_force * force_mult, dmg)
	emit_signal("rival_bumped", owner_spy, body)
