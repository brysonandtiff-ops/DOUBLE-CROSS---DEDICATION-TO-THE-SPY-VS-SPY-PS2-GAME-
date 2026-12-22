extends Area3D
class_name HideWardrobe

var occupant: Node3D = null
var _peek_eyes: MeshInstance3D

signal spy_hid(spy: Node3D, world_pos: Vector3)
signal spy_exited(spy: Node3D, world_pos: Vector3)

func _ready() -> void:
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = Color("#3F2A1D")
	wood.roughness = 0.8
	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	body_mesh.mesh = LowPolyMeshKit.make_box(Vector3(1.4, 3.1, 0.95), wood)
	body_mesh.position.y = 1.55
	add_child(body_mesh)

	var trim: StandardMaterial3D = StandardMaterial3D.new()
	trim.albedo_color = Color("#B68B4C")
	trim.metallic = 0.45
	var crown: MeshInstance3D = MeshInstance3D.new()
	crown.mesh = LowPolyMeshKit.make_box(Vector3(1.52, 0.16, 1.05), trim)
	crown.position.y = 3.12
	add_child(crown)

	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.albedo_color = Color("#2CE6FF")
	emat.emission_enabled = true
	emat.emission = Color("#2CE6FF")
	emat.emission_energy_multiplier = 2.6
	_peek_eyes = MeshInstance3D.new()
	_peek_eyes.mesh = LowPolyMeshKit.make_box(Vector3(0.38, 0.09, 0.08), emat)
	_peek_eyes.position = Vector3(0.0, 2.25, 0.49)
	_peek_eyes.visible = false
	add_child(_peek_eyes)

func get_prompt(actor: Node3D) -> String:
	var pid: int = int(actor.get("player_id")) if actor.get("player_id") != null else 1
	var k: String = "F" if pid == 1 else "."
	if occupant == null:
		return "[%s] HIDE IN WARDROBE" % k
	if occupant == actor:
		return "[%s] EXIT WARDROBE" % k
	return "[%s] AMBUSH RIVAL!" % k

func interact(actor: Node3D) -> void:
	if occupant == null and actor.is_in_group("spies"):
		occupant = actor
		if actor.has_method("set_wardrobe_hidden"):
			actor.call("set_wardrobe_hidden", true, global_position + Vector3(0, 0.1, 1.1), self)
		var col: Color = actor.get("accent_color") if actor.get("accent_color") != null else Color("#2CE6FF")
		var mat: StandardMaterial3D = _peek_eyes.mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null:
			mat.albedo_color = col
			mat.emission = col
		_peek_eyes.visible = true
		emit_signal("spy_hid", actor, global_position)
	elif occupant == actor:
		eject_occupant(false)
	elif occupant != null and occupant != actor:
		eject_occupant(true)

func eject_occupant(ambushed: bool) -> void:
	if occupant == null:
		return
	var spy: Node3D = occupant
	occupant = null
	_peek_eyes.visible = false
	if spy.has_method("set_wardrobe_hidden"):
		spy.call("set_wardrobe_hidden", false, global_position + Vector3(0, 0.1, 1.35), null)
	if ambushed and spy.has_method("apply_trap_stun"):
		spy.call("apply_trap_stun", 1.3, Vector3(0, 7.5, 4.0), 15.0)
	emit_signal("spy_exited", spy, global_position)
