extends Node
class_name RivalAIDriver
## V15 AI rival: navigates mezzanine via Grand Staircase, uses gadgets & Spy Dash,
## detours for Espresso when low HP, hunts Secret Dossiers, toggles Lamp Stealth near guard,
## sneak-defuses rigged safes, and intercepts briefcase carrier!

@export var enabled: bool = false
var ai_sneaking: bool = false

var _retarget_timer: float = 0.0
var _trap_timer: float = 4.2
var _gadget_timer: float = 3.2
var _goal_pos: Vector3 = Vector3.ZERO

func compute_ai_move(spy: CharacterBody3D, delta: float) -> Vector2:
	if not enabled:
		ai_sneaking = false
		return Vector2.ZERO
	_retarget_timer -= delta
	_trap_timer -= delta
	_gadget_timer -= delta

	var near_guard: bool = false
	for g: Node in get_tree().get_nodes_in_group("guards"):
		var gn: Node3D = g as Node3D
		if gn != null and gn.visible and gn.global_position.distance_to(spy.global_position) < 5.2:
			near_guard = true
			if gn.global_position.distance_to(spy.global_position) < 3.2 and spy.has_method("trigger_dash_action"):
				var away: Vector3 = (spy.global_position - gn.global_position).normalized()
				spy.call("trigger_dash_action", away)
			break
	var disg: Node = spy.get_node_or_null("DisguiseSystem")
	if disg != null and disg.has_method("set_disguise"):
		if near_guard and int(disg.get("current_disguise")) != 3:
			disg.call("set_disguise", 3)
		elif not near_guard and int(disg.get("current_disguise")) == 3:
			disg.call("set_disguise", 0)

	if _trap_timer <= 0.0:
		_trap_timer = 5.0
		var placer: Node = spy.get_node_or_null("PlayerTrapPlacer")
		if placer != null and placer.has_method("plant_trap"):
			placer.call("plant_trap", spy)

	if _gadget_timer <= 0.0:
		_gadget_timer = 4.5
		var gs: Node = spy.get_node_or_null("GadgetSystem")
		if gs != null and gs.has_method("activate"):
			gs.call("activate", spy)

	if _retarget_timer <= 0.0:
		_retarget_timer = 0.45
		_goal_pos = _pick_best_target(spy)

	var nav_pos: Vector3 = _goal_pos
	if spy.global_position.y < 1.5 and _goal_pos.y > 1.8:
		if absf(spy.global_position.x) > 1.8 or spy.global_position.z > 2.2:
			nav_pos = Vector3(0.0, 0.2, 2.0)
		else:
			nav_pos = Vector3(0.0, 2.8, -4.4)

	ai_sneaking = false
	var my_pid: int = int(spy.get("player_id")) if spy.get("player_id") != null else 2
	for s_node: Node in get_tree().get_nodes_in_group("searchable_safes"):
		var s: Node3D = s_node as Node3D
		if s != null and s.global_position.distance_to(spy.global_position) < 2.8:
			var r_by: int = int(s.get("booby_trapped_by"))
			if r_by != 0 and r_by != my_pid:
				ai_sneaking = true

	var diff: Vector3 = nav_pos - spy.global_position
	var flat: Vector2 = Vector2(diff.x, diff.z)
	if flat.length() < 0.55:
		return Vector2.ZERO
	return flat.normalized()

func _pick_best_target(spy: Node3D) -> Vector3:
	if float(spy.get("health")) < 55.0:
		return HotelEnvironmentBuilder.ESPRESSO_POS
	if spy.has_method("is_ready_for_extraction") and bool(spy.call("is_ready_for_extraction")):
		return Vector3(-5.8, 2.82, -6.4)
	for other: Node in get_tree().get_nodes_in_group("spies"):
		var o: Node3D = other as Node3D
		if o != null and o != spy and bool(o.get("carrying_master_case")):
			return o.global_position
	if not bool(spy.get("carrying_master_case")):
		for item: Node in get_tree().get_nodes_in_group("master_briefcase"):
			var mc: Node3D = item as Node3D
			if mc != null and mc.visible:
				return mc.global_position
	for dos: Node in get_tree().get_nodes_in_group("secret_dossiers"):
		var dn: Node3D = dos as Node3D
		if dn != null and dn.visible:
			return dn.global_position
	for safe_node: Node in get_tree().get_nodes_in_group("searchable_safes"):
		var s: Node3D = safe_node as Node3D
		if s != null and bool(s.get("has_intel")):
			return s.global_position
	for item: Node in get_tree().get_nodes_in_group("intel_items"):
		var it: Node3D = item as Node3D
		if it != null and it.visible:
			return it.global_position
	return Vector3(sin(Time.get_ticks_msec() * 0.001) * 6.0, 0.0, 2.0)
