extends CharacterBody3D
class_name SpyController

@export var player_id: int = 1
@export var accent_color: Color = Color("#2CE6FF")
@export var coat_color: Color = Color("#1A2233")
@export var walk_speed: float = 6.8
@export var sneak_speed: float = 3.3
@export var jump_velocity: float = 8.8
@export var dash_speed: float = 16.5

enum State { IDLE, SNEAK, RUN, FALL, STUNNED, VICTORY }
var state: State = State.IDLE
var health: float = 100.0
var stun_timer: float = 0.0
var bounce_suit_timer: float = 0.0
var dash_timer: float = 0.0
var dash_invuln_timer: float = 0.0
var dash_cooldown: float = 0.0
var speed_boost_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD

var ai_controlled: bool = false
var hidden_in_wardrobe: bool = false
var current_wardrobe: Node = null
var carrying_master_case: bool = false
var is_sneaking_input: bool = false
var touch_move_override: Vector2 = Vector2.ZERO
var touch_sneak_override: bool = false
var carried_intel: Array[String] = []
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _was_on_floor: bool = true

@onready var visual_builder: SpyVisualBuilder = $VisualRoot
@onready var animator: SpyAnimator = $SpyAnimator
@onready var expression_rig: ExpressionRig = $ExpressionRig
@onready var gadget_system: GadgetSystem = $GadgetSystem
@onready var trap_placer: PlayerTrapPlacer = $PlayerTrapPlacer
@onready var disguise_system: DisguiseSystem = $DisguiseSystem
@onready var interact_area: Area3D = $RivalInteraction
@onready var ai_driver: RivalAIDriver = $RivalAIDriver

signal health_changed(player_id: int, new_health: float)
signal trap_hit(player_id: int, world_pos: Vector3)
signal spy_dashed(player_id: int, world_pos: Vector3)
signal inventory_changed(player_id: int, items: Array[String], has_case: bool)
signal intel_dropped(player_id: int, item_code: String, drop_pos: Vector3)
signal master_case_dropped(player_id: int, drop_pos: Vector3)

func _ready() -> void:
	add_to_group("spies")
	var shader: Shader = load("res://shaders/neon_trim.gdshader") as Shader
	visual_builder.accent_color = accent_color
	visual_builder.coat_color = coat_color
	visual_builder.is_magenta_rival = (player_id == 2)
	visual_builder.build_visuals(shader)

	animator.bind_builder(visual_builder)
	gadget_system.shield_visual = visual_builder.shield_node
	disguise_system.tiny_tux_visual = visual_builder.tiny_tux_node
	disguise_system.lamp_visual = visual_builder.lamp_disguise_node
	disguise_system.bellhop_visual = visual_builder.bellhop_luggage_node
	disguise_system.disguise_changed.connect(func(_k: int, _lbl: String) -> void:
		if visual_builder != null:
			visual_builder.set_cloak_visual(disguise_system.is_radar_cloaked())
	)

func has_intel_item(code: String) -> bool:
	return carried_intel.has(code)

func is_ready_for_extraction() -> bool:
	return carrying_master_case and carried_intel.size() >= 4

func set_carrying_master_case(flag: bool) -> void:
	carrying_master_case = flag
	if visual_builder != null and visual_builder.carried_case_node != null:
		visual_builder.carried_case_node.visible = flag
	emit_signal("inventory_changed", player_id, carried_intel, carrying_master_case)

func give_intel_item(code: String) -> void:
	if not carried_intel.has(code):
		carried_intel.append(code)
		emit_signal("inventory_changed", player_id, carried_intel, carrying_master_case)

func pop_one_intel_item() -> String:
	if carried_intel.is_empty():
		return ""
	var code: String = carried_intel.pop_back()
	emit_signal("inventory_changed", player_id, carried_intel, carrying_master_case)
	return code

func clear_inventory() -> void:
	carried_intel.clear()
	set_carrying_master_case(false)

func set_wardrobe_hidden(flag: bool, exit_pos: Vector3, wardrobe_ref: Node = null) -> void:
	hidden_in_wardrobe = flag
	current_wardrobe = wardrobe_ref if flag else null
	if visual_builder != null:
		visual_builder.visible = not flag
	if not flag:
		global_position = exit_pos

func reset_spy(spawn_pos: Vector3) -> void:
	set_wardrobe_hidden(false, spawn_pos, null)
	health = 100.0
	stun_timer = 0.0
	bounce_suit_timer = 0.0
	dash_timer = 0.0
	dash_invuln_timer = 0.0
	dash_cooldown = 0.0
	speed_boost_timer = 0.0
	is_sneaking_input = false
	touch_move_override = Vector2.ZERO
	touch_sneak_override = false
	velocity = Vector3.ZERO
	state = State.IDLE
	clear_inventory()
	if trap_placer != null and trap_placer.has_method("clear_active_traps"):
		trap_placer.clear_active_traps()
	if visual_builder != null:
		visual_builder.set_cloak_visual(disguise_system.is_radar_cloaked())
	emit_signal("health_changed", player_id, health)

func heal_spy(amount: float, boost_sec: float = 0.0) -> void:
	health = clampf(health + amount, 0.0, 100.0)
	if boost_sec > 0.0:
		speed_boost_timer = maxf(speed_boost_timer, boost_sec)
	emit_signal("health_changed", player_id, health)

func get_dash_cooldown_ratio() -> float:
	return clampf(dash_cooldown / 1.6, 0.0, 1.0)

func trigger_jump_action() -> void:
	_jump_buffer = 0.14

func trigger_dash_action(override_dir: Vector3 = Vector3.ZERO) -> bool:
	if hidden_in_wardrobe or stun_timer > 0.0 or dash_cooldown > 0.0:
		return false
	var dir: Vector3 = override_dir
	dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = -global_transform.basis.z
		dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = Vector3.FORWARD
	_dash_dir = dir.normalized()
	dash_timer = 0.22
	dash_invuln_timer = 0.28
	dash_cooldown = 1.6
	if visual_builder != null and get_parent() != null:
		visual_builder.spawn_dash_ghost(get_parent())
	emit_signal("spy_dashed", player_id, global_position)
	return true

func get_nearby_prompt() -> String:
	if hidden_in_wardrobe:
		return "[%s] EXIT WARDROBE" % ("F" if player_id == 1 else ".")
	if interact_area == null:
		return ""
	for area: Area3D in interact_area.get_overlapping_areas():
		if area.has_method("get_prompt"):
			var p: String = String(area.call("get_prompt", self))
			if p != "":
				return p
	return ""

func _physics_process(delta: float) -> void:
	var prefix: String = "p%d_" % player_id
	if bounce_suit_timer > 0.0:
		bounce_suit_timer = maxf(0.0, bounce_suit_timer - delta)
	if dash_invuln_timer > 0.0:
		dash_invuln_timer = maxf(0.0, dash_invuln_timer - delta)
	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if speed_boost_timer > 0.0:
		speed_boost_timer = maxf(0.0, speed_boost_timer - delta)

	if hidden_in_wardrobe:
		velocity = Vector3.ZERO
		if health < 100.0:
			var prev_i: int = int(health)
			health = minf(100.0, health + 3.5 * delta)
			if int(health) != prev_i:
				emit_signal("health_changed", player_id, health)
		if not ai_controlled and Input.is_action_just_pressed(prefix + "interact"):
			if current_wardrobe != null and is_instance_valid(current_wardrobe) and current_wardrobe.has_method("interact"):
				current_wardrobe.call("interact", self)
			else:
				_try_interact()
		return

	if state == State.VICTORY:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		move_and_slide()
		return

	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		animator.trigger_land_squash()
	_was_on_floor = on_floor_now

	if on_floor_now:
		_coyote_timer = 0.12
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= gravity * delta

	if _jump_buffer > 0.0:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	if stun_timer > 0.0:
		stun_timer -= delta
		state = State.STUNNED
		is_sneaking_input = false
		expression_rig.set_expression(ExpressionRig.SpyExpr.DIZZY)
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		move_and_slide()
		return

	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
		velocity.x = _dash_dir.x * dash_speed
		velocity.z = _dash_dir.z * dash_speed
		state = State.RUN
		expression_rig.set_expression(ExpressionRig.SpyExpr.SMUG)
		move_and_slide()
		return

	var input_vec: Vector2 = Vector2.ZERO
	var sneaking: bool = false

	if ai_controlled and ai_driver != null:
		ai_driver.enabled = true
		input_vec = ai_driver.compute_ai_move(self, delta)
		sneaking = ai_driver.ai_sneaking
	else:
		if ai_driver != null:
			ai_driver.enabled = false
		if Input.is_action_just_pressed(prefix + "gadget"):
			gadget_system.activate(self)
		if Input.is_action_just_pressed(prefix + "cycle_gadget"):
			gadget_system.cycle_gadget()
		if Input.is_action_just_pressed(prefix + "plant_trap"):
			trap_placer.plant_trap(self)
		if Input.is_action_just_pressed(prefix + "cycle_disguise"):
			disguise_system.cycle_disguise()
		if Input.is_action_just_pressed(prefix + "interact"):
			_try_interact()
		if Input.is_action_just_pressed(prefix + "jump"):
			_jump_buffer = 0.12
		input_vec = Input.get_vector(prefix + "left", prefix + "right", prefix + "up", prefix + "down")
		if touch_move_override != Vector2.ZERO:
			input_vec = touch_move_override
		if InputMap.has_action(prefix + "dash") and Input.is_action_just_pressed(prefix + "dash"):
			trigger_dash_action(Vector3(input_vec.x, 0.0, input_vec.y))
		sneaking = Input.is_action_pressed(prefix + "sneak") or touch_sneak_override

	is_sneaking_input = sneaking

	var boost_mult: float = 1.35 if speed_boost_timer > 0.0 else 1.0
	var speed: float = (sneak_speed if sneaking else walk_speed) * boost_mult
	var dir: Vector3 = Vector3(input_vec.x, 0.0, input_vec.y).normalized()
	if dir != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, dir.x * speed, 34.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, 34.0 * delta)
		var target_yaw: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 14.0))
		state = State.SNEAK if sneaking else State.RUN
		expression_rig.set_expression(ExpressionRig.SpyExpr.SNEAKY if sneaking else ExpressionRig.SpyExpr.SMUG)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		state = State.SNEAK if sneaking else State.IDLE
		expression_rig.set_expression(ExpressionRig.SpyExpr.SNEAKY if sneaking else ExpressionRig.SpyExpr.NEUTRAL)

	if _jump_buffer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity * (1.45 if bounce_suit_timer > 0.0 else 1.0)
		_jump_buffer = 0.0
		_coyote_timer = 0.0

	if not is_on_floor():
		state = State.FALL
		expression_rig.set_expression(ExpressionRig.SpyExpr.PANIC)

	move_and_slide()

func _try_interact() -> void:
	for area: Area3D in interact_area.get_overlapping_areas():
		if is_sneaking_input and area.has_method("reclaim_trap"):
			if bool(area.call("reclaim_trap", self)):
				return
		if area.has_method("interact"):
			area.call("interact", self)
			return

func apply_trap_stun(duration: float, launch_impulse: Vector3 = Vector3.ZERO, damage: float = 15.0) -> void:
	if hidden_in_wardrobe or dash_invuln_timer > 0.0:
		return
	if gadget_system != null and gadget_system.shield_active:
		return
	if bounce_suit_timer > 0.0:
		velocity.y = maxf(velocity.y, 7.5)
		return
	stun_timer = duration
	velocity += launch_impulse
	state = State.STUNNED
	health = maxf(10.0, health - damage)
	if visual_builder != null:
		visual_builder.trigger_hit_flash()
	emit_signal("health_changed", player_id, health)
	emit_signal("trap_hit", player_id, global_position)

	if damage >= 20.0:
		if carrying_master_case:
			set_carrying_master_case(false)
			emit_signal("master_case_dropped", player_id, global_position + Vector3(-0.8, 0.3, 1.0))
		elif not carried_intel.is_empty():
			var dropped_code: String = carried_intel.pop_back()
			emit_signal("inventory_changed", player_id, carried_intel, carrying_master_case)
			emit_signal("intel_dropped", player_id, dropped_code, global_position + Vector3(0.8, 0.3, 1.0))
