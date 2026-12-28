extends RefCounted
## One rigid ArrayMesh per moving part. UVs land in the centre of a shared
## 16x16 colour table, so the whole costume needs one small diffuse material.
const SIDE := 16
var _st := SurfaceTool.new()
var _palette := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
var _inks := {}
var _fabric := StandardMaterial3D.new()

func _init() -> void:
	_fabric.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fabric.roughness = 0.68
	_fabric.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish() -> StandardMaterial3D:
	_fabric.albedo_texture = ImageTexture.create_from_image(_palette)
	return _fabric

func _uv(color: Color) -> Vector2:
	if not _inks.has(color):
		var i := _inks.size()
		assert(i < SIDE * SIDE)
		var pixel := Vector2i(i % SIDE, i >> 4)
		_palette.set_pixelv(pixel, color)
		_inks[color] = (Vector2(pixel) + Vector2(0.5, 0.5)) / float(SIDE)
	return _inks[color]

func mount(parent: Node3D, title: String, offset := Vector3.ZERO, override: Material = null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = title
	_st.set_material(_fabric if override == null else override)
	_st.index()
	part.mesh = _st.commit()
	parent.add_child(part)
	part.position = offset
	_st.clear()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return part

func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color, outward := Vector3.FORWARD) -> void:
	# Godot uses clockwise front faces. Derive flat normals even for asymmetric cuts.
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		return
	var flip := n.dot(outward) < 0.0
	_st.set_normal((-n if flip else n).normalized())
	_st.set_uv(_uv(color))
	_st.add_vertex(a)
	_st.add_vertex(c if flip else b)
	_st.add_vertex(b if flip else c)

func patch(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward := Vector3.FORWARD) -> void:
	triangle(a, b, c, color, outward)
	triangle(a, c, d, color, outward)

## A shaped section joining two oval cross-sections. Vector2 gives X/Z radii.
func cut(a: Vector3, b: Vector3, lo: Vector2, hi: Vector2, color: Color, sides := 8, caps := true) -> void:
	for i in range(sides):
		var u := Vector2.from_angle(TAU * (i - 0.5) / sides)
		var v := Vector2.from_angle(TAU * (i + 0.5) / sides)
		var p := a + Vector3(u.x * lo.x, 0, u.y * lo.y)
		var q := a + Vector3(v.x * lo.x, 0, v.y * lo.y)
		var r := b + Vector3(v.x * hi.x, 0, v.y * hi.y)
		var s := b + Vector3(u.x * hi.x, 0, u.y * hi.y)
		patch(p, q, r, s, color, Vector3(u.x + v.x, 0, u.y + v.y))
		if caps:
			triangle(a, p, q, color, Vector3.DOWN)
			triangle(b, r, s, color, Vector3.UP)

func hoop(bottom: float, top: float, lower: float, upper: float, color: Color, sides := 10) -> void:
	cut(Vector3.UP * bottom, Vector3.UP * top, Vector2.ONE * lower, Vector2.ONE * upper, color, sides)

func disc(center: Vector3, radii: Vector2, color: Color, sides := 10) -> void:
	for i in range(sides):
		var p := radii * Vector2.from_angle(TAU * i / sides)
		var q := radii * Vector2.from_angle(TAU * (i + 1) / sides)
		triangle(center, center + Vector3(p.x, p.y, 0), center + Vector3(q.x, q.y, 0), color)

func block(center: Vector3, size: Vector3, color: Color) -> void:
	var v := Vector3.UP * (size.y * 0.5)
	var wh := Vector2(size.x, size.z) * 0.70710678
	cut(center - v, center + v, wh, wh, color, 4)
