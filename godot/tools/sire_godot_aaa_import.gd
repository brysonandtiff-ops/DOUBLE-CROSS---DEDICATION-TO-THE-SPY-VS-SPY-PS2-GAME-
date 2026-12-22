@tool
extends EditorScenePostImport
class_name SireGodotAAAImport
## S.I.R.E. x HORIZON AAA EditorScenePostImport Lock (Anisotropy + Normal Scale + ORM + LODs)

const DEFAULT_NORMAL_SCALE: float = 1.0
const DEFAULT_AO_LIGHT_AFFECT: float = 0.25

func _post_import(scene: Node) -> Object:
	if scene == null:
		push_error("[SIRE-GODOT-AAA] FAIL-CLOSED: Imported scene is null.")
		return scene
	_lock_branch(scene, false)
	return scene

func _lock_branch(node: Node, in_skeleton: bool) -> void:
	var skinned: bool = in_skeleton or (node is Skeleton3D)
	if node is ImporterMeshInstance3D:
		var inst: ImporterMeshInstance3D = node as ImporterMeshInstance3D
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var imp_mesh: ImporterMesh = inst.mesh
		if imp_mesh != null and imp_mesh.get_surface_count() > 0:
			if imp_mesh.get_surface_lod_count(0) == 0:
				imp_mesh.generate_lods(60.0, 25.0, [])
				imp_mesh.create_shadow_mesh()
			for s_idx: int in range(imp_mesh.get_surface_count()):
				var mat: Material = imp_mesh.get_surface_material(s_idx)
				if mat is BaseMaterial3D:
					_lock_material(mat as BaseMaterial3D)
	for child: Node in node.get_children():
		_lock_branch(child, skinned)

func _lock_material(mat: BaseMaterial3D) -> void:
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if mat.normal_enabled:
		mat.normal_scale = DEFAULT_NORMAL_SCALE
	if mat.ao_enabled:
		mat.ao_light_affect = DEFAULT_AO_LIGHT_AFFECT
