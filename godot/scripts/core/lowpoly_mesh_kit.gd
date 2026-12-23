extends RefCounted
class_name LowPolyMeshKit
## Procedural faceted ArrayMesh kit for DOUBLE CROSS V13.
## Produces crisp low-poly PS2/Neon Cyber geometry with clean normals and UVs
## so zero PrimitiveMesh nodes remain and all 5 HORIZON shaders bind natively.

static var _shader_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}

static func clear_caches() -> void:
	_shader_cache.clear()
	_tex_cache.clear()

static func make_shader_material(shader_path: String, params: Dictionary = {}) -> ShaderMaterial:
	var sh: Shader = _shader_cache.get(shader_path, null) as Shader
	if sh == null:
		sh = load(shader_path) as Shader
		if sh != null:
			_shader_cache[shader_path] = sh
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	for key: String in params.keys():
		mat.set_shader_parameter(key, params[key])
	return mat

static func make_checker_texture(col_a: Color, col_b: Color, cells: int = 4) -> ImageTexture:
	var key: String = "chk_%s_%s_%d" % [col_a.to_html(false), col_b.to_html(false), cells]
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var cell_px: int = maxi(1, sz / maxi(1, cells))
	for y: int in range(sz):
		for x: int in range(sz):
			var odd: bool = (((x / cell_px) + (y / cell_px)) % 2) == 1
			var c: Color = col_b if odd else col_a
			if (x % cell_px == 0) or (y % cell_px == 0):
				c = c.lightened(0.08)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func make_stripe_texture(base: Color, stripe: Color, stripes: int = 8) -> ImageTexture:
	var key: String = "str_%s_%s_%d" % [base.to_html(false), stripe.to_html(false), stripes]
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture
	var sz: int = 64
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var band: int = maxi(1, sz / maxi(1, stripes))
	for y: int in range(sz):
		for x: int in range(sz):
			var hit: bool = (((x + y) / band) % 2) == 0
			img.set_pixel(x, y, stripe if hit else base)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func make_flat_normal_texture() -> ImageTexture:
	var key: String = "nrm_flat"
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture
	var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 1.0, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func make_orm_texture(ao: float, rough: float, metal: float) -> ImageTexture:
	var key: String = "orm_%.2f_%.2f_%.2f" % [ao, rough, metal]
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture
	var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(clampf(ao, 0.0, 1.0), clampf(rough, 0.04, 1.0), clampf(metal, 0.0, 1.0), 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func make_pbr_material(tex: Texture2D, tint: Color = Color.WHITE, rough: float = 0.68, metal: float = 0.08) -> ShaderMaterial:
	return make_shader_material("res://shaders/horizon_pbr_standard.gdshader", {
		"tex_albedo": tex,
		"tex_normal": make_flat_normal_texture(),
		"albedo_tint": tint,
		"roughness_scalar": rough,
		"metallic_scalar": metal,
		"normal_scale": 1.0,
	})

static func make_orm_material(tex: Texture2D, ao: float = 0.92, rough: float = 0.62, metal: float = 0.18, emit_col: Color = Color.BLACK, emit_str: float = 0.0) -> ShaderMaterial:
	return make_shader_material("res://shaders/horizon_orm_advanced.gdshader", {
		"tex_albedo": tex,
		"tex_orm": make_orm_texture(ao, rough, metal),
		"tex_normal": make_flat_normal_texture(),
		"emission_color": emit_col,
		"emission_strength": emit_str,
	})

static func make_box(size: Vector3, mat: Material = null) -> ArrayMesh:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = [
		[Vector3(0, 1, 0), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz)],
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz)],
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz)],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		_add_quad(st, f[1], f[2], f[3], f[4], n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func make_tapered_prism(bottom_r: float, top_r: float, height: float, sides: int = 6, mat: Material = null, capped: bool = true) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hy: float = height * 0.5
	var n_sides: int = maxi(3, sides)
	for i: int in range(n_sides):
		var u0: float = float(i) / float(n_sides)
		var u1: float = float(i + 1) / float(n_sides)
		var a0: float = TAU * u0
		var a1: float = TAU * u1
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)

		var b0: Vector3 = Vector3(c0 * bottom_r, -hy, s0 * bottom_r)
		var b1: Vector3 = Vector3(c1 * bottom_r, -hy, s1 * bottom_r)
		var t1: Vector3 = Vector3(c1 * top_r, hy, s1 * top_r)
		var t0: Vector3 = Vector3(c0 * top_r, hy, s0 * top_r)
		var n: Vector3 = (b1 - b0).cross(t0 - b0).normalized()
		if n.length_squared() < 0.001:
			n = Vector3(c0, 0.0, s0).normalized()
		_add_quad(st, b0, b1, t1, t0, n, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0))

		if capped:
			if top_r > 0.001:
				var top_c: Vector3 = Vector3(0.0, hy, 0.0)
				_add_tri(st, top_c, t0, t1, Vector3.UP, Vector2(0.5, 0.5), Vector2(0.5 + c0 * 0.5, 0.5 + s0 * 0.5), Vector2(0.5 + c1 * 0.5, 0.5 + s1 * 0.5))
			if bottom_r > 0.001:
				var bot_c: Vector3 = Vector3(0.0, -hy, 0.0)
				_add_tri(st, bot_c, b1, b0, Vector3.DOWN, Vector2(0.5, 0.5), Vector2(0.5 + c1 * 0.5, 0.5 + s1 * 0.5), Vector2(0.5 + c0 * 0.5, 0.5 + s0 * 0.5))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func make_cone_beam(top_r: float, bottom_r: float, height: float, sides: int = 10, mat: Material = null) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hy: float = height * 0.5
	var n_sides: int = maxi(4, sides)
	for i: int in range(n_sides):
		var u0: float = float(i) / float(n_sides)
		var u1: float = float(i + 1) / float(n_sides)
		var a0: float = TAU * u0
		var a1: float = TAU * u1
		var t0: Vector3 = Vector3(cos(a0) * top_r, hy, sin(a0) * top_r)
		var t1: Vector3 = Vector3(cos(a1) * top_r, hy, sin(a1) * top_r)
		var b1: Vector3 = Vector3(cos(a1) * bottom_r, -hy, sin(a1) * bottom_r)
		var b0: Vector3 = Vector3(cos(a0) * bottom_r, -hy, sin(a0) * bottom_r)
		var mid_a: float = (a0 + a1) * 0.5
		var n: Vector3 = Vector3(cos(mid_a), 0.25, sin(mid_a)).normalized()
		# UV.y = 0 at apex (bright), 1 at base (fades out) for horizon_volumetric_lantern.gdshader
		_add_quad(st, b0, b1, t1, t0, n, Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0), Vector2(u0, 0.0))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func make_octa_sphere(radius: float, height: float = -1.0, rings: int = 4, segments: int = 8, mat: Material = null) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ry: float = radius if height <= 0.0 else height * 0.5
	var r_cnt: int = maxi(2, rings)
	var s_cnt: int = maxi(4, segments)
	for ri: int in range(r_cnt):
		var v0: float = float(ri) / float(r_cnt)
		var v1: float = float(ri + 1) / float(r_cnt)
		var p0: float = PI * v0
		var p1: float = PI * v1
		for si: int in range(s_cnt):
			var u0: float = float(si) / float(s_cnt)
			var u1: float = float(si + 1) / float(s_cnt)
			var t0: float = TAU * u0
			var t1: float = TAU * u1

			var a: Vector3 = _sphere_pt(radius, ry, p0, t0)
			var b: Vector3 = _sphere_pt(radius, ry, p0, t1)
			var c: Vector3 = _sphere_pt(radius, ry, p1, t1)
			var d: Vector3 = _sphere_pt(radius, ry, p1, t0)
			var center_n: Vector3 = (a + b + c + d).normalized()
			if center_n.length_squared() < 0.001:
				center_n = Vector3.UP
			if ri == 0:
				_add_tri(st, a, c, d, center_n, Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1))
			elif ri == r_cnt - 1:
				_add_tri(st, a, b, d, center_n, Vector2(u0, v0), Vector2(u1, v0), Vector2(u0, v1))
			else:
				_add_quad(st, a, b, c, d, center_n, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func make_beveled_briefcase(size: Vector3, mat: Material = null) -> ArrayMesh:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = [
		[Vector3(0, 1, 0), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz)],
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz)],
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz)],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		_add_quad(st, f[1], f[2], f[3], f[4], n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	# Faceted top handle arch
	var hw: float = size.x * 0.24
	var h_bot: float = hy
	var h_top: float = h_bot + size.y * 0.26
	var hd: float = size.z * 0.16
	var p0: Vector3 = Vector3(-hw, h_bot, -hd)
	var p1: Vector3 = Vector3(hw, h_bot, -hd)
	var p2: Vector3 = Vector3(hw, h_top, -hd)
	var p3: Vector3 = Vector3(-hw, h_top, -hd)
	var p4: Vector3 = Vector3(-hw, h_bot, hd)
	var p5: Vector3 = Vector3(hw, h_bot, hd)
	var p6: Vector3 = Vector3(hw, h_top, hd)
	var p7: Vector3 = Vector3(-hw, h_top, hd)
	_add_quad(st, p3, p2, p6, p7, Vector3.UP, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_add_quad(st, p4, p5, p6, p7, Vector3.BACK, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_add_quad(st, p1, p0, p3, p2, Vector3.FORWARD, Vector2.ZERO, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func make_palm_frond(length: float = 1.0, width: float = 0.28, mat: Material = null) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 3
	for i: int in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var y0: float = sin(t0 * PI * 0.8) * length * 0.22
		var y1: float = sin(t1 * PI * 0.8) * length * 0.22
		var z0: float = -t0 * length
		var z1: float = -t1 * length
		var w0: float = width * sin(maxf(0.15, t0 * PI))
		var w1: float = width * (0.04 if i == segs - 1 else sin(t1 * PI))
		var p_l0: Vector3 = Vector3(-w0, y0, z0)
		var p_r0: Vector3 = Vector3(w0, y0, z0)
		var p_r1: Vector3 = Vector3(w1, y1, z1)
		var p_l1: Vector3 = Vector3(-w1, y1, z1)
		var n: Vector3 = Vector3(0.0, 1.0, 0.2).normalized()
		_add_quad(st, p_l0, p_r0, p_r1, p_l1, n, Vector2(0.0, 1.0 - t0), Vector2(1.0, 1.0 - t0), Vector2(1.0, 1.0 - t1), Vector2(0.0, 1.0 - t1))
		_add_quad(st, p_r0, p_l0, p_l1, p_r1, -n, Vector2(1.0, 1.0 - t0), Vector2(0.0, 1.0 - t0), Vector2(0.0, 1.0 - t1), Vector2(1.0, 1.0 - t1))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func make_ring(inner_r: float, outer_r: float, sides: int = 16, mat: Material = null) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_sides: int = maxi(6, sides)
	for i: int in range(n_sides):
		var u0: float = float(i) / float(n_sides)
		var u1: float = float(i + 1) / float(n_sides)
		var a0: float = TAU * u0
		var a1: float = TAU * u1
		var i0: Vector3 = Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var i1: Vector3 = Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		var o1: Vector3 = Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)
		var o0: Vector3 = Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		_add_quad(st, i0, i1, o1, o0, Vector3.UP, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0))
	if mat != null:
		st.set_material(mat)
	return st.commit()

static func _sphere_pt(rx: float, ry: float, phi: float, theta: float) -> Vector3:
	return Vector3(sin(phi) * cos(theta) * rx, cos(phi) * ry, sin(phi) * sin(theta) * rx)

static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	st.set_normal(n)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_uv(uc)
	st.add_vertex(c)

static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	_add_tri(st, a, b, c, n, ua, ub, uc)
	_add_tri(st, a, c, d, n, ua, uc, ud)
