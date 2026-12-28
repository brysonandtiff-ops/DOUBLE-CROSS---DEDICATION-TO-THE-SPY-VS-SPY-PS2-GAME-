extends Node
class_name SpyAnimator
## Procedural slapstick spy animator: swings stilt legs & arms, pops fedora,
## morphs 3D mouth per ExpressionRig, bobs Master Briefcase, inflates Bounce Suit,
## and celebrates with a victory dance.

var visual_root: SpyVisualBuilder
var hat_node: Node3D
var dizzy_stars: Node3D

var _base_scale: Vector3 = Vector3.ONE
var _base_hat_pos: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _hat_pop_height: float = 0.0
var _squash_offset: float = 0.0

func bind_builder(builder: SpyVisualBuilder) -> void:
	visual_root = builder
	hat_node = builder.hat_node
	dizzy_stars = builder.dizzy_stars_node
	_base_scale = visual_root.scale
	if hat_node != null:
		_base_hat_pos = hat_node.position

func trigger_land_squash() -> void:
	_squash_offset = 0.28

func _process(delta: float) -> void:
	# Do not extrapolate pose weights during a frame hitch.
	_time += delta
	delta = minf(delta, 1.0 / 15.0)
	if visual_root == null:
		return
	_squash_offset = move_toward(_squash_offset, 0.0, delta * 1.9)

	var body: Node = get_parent()
	var state_val: int = int(body.get("state")) if body != null and body.get("state") != null else 0
	var bounce_on: bool = float(body.get("bounce_suit_timer")) > 0.0 if body != null and body.get("bounce_suit_timer") != null else false
	var carrying_case: bool = bool(body.get("carrying_master_case")) if body != null and body.get("carrying_master_case") != null else false
	var leg_angle: float = 0.0
	var knee_bend: float = 0.0
	var arm_angle: float = 0.0
	var torso_sway: float = 0.0

	match state_val:
		1: # SNEAK
			visual_root.rotation.x = deg_to_rad(15.0)
			visual_root.rotation.z = lerpf(visual_root.rotation.z, 0.0, delta * 8.0)
			visual_root.position.y = absf(sin(_time * 6.5)) * 0.14
			leg_angle = sin(_time * 6.5) * 0.35
			knee_bend = 0.41
			arm_angle = -sin(_time * 6.5) * 0.30
			torso_sway = sin(_time * 6.5) * 0.06
			_hat_pop_height = lerpf(_hat_pop_height, 0.0, delta * 8.0)
			if dizzy_stars != null:
				dizzy_stars.visible = false
		2: # RUN
			visual_root.rotation.x = deg_to_rad(9.0)
			visual_root.rotation.z = lerpf(visual_root.rotation.z, 0.0, delta * 8.0)
			visual_root.position.y = absf(sin(_time * 13.5)) * 0.24
			leg_angle = sin(_time * 13.5) * 0.49
			knee_bend = 0.79
			arm_angle = -sin(_time * 13.5) * 0.62
			torso_sway = sin(_time * 13.5) * 0.09
			_hat_pop_height = lerpf(_hat_pop_height, 0.05, delta * 8.0)
			if dizzy_stars != null:
				dizzy_stars.visible = false
		3: # FALL / JUMP
			visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.0, delta * 8.0)
			leg_angle = sin(_time * 18.0) * 0.62
			knee_bend = 0.97
			arm_angle = -0.85
			_hat_pop_height = lerpf(_hat_pop_height, 0.48, delta * 11.0)
			if dizzy_stars != null:
				dizzy_stars.visible = false
		4: # STUNNED
			visual_root.rotation.z = sin(_time * 19.0) * 0.20
			leg_angle = sin(_time * 15.0) * 0.35
			arm_angle = sin(_time * 16.0) * 0.90
			_hat_pop_height = lerpf(_hat_pop_height, 0.62, delta * 12.0)
			if dizzy_stars != null:
				dizzy_stars.visible = true
				dizzy_stars.rotation.y += delta * 5.2
		5: # VICTORY dance!
			visual_root.position.y = absf(sin(_time * 9.0)) * 0.42
			visual_root.rotation.z = sin(_time * 4.5) * 0.14
			leg_angle = sin(_time * 9.0) * 0.35
			arm_angle = -2.2 + sin(_time * 11.0) * 0.35
			_hat_pop_height = absf(sin(_time * 9.0)) * 0.35
			if dizzy_stars != null:
				dizzy_stars.visible = false
		_: # IDLE
			visual_root.rotation = visual_root.rotation.lerp(Vector3(0, visual_root.rotation.y, 0), delta * 9.0)
			visual_root.position.y = lerpf(visual_root.position.y, sin(_time * 2.4) * 0.03, delta * 9.0)
			_hat_pop_height = lerpf(_hat_pop_height, 0.0, delta * 9.0)
			if dizzy_stars != null:
				dizzy_stars.visible = false

	if visual_root.left_leg_pivot != null and visual_root.right_leg_pivot != null:
		visual_root.left_leg_pivot.rotation.x = lerpf(visual_root.left_leg_pivot.rotation.x, leg_angle, delta * 14.0)
		visual_root.right_leg_pivot.rotation.x = lerpf(visual_root.right_leg_pivot.rotation.x, -leg_angle, delta * 14.0)

		# Fold the knee behind the hip as the foot swings back.
		var chase := minf(1.0, delta * 15.0)
		visual_root.left_knee.rotation.x = lerpf(visual_root.left_knee.rotation.x, -knee_bend * clampf(0.46 - leg_angle, 0, 1), chase)
		visual_root.right_knee.rotation.x = lerpf(visual_root.right_knee.rotation.x, -knee_bend * clampf(0.46 + leg_angle, 0, 1), chase)

	var lamp := visual_root.lamp_disguise_node.visible
	var blend := minf(1.0, delta * 12.0)
	if lamp:
		visual_root.lamp_shade.rotation.z = clampf(leg_angle * 0.22 + sin(_time*2.71)*0.035, -0.15, 0.15)
		visual_root.lamp_shade.position.y = 0.803 + 0.19 * _hat_pop_height
	var looking := sin(_time * 1.24) * (0.34 if lamp else 0.145) if state_val == 0 else 0.0
	visual_root.head_pivot.rotation.y = lerpf(visual_root.head_pivot.rotation.y, looking, blend)
	visual_root.head_pivot.rotation.z = lerpf(visual_root.head_pivot.rotation.z, 0.09 if lamp else torso_sway * 0.8, blend)

	if visual_root.left_arm_pivot != null and visual_root.right_arm_pivot != null:
		var gesture := 1.32 if carrying_case and state_val == 0 else 0.36 + knee_bend * 0.8
		visual_root.left_elbow.rotation.x = lerpf(visual_root.left_elbow.rotation.x, gesture, blend)
		visual_root.right_elbow.rotation.x = lerpf(visual_root.right_elbow.rotation.x, 0.16 if carrying_case else gesture, blend)
		visual_root.left_arm_pivot.rotation.z = lerpf(visual_root.left_arm_pivot.rotation.z, -0.38 if carrying_case and not lamp else -0.04, blend)
		visual_root.left_arm_pivot.rotation.x = lerpf(visual_root.left_arm_pivot.rotation.x, arm_angle, delta * 14.0)
		var right_target: float = -0.16 if carrying_case else -arm_angle
		if lamp:
			visual_root.right_arm_pivot.rotation.z = 0.25
		else:
			visual_root.right_arm_pivot.rotation.z = 0.03
		visual_root.right_arm_pivot.rotation.x = lerpf(visual_root.right_arm_pivot.rotation.x, right_target, delta * 14.0)

	if visual_root.torso_node != null:
		visual_root.torso_node.rotation.y = lerpf(visual_root.torso_node.rotation.y, torso_sway, delta * 10.0)

	if visual_root.carried_case_node != null and visual_root.carried_case_node.visible:
		visual_root.carried_case_node.rotation.z = sin(_time * 5.0) * 0.08 - visual_root.right_arm_pivot.rotation.z
		visual_root.carried_case_node.rotation.y = 0.46

	if visual_root.bounce_aura_node != null:
		visual_root.bounce_aura_node.visible = bounce_on
		if bounce_on:
			var s_pulse: float = 1.0 + sin(_time * 12.0) * 0.12
			visual_root.bounce_aura_node.scale = Vector3(s_pulse, 1.0 / s_pulse, s_pulse)

	# Morph expressive 3D mouth from ExpressionRig
	if visual_root.mouth_node != null and body != null:
		var erig: Node = body.get_node_or_null("ExpressionRig")
		var expr_id: int = int(erig.get("current_expression")) if erig != null and erig.get("current_expression") != null else 0
		var target_m_scale: Vector3 = Vector3(1.0, 1.0, 1.0)
		match expr_id:
			1: target_m_scale = Vector3(0.75, 0.7, 1.0) # SNEAKY
			2: target_m_scale = Vector3(0.65, 2.3, 1.2) # PANIC O-mouth
			3: target_m_scale = Vector3(1.1, 1.15, 1.0) # SMUG grin
			6: target_m_scale = Vector3(1.2, 1.8, 1.2) # DIZZY
		visual_root.mouth_node.scale = visual_root.mouth_node.scale.lerp(target_m_scale, delta * 12.0)
		if visual_root.left_brow != null and visual_root.right_brow != null:
			var brow_tilt: float = 0.0
			var brow_y: float = 0.208
			match expr_id:
				1: brow_tilt = 0.34; brow_y = 0.18 # SNEAKY scheming
				2: brow_tilt = -0.35; brow_y = 0.215 # PANIC raised
				3: brow_tilt = 0.22; brow_y = 0.197 # SMUG
				6: brow_tilt = -0.45; brow_y = 0.19 # DIZZY
			visual_root.left_brow.rotation.z = lerpf(visual_root.left_brow.rotation.z, -brow_tilt, delta * 12.0)
			visual_root.right_brow.rotation.z = lerpf(visual_root.right_brow.rotation.z, brow_tilt, delta * 12.0)
			visual_root.left_brow.position.y = lerpf(visual_root.left_brow.position.y, brow_y, delta * 12.0)
			visual_root.right_brow.position.y = lerpf(visual_root.right_brow.position.y, brow_y, delta * 12.0)

	if visual_root.marker_chevron != null:
		visual_root.marker_chevron.position.y = 0.98 + sin(_time * 4.5) * 0.08
		visual_root.marker_chevron.rotation.y += delta * 2.2

	var sq: Vector3 = Vector3(1.0 + _squash_offset, 1.0 - _squash_offset * 0.85, 1.0 + _squash_offset)
	if state_val == 3:
		sq = Vector3(0.88, 1.16, 0.88)
	visual_root.scale = visual_root.scale.lerp(_base_scale * sq, delta * 14.0)

	if hat_node != null:
		if visual_root.is_magenta_rival:
			# A fedora can fly off. The rival's spikes stay rooted in the scalp.
			hat_node.rotation.z = 0.107 + 0.19 * sin(_time*16.0) * _hat_pop_height
		else:
			hat_node.position = _base_hat_pos + Vector3(0.0, _hat_pop_height, 0.0)
