extends CharacterBody3D
class_name RobotGuardAI

enum GuardState { PATROL, SUSPICIOUS, ALERT, STUNNED }

@export var waypoints: Array[NodePath] = []
@export var patrol_speed: float = 2.6
@export var chase_speed: float = 4.6
@export var vision_range: float = 8.5
@export var vision_angle_deg: float = 60.0

var state: GuardState = GuardState.PATROL
var _waypoint_index: int = 0
var _suspicion: float = 0.0
var _stun_timer: float = 0.0
var _summon_pos: Vector3 = Vector3.ZERO
var _summon_timer: float = 0.0
var _radar_dish: MeshInstance3D
var _cone_mat: ShaderMaterial
var _status_label: Label3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

signal guard_alerted(guard: Node3D, spy: Node3D)

func _ready() -> void:
	add_to_group("guards")
	_build_chunky_guard_mesh()

func reset_guard(start_pos: Vector3) -> void:
	global_position = start_pos
	velocity = Vector3.ZERO
	_suspicion = 0.0
	_stun_timer = 0.0
	_summon_timer = 0.0
	_waypoint_index = 0
	state = GuardState.PATROL
	_update_status_visuals()

func summon_to_alarm(pos: Vector3) -> void:
	_summon_pos = pos
	_summon_timer = 4.5

func _build_chunky_guard_mesh() -> void:
	var brass_mat: StandardMaterial3D = StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#B68B4C")
	brass_mat.metallic = 0.48
	brass_mat.roughness = 0.48

	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	body_mesh.mesh = LowPolyMeshKit.make_box(Vector3(0.95, 1.1, 0.85), brass_mat)
	body_mesh.position = Vector3(0.0, 0.65, 0.0)
	add_child(body_mesh)

	var amber_mat: StandardMaterial3D = StandardMaterial3D.new()
	amber_mat.albedo_color = Color("#FF9F1C")
	amber_mat.emission_enabled = true
	amber_mat.emission = Color("#FF9F1C")
	amber_mat.emission_energy_multiplier = 2.3
	var eye: MeshInstance3D = MeshInstance3D.new()
	eye.mesh = LowPolyMeshKit.make_box(Vector3(0.66, 0.18, 0.12), amber_mat)
	eye.position = Vector3(0.0, 0.92, -0.44)
	add_child(eye)

	_radar_dish = MeshInstance3D.new()
	_radar_dish.mesh = LowPolyMeshKit.make_tapered_prism(0.28, 0.06, 0.24, 6, brass_mat)
	_radar_dish.position = Vector3(0.0, 1.38, 0.0)
	add_child(_radar_dish)

	_cone_mat = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_volumetric_lantern.gdshader",
		{"beam_color": Color(1.0, 0.62, 0.11, 0.42), "absorption": 1.25, "jitter_amount": 0.025}
	)
	var cone_mesh: MeshInstance3D = MeshInstance3D.new()
	cone_mesh.mesh = LowPolyMeshKit.make_cone_beam(0.14, 2.55, 5.5, 10, _cone_mat)
	cone_mesh.rotation.x = deg_to_rad(90.0)
	cone_mesh.position = Vector3(0.0, 0.45, -3.1)
	add_child(cone_mesh)

	_status_label = Label3D.new()
	_status_label.text = ""
	_status_label.font_size = 48
	_status_label.outline_size = 10
	_status_label.outline_modulate = Color("#080B12")
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.no_depth_test = true
	_status_label.position = Vector3(0.0, 2.05, 0.0)
	add_child(_status_label)

func _update_status_visuals() -> void:
	if _status_label != null:
		match state:
			GuardState.SUSPICIOUS:
				_status_label.text = "?"
				_status_label.modulate = Color("#FFD080")
			GuardState.ALERT:
				_status_label.text = "!"
				_status_label.modulate = Color("#FF3B30")
			GuardState.STUNNED:
				_status_label.text = "★"
				_status_label.modulate = Color("#2CE6FF")
			_:
				_status_label.text = ""
	if _cone_mat != null:
		match state:
			GuardState.ALERT:
				_cone_mat.set_shader_parameter("beam_color", Color(1.0, 0.22, 0.18, 0.55))
			GuardState.SUSPICIOUS:
				_cone_mat.set_shader_parameter("beam_color", Color(1.0, 0.52, 0.10, 0.48))
			_:
				_cone_mat.set_shader_parameter("beam_color", Color(1.0, 0.62, 0.11, 0.36))

func _physics_process(delta: float) -> void:
	if _radar_dish != null:
		_radar_dish.rotation.y += delta * (5.5 if state == GuardState.ALERT else 2.2)
	if not is_on_floor():
		velocity.y -= gravity * delta
	if _stun_timer > 0.0:
		_stun_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		state = GuardState.STUNNED
		_update_status_visuals()
		move_and_slide()
		return

	var spotted_spy: Node3D = _scan_for_spy()
	if spotted_spy != null:
		var stealth_scale: float = 1.0
		var disguise: Node = spotted_spy.get_node_or_null("DisguiseSystem")
		if disguise != null and disguise.has_method("get_detection_multiplier"):
			stealth_scale = float(disguise.call("get_detection_multiplier"))
		_suspicion = minf(1.0, _suspicion + delta * 1.45 * stealth_scale)
		if _suspicion >= 1.0:
			if state != GuardState.ALERT:
				state = GuardState.ALERT
				emit_signal("guard_alerted", self, spotted_spy)
			_update_status_visuals()
			_move_toward(spotted_spy.global_position, chase_speed)
			if global_position.distance_to(spotted_spy.global_position) < 1.35:
				if spotted_spy.has_method("apply_trap_stun"):
					spotted_spy.call("apply_trap_stun", 1.2, Vector3(0.0, 6.5, 0.0), 22.0)
				_suspicion = 0.0
				state = GuardState.PATROL
			return
		elif _suspicion > 0.2:
			state = GuardState.SUSPICIOUS
	else:
		_suspicion = maxf(0.0, _suspicion - delta * 0.55)
		if _suspicion == 0.0:
			state = GuardState.PATROL

	_update_status_visuals()

	if _summon_timer > 0.0:
		_summon_timer -= delta
		_move_toward(_summon_pos, chase_speed)
		return

	_patrol_step()

func _patrol_step() -> void:
	if waypoints.is_empty():
		move_and_slide()
		return
	var target: Node3D = get_node_or_null(waypoints[_waypoint_index]) as Node3D
	if target == null:
		return
	if global_position.distance_to(target.global_position) < 0.7:
		_waypoint_index = (_waypoint_index + 1) % waypoints.size()
	_move_toward(target.global_position, patrol_speed)

func _move_toward(target_pos: Vector3, speed: float) -> void:
	var dir: Vector3 = target_pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		rotation.y = atan2(-dir.x, -dir.z)
	move_and_slide()

func _scan_for_spy() -> Node3D:
	var forward: Vector3 = -global_transform.basis.z
	for node: Node in get_tree().get_nodes_in_group("spies"):
		var spy: Node3D = node as Node3D
		if spy == null or bool(spy.get("hidden_in_wardrobe")):
			continue
		var offset: Vector3 = spy.global_position - global_position
		if offset.length() > vision_range:
			continue
		if rad_to_deg(forward.angle_to(offset.normalized())) <= vision_angle_deg * 0.5:
			return spy
	return null

func distract(duration: float) -> void:
	apply_trap_stun(maxf(duration, _stun_timer))

func apply_trap_stun(duration: float, _impulse: Vector3 = Vector3.ZERO, _dmg: float = 0.0) -> void:
	_stun_timer = duration
	_suspicion = 0.0
	state = GuardState.STUNNED
	_update_status_visuals()
