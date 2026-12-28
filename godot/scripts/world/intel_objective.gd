extends Area3D
class_name IntelObjective
## The physical Master Spy Briefcase [CASE]! Carry it + all 4 Intel items to summon the Escape Chopper.

var _grace_timer: float = 0.0
var _mesh: MeshInstance3D
var _beacon: MeshInstance3D

signal master_case_picked_up(player_id: int, world_pos: Vector3)

func _ready() -> void:
	add_to_group("master_briefcase")
	add_to_group("intel_items")
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("#FF9F1C")
	mat.emission_enabled = true
	mat.emission = Color("#FF9F1C")
	mat.emission_energy_multiplier = 0.36
	_mesh = MeshInstance3D.new()
	_mesh.mesh = LowPolyMeshKit.make_beveled_briefcase(Vector3(0.72, 0.50, 0.24), mat)
	_mesh.position.y = 0.72
	add_child(_mesh)

	var bmat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_volumetric_lantern.gdshader",
		{"beam_color": Color(1.0, 0.62, 0.11, 0.45), "absorption": 1.15, "jitter_amount": 0.02}
	)
	_beacon = MeshInstance3D.new()
	_beacon.mesh = LowPolyMeshKit.make_cone_beam(0.08, 0.58, 3.8, 10, bmat)
	_beacon.position.y = 1.9
	add_child(_beacon)

	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _grace_timer > 0.0:
		_grace_timer -= delta
	if _mesh != null and visible:
		_mesh.rotation.y += delta * 2.4
		_mesh.position.y = 0.72 + sin(Time.get_ticks_msec() * 0.004) * 0.14

func drop_at(world_pos: Vector3) -> void:
	global_position = world_pos
	_grace_timer = 0.9
	visible = true

func reset_to_pedestal() -> void:
	global_position = Vector3(0.0, 0.1, 6.2)
	_grace_timer = 0.0
	visible = true

func _on_body_entered(body: Node3D) -> void:
	if not visible or _grace_timer > 0.0 or not body.is_in_group("spies"):
		return
	if body.has_method("set_carrying_master_case"):
		visible = false
		body.call("set_carrying_master_case", true)
		var pid: int = int(body.get("player_id")) if body.get("player_id") != null else 1
		emit_signal("master_case_picked_up", pid, global_position)
