extends Node3D
## A bellhop on wheels. No collision body, damage, navigation or inventory changes.
## Batch the static pieces by material and share their geometry between deliveries.

var microphone: Node3D
var _parts: Dictionary = {}

func _paint(hex: String, glow: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = 0.53
	if glow > 0:
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = glow
	return mat

func _part(mesh: ArrayMesh, mat: Material, at: Vector3, wheel := false) -> void:
	if not _parts.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[mat] = st
	var axis := Basis(Vector3.BACK, PI * 0.5) if wheel else Basis.IDENTITY
	_parts[mat].append_from(mesh, 0, Transform3D(axis, at))

func _batch(parent: Node3D) -> void:
	var mesh := ArrayMesh.new()
	for mat: Material in _parts:
		var st: SurfaceTool = _parts[mat]
		st.set_material(mat)
		st.commit(mesh)
	_parts.clear()
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	parent.add_child(piece)

func build() -> void:
	var gold := _paint("#FFB84B", 0.22)
	var coat := _paint("#28304B")
	var cream := _paint("#FFF1D0", 0.22)
	var cherry := _paint("#FF275F", 0.42)
	var eyes := _paint("#52FCFC", 1.2)
	var flame := _paint("#FF9823", 2.0)
	for x: float in [-0.57, 0.57]:
		for z: float in [-0.37, 0.37]:
			_part(LowPolyMeshKit.make_tapered_prism(0.18, 0.18, 0.16, 8), coat, Vector3(x, 0.18, z), true)
	_part(LowPolyMeshKit.make_box(Vector3(1.42, 0.55, 1.05)), coat, Vector3(0, 0.55, 0))
	for y: float in [0.31, 0.85]:
		_part(LowPolyMeshKit.make_box(Vector3(1.54, 0.09, 1.14)), gold, Vector3(0, y, 0))
	for x: float in [-0.19, 0.19]:
		_part(LowPolyMeshKit.make_box(Vector3(0.12, 0.23, 0.04)), eyes, Vector3(x, 0.59, 0.54))
	# Strawberry sponge with a conspicuously large fire hazard.
	for tier: int in range(2):
		var radius := 0.5 - tier * 0.165
		var y := 1.05 + tier * 0.32
		_part(LowPolyMeshKit.make_tapered_prism(radius, radius, 0.31, 12), cherry, Vector3(-0.11, y, 0))
		_part(LowPolyMeshKit.make_tapered_prism(radius + 0.02, radius + 0.02, 0.13, 12), cream, Vector3(-0.11, y + 0.10, 0))
		_part(LowPolyMeshKit.make_tapered_prism(radius + 0.01, radius + 0.01, 0.035, 12), cream, Vector3(-0.11, y - 0.06, 0))
	for i: int in range(6):
		var a := i * TAU / 6.0
		_part(LowPolyMeshKit.make_octa_sphere(0.068, 0.14, 3, 6), cherry, Vector3(-0.11 + cos(a) * 0.255, 1.57, sin(a) * 0.255))
	_part(LowPolyMeshKit.make_tapered_prism(0.059, 0.059, 0.33, 8), eyes, Vector3(-0.11, 1.7, 0))
	_part(LowPolyMeshKit.make_tapered_prism(0.09, 0.001, 0.23, 7), flame, Vector3(-0.11, 1.99, 0))
	_batch(self)
	microphone = Node3D.new()
	microphone.name = "Microphone"
	microphone.position = Vector3(0.59, 0.89, -0.2)
	add_child(microphone)
	_part(LowPolyMeshKit.make_tapered_prism(0.05, 0.035, 1.60, 7), gold, Vector3(0, 0.8, 0))
	_part(LowPolyMeshKit.make_octa_sphere(0.19, 0.44, 4, 8), coat, Vector3(0, 1.68, 0))
	_part(LowPolyMeshKit.make_tapered_prism(0.196, 0.196, 0.07, 8), gold, Vector3(0, 1.68, 0))
	_batch(microphone)
	microphone.hide()

func share_geometry(first: Node3D) -> void:
	var body := MeshInstance3D.new()
	body.mesh = first.get_child(0).mesh
	add_child(body)
	microphone = first.get_node("Microphone").duplicate()
	add_child(microphone)
