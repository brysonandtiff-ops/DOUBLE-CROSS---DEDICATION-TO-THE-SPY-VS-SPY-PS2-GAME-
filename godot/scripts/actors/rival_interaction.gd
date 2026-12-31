extends Area3D
class_name RivalInteraction

@export var bump_force: float = 6.8
var _high_five_cooldown: float = 0.0

signal rival_bumped(attacker: Node3D, victim: Node3D)
signal coop_high_five(spy_a: Node3D, spy_b: Node3D, mid_pos: Vector3)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _high_five_cooldown > 0.0:
		_high_five_cooldown = maxf(0.0, _high_five_cooldown - delta)

func _on_body_entered(body: Node3D) -> void:
	var owner_spy: Node3D = get_parent() as Node3D
	if owner_spy == null or body == owner_spy or not body.is_in_group("spies"):
		return
	if GameSession.selected_mode == 1:
		# Co-Op: zero friendly fire! Emit healing High-Five once (from P1 side)
		var owner_pid: int = int(owner_spy.get("player_id")) if owner_spy.get("player_id") != null else 1
		if owner_pid == 1 and _high_five_cooldown <= 0.0:
			_high_five_cooldown = 6.0
			if owner_spy.has_method("heal_spy"):
				owner_spy.call("heal_spy", 20.0, 2.5)
			if body.has_method("heal_spy"):
				body.call("heal_spy", 20.0, 2.5)
			var mid: Vector3 = (owner_spy.global_position + body.global_position) * 0.5
			emit_signal("coop_high_five", owner_spy, body, mid)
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
