extends Node
class_name SpyAnimator
## Pose the costume in its own coordinate space. Never move the body or
## rotate the player's movement frame to make the spies face their audience.

enum Beat { FREE, PARTNER, LAMP, FOOLED, SPOTTED }
var visual_root: SpyVisualBuilder
var hat_node: Node3D
var dizzy_stars: Node3D
var _spy: SpyController
var _base_scale: Vector3
var _rest: Dictionary = {}
var _hat_roll: float
var _beat := Beat.FREE
var _beat_time := 0.0
var _time := 0.0
var _stride := 0.0
var _pace := 0.0
var _landing := 0.0
var _pelvis_y := 0.0
var _lean := Vector3.ZERO
var _hat_height := 0.0
var _hat_speed := 0.0
var _hat_drive := 0.0

func bind_builder(builder: SpyVisualBuilder) -> void:
	_spy = get_parent() as SpyController
	visual_root = builder
	hat_node = builder.hat_node
	dizzy_stars = builder.dizzy_stars_node
	_base_scale = builder.scale
	_hat_roll = hat_node.rotation.z
	_rest.clear()
	for joint: Node3D in [hat_node, builder.lamp_shade, builder.head_pivot,
			builder.left_arm_pivot, builder.right_arm_pivot, builder.torso_node,
			builder.lamp_disguise_node, builder.bellhop_luggage_node, builder.tiny_tux_node,
			builder.left_brow, builder.right_brow]:
		_rest[joint] = joint.position

func set_lamp_beat(role: int, time: float) -> void:
	_beat = role as Beat
	_beat_time = maxf(0.0, time)

func trigger_land_squash() -> void:
	_landing = 1.0

# The contact foot travels back at running speed. The returning knee tucks
# under the coat, swings past the contact foot, then extends for the next step.
func _step(phase: float, reach: float, lift: float) -> Vector2:
	if phase < 0.5:
		return Vector2((1.0 - 4.0 * phase) * reach, 0.0)
	var t := (phase - 0.5) * TAU
	return Vector2(-cos(t) * reach, sin(t) * lift)

# Two-link solve for the long legs. Distances include the baked offsets of
# each shin and shoe. Reaching forward is a positive rotation around local X.
func _leg(thigh: Node3D, shin: Node3D, foot: Vector2, splay: float, blend: float) -> void:
	var height := (thigh.position.y + visual_root.position.y - foot.y) / cos(splay)
	var d := clampf(Vector2(foot.x, height).length(), 0.2, 2.036)
	var hip := atan2(foot.x, height) + acos(clampf((d*d - 0.061) / (2.006*d), -1, 1))
	var knee := acos(clampf((d*d - 2.074) / 2.073, -1, 1))
	thigh.rotation.x = lerpf(thigh.rotation.x, hip - 0.081, blend)
	thigh.rotation.z = lerpf(thigh.rotation.z, splay, blend)
	shin.rotation.x = lerpf(shin.rotation.x, 0.066 - knee, blend)

# Project the shoe's elliptical sole onto the floor, including the
# shin's pitch and the splayed leg. This is independent of player yaw.
func _sole(thigh: Node3D, shin: Node3D, side: float) -> float:
	var shoe := visual_root.transform * thigh.transform * shin.transform
	var centre := shoe * Vector3(0.04*side, -1.033, -0.015)
	return centre.y - Vector2(0.109*shoe.basis.x.y, 0.243*shoe.basis.z.y).length()

func _process(delta: float) -> void:
	if visual_root == null:
		return
	_time += delta
	var dt := minf(delta, 1.0 / 15.0)
	var ease := 1.0 - exp(-16.0 * dt)
	var fast := 1.0 - exp(-32.0 * dt)
	var v := visual_root
	var lamp := v.lamp_disguise_node.visible
	var carrying := _spy.carrying_master_case
	var state := _spy.state
	var run := state == SpyController.State.RUN
	var sneak := state == SpyController.State.SNEAK
	var stunned := state == SpyController.State.STUNNED
	var jump := state == SpyController.State.FALL
	var dance := state == SpyController.State.VICTORY
	var speed := Vector2(_spy.velocity.x, _spy.velocity.z).length()
	var stride_length := 2.8 if sneak else 3.36
	var speed_ratio := clampf(speed / (3.3 if sneak else 6.8), 0.0, 1.0)
	_pace = lerpf(_pace, speed_ratio if run or sneak else 0.0, ease)
	_stride = fposmod(_stride + dt * minf(speed / stride_length, 2.9), 1.0)
	var swing := cos(_stride * TAU) * _pace
	var bounce := sin(_stride * TAU * 2.0 - 0.6) * _pace
	var side := 1.0 if v.is_magenta_rival else -1.0
	var t := _beat_time
	var quiet := not (stunned or jump or dance or run) and speed < 0.45
	var partner := 1.0 if _beat == Beat.PARTNER and quiet else 0.0
	var pot := 1.0 if _beat == Beat.LAMP and lamp else 0.0
	var win := (1.0 - smoothstep(0.62, 1.2, t)) if _beat == Beat.FOOLED and quiet else 0.0
	var alarm := (1.0 - smoothstep(0.28, 0.8, t)) if _beat == Beat.SPOTTED and not stunned else 0.0
	var recoil := partner * exp(-3.6*t) * sin(12.0*t)
	var shiver := pot * smoothstep(1.75, 2.9, t) * sin(31.0*t)
	var breath := sin(_time*2.5 + side)
	var hop := maxf(sin(_time*9.4), 0.0) if dance else 0.0
	_landing = move_toward(_landing, 0.0, dt * 4.8)
	var depth := 0.028 + 0.014*breath + 0.25*_landing
	depth += 0.38 if sneak else _pace*(0.15 - 0.08*bounce)
	depth += (0.28 + 0.085*sin(t*7.0))*partner + 0.29*pot + 0.13*win
	depth += 0.26 if stunned else 0.0
	_pelvis_y = lerpf(_pelvis_y, hop*0.41 - depth, fast)
	v.position.y = _pelvis_y
	var reach := _pace*stride_length*0.25
	var lift := _pace*(0.41 if sneak else 1.06)
	var left := _step(_stride, reach, lift)
	var right := _step(fposmod(_stride+0.5, 1.0), reach, lift)
	left.x += 0.43*partner - 0.32*pot
	right.x += 0.47*pot - 0.36*partner
	var spread := 0.045 + 0.28*partner + 0.22*pot + 0.16*alarm
	if jump:
		left = Vector2(0.84, 0.97)
		right = Vector2(-0.91, 0.56)
	elif stunned or dance:
		left = Vector2(0.22, maxf(0.0, sin(_time*13.0))*0.62)
		right = Vector2(0.22, maxf(0.0, -sin(_time*13.0))*0.62)
		spread = 0.28
	_leg(v.left_leg_pivot, v.left_knee, left, -spread, fast)
	_leg(v.right_leg_pivot, v.right_knee, right, spread, fast)

	# Pivot above the hips so the feet stay under the coat when the spy
	# leans in for the punchline or flings their hands into the air.
	var pitch := 0.35 if sneak else _pace*0.24
	pitch += 0.23*partner - 0.65*recoil - 0.10*pot - 0.26*alarm
	var roll := side*(0.18*partner - 0.13*pot + 0.09*shiver) + swing*0.06
	if stunned or dance:
		roll = sin(_time*(15.0 if stunned else 6.5))*0.24
	_lean = _lean.lerp(Vector3(-pitch, -swing*0.19, -roll), ease)
	var swivel := Basis.from_euler(_lean)
	var waist := Vector3.UP*2.03
	for joint: Node3D in [v.head_pivot, v.torso_node, v.left_arm_pivot, v.right_arm_pivot,
			v.lamp_disguise_node, v.bellhop_luggage_node, v.tiny_tux_node]:
		joint.position = waist + swivel*(Vector3(_rest[joint]) - waist)
	v.torso_node.rotation = _lean
	v.lamp_disguise_node.rotation = _lean
	v.tiny_tux_node.rotation = _lean
	v.bellhop_luggage_node.rotation = _lean

	var flail := sin(_time*16.0) if stunned else 0.0
	var raised := 2.37 if dance else (1.28 if jump or stunned else 0.0)
	var wave := partner*(1.0 + 0.27*sin(8.0*t)) + 1.5*alarm + 1.55*win
	var free_arm := -swing*0.92 + flail*0.90 + 0.64*partner
	var case_arm := -0.18 if carrying else swing*0.92 - flail*0.90 - partner*0.31
	v.left_arm_pivot.rotation = v.left_arm_pivot.rotation.lerp(Vector3(free_arm, 0, -0.06-raised-wave), ease)
	v.right_arm_pivot.rotation = v.right_arm_pivot.rotation.lerp(Vector3(case_arm, 0, 0.06 + (0.29 if carrying else raised + alarm + 0.43*partner)), ease)
	var bend := 0.34 + 0.74*_pace
	v.left_elbow.rotation.x = lerpf(v.left_elbow.rotation.x, bend + 0.54*partner, ease)
	v.right_elbow.rotation.x = lerpf(v.right_elbow.rotation.x, 0.21 if carrying else bend + 0.50*partner, ease)
	if carrying:
		# The wrist counters the forearm so the case hangs under the grip.
		v.carried_case_node.rotation = Vector3(-case_arm - 0.17 + 0.17*swing, 0.84, -v.right_arm_pivot.rotation.z + 0.08*breath)

	var glance := side*(0.17*partner + 0.18*pot + 0.05*shiver)
	var nod := 0.12*sin(t*9.0)*partner - 0.15*win
	var tilt := _lean.z*0.5 + side*(0.19*pot + 0.12*win)
	v.head_pivot.rotation = v.head_pivot.rotation.lerp(Vector3(nod, glance + 0.10*breath, tilt), ease)
	var talk := partner + pot*smoothstep(0.68, 0.82, t)
	var shock := maxf(partner, alarm) if not jump and not stunned else 1.0
	var grin := pot + win
	var open := 1.0 + 0.69*shock + 0.23*talk*sin(t*21.0) + 0.26*grin
	v.mouth_node.scale = v.mouth_node.scale.lerp(Vector3(1.0 - 0.24*shock + 0.19*grin, open, 1.0), fast)
	var arch := 0.20 if sneak or run else 0.0
	arch += 0.33*partner - 0.46*alarm - 0.13*pot - (0.49 if stunned else 0.0)
	for brow: MeshInstance3D in [v.left_brow, v.right_brow]:
		var sign_x := -1.0 if brow == v.left_brow else 1.0
		brow.rotation.z = lerpf(brow.rotation.z, sign_x*arch + 0.24*grin, ease)
		brow.position.y = lerpf(brow.position.y, Vector3(_rest[brow]).y + 0.036*shock + 0.032*sign_x*grin, ease)
	v.pupils.position = v.pupils.position.lerp(Vector3(side*0.029*(pot+partner), 0.01*shock, 0), fast)

	# A delayed fedora spring carries the head's motion through sudden stops.
	var drive := maxf(0.0, 0.12*_pace + 0.09*bounce + 0.48*alarm + 0.46*recoil + 0.29*hop)
	if jump or stunned:
		drive = 0.41 if jump else 0.56
	_hat_drive = lerpf(_hat_drive, drive, fast)
	_hat_speed = (_hat_speed + (_hat_drive - _hat_height)*dt*265.0) / (1.0 + 15.0*dt)
	_hat_height = clampf(_hat_height + _hat_speed*dt, 0.0, 0.68)
	if not v.is_magenta_rival:
		hat_node.position = Vector3(_rest[hat_node]) + Vector3.UP*_hat_height
	hat_node.rotation.z = _hat_roll + 0.36*_hat_height*sin(_time*14.0)
	v.lamp_shade.rotation.z = 0.04*breath + 0.08*shiver + swing*0.11
	v.lamp_shade.position.y = Vector3(_rest[v.lamp_shade]).y + 0.17*_hat_height + 0.026*shiver
	dizzy_stars.visible = stunned
	if stunned:
		dizzy_stars.rotation.y += dt * 5.2
	v.bounce_aura_node.visible = _spy.bounce_suit_timer > 0.0
	if v.bounce_aura_node.visible:
		var pulse := 1.0 + sin(_time * 12.0) * 0.12
		v.bounce_aura_node.scale = Vector3(pulse, 1.0/pulse, pulse)
	v.marker_chevron.position.y = 0.98 + sin(_time * 4.5) * 0.08
	v.marker_chevron.rotation.y += dt * 2.2
	var squash := 0.14*_landing - (0.06 if jump else 0.0)
	v.scale = v.scale.lerp(_base_scale * Vector3(1.0 + squash, 1.0 - squash, 1.0 + squash), ease)
	if not jump and not dance:
		var floor_y := minf(_sole(v.left_leg_pivot, v.left_knee, -1.0), _sole(v.right_leg_pivot, v.right_knee, 1.0))
		v.position.y -= clampf(floor_y, -0.24, 0.15)
