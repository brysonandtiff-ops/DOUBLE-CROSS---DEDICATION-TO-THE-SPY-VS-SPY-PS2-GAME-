extends Area3D
class_name SecretDossierPickup
## Collectible golden-cyan lore dossier hidden in each of the 5 Story Chapters.

@export var lore_id: String = "lore_hotel_guestbook"
@export var lore_title: String = "Signed Gala Guestbook"

var _collected: bool = false
var _mesh: MeshInstance3D
var _ring: MeshInstance3D
var _t: float = 0.0

signal dossier_collected(spy: Node3D, lore_id: String, lore_title: String, world_pos: Vector3)

func _ready() -> void:
	add_to_group("secret_dossiers")
	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.albedo_color = Color("#FFD080")
	gold.emission_enabled = true
	gold.emission = Color("#FF9F1C")
	gold.emission_energy_multiplier = 2.2
	_mesh = MeshInstance3D.new()
	_mesh.mesh = LowPolyMeshKit.make_box(Vector3(0.52, 0.66, 0.14), gold)
	_mesh.position.y = 0.72
	add_child(_mesh)

	var scan: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.17, 0.90, 1.0, 0.72), "pulse_speed": 3.8, "fresnel_power": 1.8}
	)
	_ring = MeshInstance3D.new()
	_ring.mesh = LowPolyMeshKit.make_ring(0.45, 0.68, 12, scan)
	_ring.position.y = 0.18
	add_child(_ring)

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = 0.95
	col.shape = sph
	add_child(col)

	var lbl: Label3D = Label3D.new()
	lbl.text = "LORE DOSSIER"
	lbl.modulate = Color("#FFD080")
	lbl.outline_modulate = Color("#080B12")
	lbl.outline_size = 6
	lbl.font_size = 22
	lbl.pixel_size = 0.011
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 1.45, 0.0)
	add_child(lbl)

	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _collected:
		return
	_t += delta
	if _mesh != null:
		_mesh.rotation.y += delta * 2.2
		_mesh.position.y = 0.72 + sin(_t * 3.8) * 0.14
	if _ring != null:
		_ring.rotation.y -= delta * 1.8

func get_prompt(_actor: Node3D) -> String:
	return "" if _collected else "[TOUCH] COLLECT LORE: " + lore_title

func reset_dossier() -> void:
	_collected = false
	visible = true

func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.is_in_group("spies"):
		return
	collect(body)

func collect(spy: Node3D) -> bool:
	if _collected:
		return false
	_collected = true
	visible = false
	emit_signal("dossier_collected", spy, lore_id, lore_title, global_position)
	return true
