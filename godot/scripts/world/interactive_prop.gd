extends Area3D
class_name InteractiveProp

enum PropKind { BREAKABLE_TABLE, LAMP_STEALTH_PICKUP }
@export var prop_kind: PropKind = PropKind.BREAKABLE_TABLE

var _mesh_node: MeshInstance3D
var _broken: bool = false
signal prop_interacted(kind: int, actor: Node3D, world_pos: Vector3)

func _ready() -> void:
	add_to_group("interactive_props")
	_mesh_node = MeshInstance3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if prop_kind == PropKind.BREAKABLE_TABLE:
		mat.albedo_color = Color("#6B4B32")
		_mesh_node.mesh = LowPolyMeshKit.make_box(Vector3(1.6, 0.65, 1.0), mat)
		_mesh_node.position.y = 0.325
	else:
		mat.albedo_color = Color("#2CE6FF")
		mat.emission_enabled = true
		mat.emission = Color("#2CE6FF")
		mat.emission_energy_multiplier = 1.6
		_mesh_node.mesh = LowPolyMeshKit.make_tapered_prism(0.38, 0.24, 0.9, 6, mat)
		_mesh_node.position.y = 0.45
	add_child(_mesh_node)
	body_entered.connect(_on_body_entered)

func reset_prop() -> void:
	_broken = false
	if _mesh_node != null and prop_kind == PropKind.BREAKABLE_TABLE:
		_mesh_node.scale = Vector3.ONE
		_mesh_node.position.y = 0.325

func get_prompt(actor: Node3D) -> String:
	var pid: int = int(actor.get("player_id")) if actor.get("player_id") != null else 1
	var k: String = "F" if pid == 1 else "."
	if prop_kind == PropKind.BREAKABLE_TABLE and not _broken:
		return "[%s] SMASH TABLE" % k
	if prop_kind == PropKind.LAMP_STEALTH_PICKUP:
		return "[%s] EQUIP LAMP STEALTH" % k
	return ""

func _on_body_entered(body: Node3D) -> void:
	if prop_kind == PropKind.LAMP_STEALTH_PICKUP and body.is_in_group("spies"):
		interact(body)

func interact(actor: Node3D) -> void:
	if prop_kind == PropKind.BREAKABLE_TABLE and not _broken:
		_broken = true
		if _mesh_node != null:
			_mesh_node.scale = Vector3(1.3, 0.16, 1.3)
			_mesh_node.position.y = 0.05
	elif prop_kind == PropKind.LAMP_STEALTH_PICKUP:
		var disguise: Node = actor.get_node_or_null("DisguiseSystem")
		if disguise != null and disguise.has_method("set_disguise"):
			disguise.call("set_disguise", 3)
	emit_signal("prop_interacted", prop_kind, actor, global_position)
