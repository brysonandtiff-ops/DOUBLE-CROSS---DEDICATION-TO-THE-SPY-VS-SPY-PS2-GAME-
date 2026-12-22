extends Area3D
class_name SecretDoor

enum PassageType { REVOLVING_BOOKCASE, VENT_SHAFT, ELEVATOR }
@export var passage_type: PassageType = PassageType.REVOLVING_BOOKCASE
@export var destination_marker: NodePath
@export var cooldown_seconds: float = 1.0

var _locked_bodies: Dictionary = {}
signal passage_used(passage_type: int, spy: Node3D)

func _ready() -> void:
	_build_door_visual()
	body_entered.connect(_on_body_entered)

func _build_door_visual() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("#3D2B1F") if passage_type == PassageType.REVOLVING_BOOKCASE else Color("#1A2233")
	mat.emission_enabled = true
	mat.emission = Color("#2CE6FF") if passage_type == PassageType.VENT_SHAFT else Color("#B68B4C")
	mat.emission_energy_multiplier = 0.9
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = LowPolyMeshKit.make_box(Vector3(1.7, 2.6, 0.38), mat)
	mesh_inst.position.y = 1.3
	add_child(mesh_inst)

func _on_body_entered(body: Node3D) -> void:
	if not monitoring or not body.is_in_group("spies") or _locked_bodies.has(body):
		return
	var dest: Node3D = get_node_or_null(destination_marker) as Node3D
	if dest == null:
		return
	_locked_bodies[body] = true
	body.global_position = dest.global_position
	emit_signal("passage_used", passage_type, body)
	await get_tree().create_timer(cooldown_seconds).timeout
	_locked_bodies.erase(body)
