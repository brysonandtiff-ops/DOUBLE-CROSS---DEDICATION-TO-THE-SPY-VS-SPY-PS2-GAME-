extends Node3D
class_name CCTVTurret

@export var sweep_speed: float = 0.9
@export var sweep_angle_deg: float = 55.0

var powered: bool = true
var _time: float = 0.0
var _piv: Node3D
var _beam_area: Area3D
var _beam_mat: ShaderMaterial
var _cooldown: float = 0.0

signal camera_spotted_spy(spy: Node3D, world_pos: Vector3)

func _ready() -> void:
	add_to_group("cctv_cameras")
	_piv = Node3D.new()
	add_child(_piv)

	var brass: StandardMaterial3D = StandardMaterial3D.new()
	brass.albedo_color = Color("#B68B4C")
	brass.metallic = 0.5
	var cam_box: MeshInstance3D = MeshInstance3D.new()
	cam_box.mesh = LowPolyMeshKit.make_box(Vector3(0.36, 0.28, 0.56), brass)
	_piv.add_child(cam_box)

	var lens_mat: StandardMaterial3D = StandardMaterial3D.new()
	lens_mat.albedo_color = Color("#FF2FA6")
	lens_mat.emission_enabled = true
	lens_mat.emission = Color("#FF2FA6")
	lens_mat.emission_energy_multiplier = 2.5
	var lens: MeshInstance3D = MeshInstance3D.new()
	lens.mesh = LowPolyMeshKit.make_octa_sphere(0.10, 0.20, 2, 6, lens_mat)
	lens.position = Vector3(0.0, -0.02, -0.30)
	_piv.add_child(lens)

	_beam_area = Area3D.new()
	_beam_area.position = Vector3(0.0, -1.8, -2.4)
	_beam_mat = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_volumetric_lantern.gdshader",
		{"beam_color": Color(1.0, 0.18, 0.45, 0.45), "absorption": 1.35, "jitter_amount": 0.025}
	)
	var cone_mesh: MeshInstance3D = MeshInstance3D.new()
	cone_mesh.mesh = LowPolyMeshKit.make_cone_beam(0.12, 1.68, 4.6, 10, _beam_mat)
	cone_mesh.rotation.x = deg_to_rad(52.0)
	_beam_area.add_child(cone_mesh)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 1.6
	col.shape = sph
	_beam_area.add_child(col)
	_beam_area.body_entered.connect(_on_beam_entered)
	_piv.add_child(_beam_area)

func set_powered(on: bool) -> void:
	powered = on
	if _beam_area != null:
		_beam_area.visible = on
		_beam_area.monitoring = on

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
	if not powered:
		return
	_time += delta * sweep_speed
	_piv.rotation.y = deg_to_rad(sin(_time) * sweep_angle_deg)

func _on_beam_entered(body: Node3D) -> void:
	if not powered or _cooldown > 0.0 or not body.is_in_group("spies"):
		return
	var disg: Node = body.get_node_or_null("DisguiseSystem")
	if disg != null and disg.has_method("is_radar_cloaked") and bool(disg.call("is_radar_cloaked")):
		return
	_cooldown = 3.0
	emit_signal("camera_spotted_spy", body, body.global_position)
