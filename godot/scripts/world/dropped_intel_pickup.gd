extends Area3D
class_name DroppedIntelPickup

var item_code: String = "M"
var _grace_timer: float = 0.85
var _mesh: MeshInstance3D

signal dropped_intel_recovered(spy: Node3D, code: String, world_pos: Vector3)

func _ready() -> void:
	add_to_group("intel_items")
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("#2BFF88")
	mat.emission_enabled = true
	mat.emission = Color("#2BFF88")
	mat.emission_energy_multiplier = 2.6
	_mesh = MeshInstance3D.new()
	_mesh.mesh = LowPolyMeshKit.make_box(Vector3(0.45, 0.45, 0.18), mat)
	_mesh.position.y = 0.55
	add_child(_mesh)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.85
	col.shape = sph
	add_child(col)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _grace_timer > 0.0:
		_grace_timer -= delta
	if _mesh != null:
		_mesh.rotation.y += delta * 3.2

func _on_body_entered(body: Node3D) -> void:
	if _grace_timer > 0.0 or not body.is_in_group("spies"):
		return
	if body.has_method("has_intel_item") and not bool(body.call("has_intel_item", item_code)):
		body.call("give_intel_item", item_code)
		emit_signal("dropped_intel_recovered", body, item_code, global_position)
		queue_free()
