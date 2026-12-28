extends RefCounted
## Hotel Havoc's decorative skin. The shapes share three cached ArrayMeshes.
## One surface per finish, no new colliders, lights, shadows or per-frame updates.
const SKYLINE := [8.5, 12.2, 9.8, 14.0, 10.5, 7.8, 11.4]
const INK := "#11182F"
const BLUE := "#29385A"
const WINE := "#662740"
const BRASS := "#BF7B3F"
const GOLD := "#FFCB76"
const OPAL := "#FFF0BE"
const GLASS := "#425D85"
const MINT := "#258277"

var _shell: ArrayMesh
var _fixture: ArrayMesh
var _lasers: ArrayMesh
var _cube := LowPolyMeshKit.make_box(Vector3.ONE)
var _batches: Dictionary = {}

func add_lobby(parent: Node3D, piano_pos: Vector3) -> void:
	if _shell == null:
		_arcade()
		_runner()
		_balcony()
		_columns()
		_piano(piano_pos)
		_shell = _finish()
	_place(_shell, parent, "GalaArchitecture")

func laser_grid(laser_material: Material) -> ArrayMesh:
	# Frame the vault with crossing light beams instead of an opaque pink wall.
	if _lasers == null:
		var bars := SurfaceTool.new()
		bars.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y: float in [-1.04, 0, 1.04]:
			bars.append_from(_cube, 0, Transform3D(Basis.from_scale(Vector3(4.3, 0.063, 0.09)), Vector3(0, y, 0)))
		for x: float in [-1.075, 1.075]:
			for tilt: float in [-0.77, 0.77]:
				var angle := Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(2.99, 0.057, 0.063))
				bars.append_from(_cube, 0, Transform3D(angle, Vector3(x, 0, 0)))
		bars.set_material(laser_material)
		bars.index()
		_lasers = bars.commit()
	return _lasers

func add_chandelier(parent: Node3D) -> void:
	if _fixture == null:
		# Leave the frame open so the two spies can be seen through the trap.
		for tier: int in range(3):
			var r := 1.32 - 0.36 * tier
			var y := 0.38 - 0.29 * tier
			var sides := 16 - 4 * tier
			_ring(Vector3(0, y, 0), r, 0.105, GOLD, sides)
			_ring(Vector3(0, y - 0.26, 0), r, 0.07, BRASS, sides)
			for i: int in sides:
				var spin := Basis(Vector3.UP, TAU * i / sides)
				_box(OPAL, spin * Vector3(0, y - 0.13, r), Vector3(0.29, 0.25, 0.09), spin)
				_box(BRASS, spin * Vector3(0, y - 0.13, r + 0.022), Vector3(0.036, 0.31, 0.12), spin)
				if tier == 0 and i % 4 == 0:
					_box(BRASS, spin * Vector3(0, y, 0.66), Vector3(0.055, 0.08, 1.32), spin)
		_box(BRASS, Vector3(0, 0.54, 0), Vector3(0.12, 2.2, 0.12))
		_box(OPAL, Vector3(0, -0.51, 0), Vector3(0.23, 0.23, 0.23), Basis(Vector3.BACK, PI / 4.0))
		_fixture = _finish()
	_place(_fixture, parent, "Cascade")

func _place(mesh: ArrayMesh, parent: Node3D, label: String) -> void:
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)

func _finish() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for colour: String in _batches:
		var surface: SurfaceTool = _batches[colour]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(colour)
		if colour in [BRASS, GOLD]:
			mat.metallic = 0.36
			mat.roughness = 0.32
		if colour in [GOLD, OPAL, GLASS]:
			mat.emission_enabled = true
			mat.emission = Color(colour)
			mat.emission_energy_multiplier = 1.55 if colour == OPAL else 0.24
		surface.set_material(mat)
		surface.index()
		surface.commit(mesh)
	_batches.clear()
	return mesh

func _batch(colour: String) -> SurfaceTool:
	if not _batches.has(colour):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[colour] = batch
	return _batches[colour]

func _box(colour: String, centre: Vector3, size: Vector3, spin: Basis = Basis.IDENTITY) -> void:
	var surface := _batch(colour)
	surface.append_from(_cube, 0, Transform3D(spin * Basis.from_scale(size), centre))

# Decorative relief on solid walls only needs the face looking into the lobby.
func _panel(colour: String, centre: Vector3, size: Vector3, spin: Basis = Basis.IDENTITY) -> void:
	var surface := _batch(colour)
	var right := spin.x * size.x
	var down := -spin.y * size.y
	var top_left := centre + spin.z * size.z * 0.5 - (right + down) * 0.5
	surface.set_normal(spin.z)
	for uv: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		surface.set_uv(uv)
		surface.add_vertex(top_left + right * uv.x + down * uv.y)

func _ring(centre: Vector3, radius: float, width: float, colour: String, sides: int) -> void:
	for i: int in sides:
		var spin := Basis(Vector3.UP, TAU * i / sides)
		_box(colour, centre + spin * Vector3(0, 0, radius),
			Vector3(2.0 * radius * tan(PI / sides), width * 0.76, width), spin)

func _arcade() -> void:
	# The window modules face into the playable area from three walls.
	for i: int in range(-2, 3):
		_window(Vector3(4.6 * i, 2.78, -8.72), Basis.IDENTITY)
	for side: int in [-1, 1]:
		for i: int in range(4):
			_window(Vector3(11.72 * side, 0.33, -6.6 + 4.4 * i), Basis(Vector3.UP, -side * PI / 2.0))
	# Inset skyline lights behind the parapet.
	for i: int in SKYLINE.size():
		var h: float = SKYLINE[i]
		for row: int in 6:
			for j: int in 3:
				if (i + j * 3 + row * 2) % 5 > 1:
					_panel(GOLD if (row + i) % 3 == 0 else GLASS,
						Vector3(-12.68 + 4 * i + 0.68 * j, h - 2.42 - row * 0.65, -12.77), Vector3(0.37, 0.28, 0.05))

func _window(origin: Vector3, b: Basis) -> void:
	var centre := origin + Vector3.UP * 2.4
	_panel(INK, centre, Vector3(4.37, 4.8, 0.095), b)
	_panel(BLUE, centre + b * Vector3(0, -0.43, 0.07), Vector3(3.5, 3.56, 0.07), b)
	# Recessed arch with a fan of gold rays and alternating glass panes.
	for j: int in range(-2, 3):
		var height := 3.85 - 0.23 * j * j
		_panel(GLASS, origin + b * Vector3(j * 0.6, 0.35 + 0.5 * height, 0.132), Vector3(0.53, height, 0.035), b)
	for i: int in range(-6, 7):
		var ray := b * Basis(Vector3.BACK, i * PI / 12.0)
		_panel(GOLD, centre + ray * Vector3(0, 1.79, 0.19), Vector3(0.47, 0.087, 0.07), ray)
		_panel(BRASS, centre + ray * Vector3(0, 0.87, 0.177), Vector3(0.043, 1.74, 0.055), ray)
	for side: int in [-1, 1]:
		_panel(BRASS, centre + b * Vector3(1.79 * side, -1.15, 0.16), Vector3(0.105, 2.48, 0.1), b)
		_panel(BRASS, centre + b * Vector3(2.06 * side, 0, 0.09), Vector3(0.062, 4.8, 0.1), b)
	_box(GOLD, centre + b * Vector3(0, 0, 0.245), Vector3(0.55, 0.55, 0.12), b * Basis(Vector3.BACK, PI / 4.0))
	_box(OPAL, centre + b * Vector3(0, 0.14, 0.343), Vector3(0.23, 1.24, 0.16), b)
	_panel(GOLD, centre + b * Vector3(0, 2.28, 0.11), Vector3(4.38, 0.09, 0.1), b)

func _runner() -> void:
	# Brass marquetry stays below the rotating scanner and the floor pads.
	for side: int in [-1, 1]:
		_box(WINE, Vector3(4.49 * side, 0.043, 0.5), Vector3(0.86, 0.005, 13.95))
		for x: float in [4.05, 4.9]:
			_box(BRASS, Vector3(x * side, 0.048, 0.51), Vector3(0.07, 0.006, 13.95))
		for i: int in 13:
			_box(GOLD, Vector3(4.48 * side, 0.049, -5.65 + i), Vector3(0.22, 0.006, 0.22), Basis(Vector3.UP, PI / 4.0))
		# Inlaid diamonds on the exposed marble flanking the carpet.
		for i: int in 4:
			for j: int in 7:
				_box(BRASS, Vector3(side * (5.92 + 1.62 * i), 0.009, -2.7 + 1.72 * j),
					Vector3(0.18, 0.009, 0.18), Basis(Vector3.UP, PI / 4.0))
	for i: int in 16:
		var spin := Basis(Vector3.UP, TAU * i / 16)
		var d := 0.48 if i % 2 == 0 else 0.19
		_box(BRASS, Vector3(0, 0.05, 2.2) + spin * Vector3(0, 0, 1.81), Vector3(0.10, 0.009, d), spin)
	# Follow the exact angle of the existing ramp. The collider stays smooth.
	var ramp := Basis(Vector3.RIGHT, deg_to_rad(28.0))
	for j: int in 14:
		_box(BRASS, Vector3(0, 1.3, -1.2) + ramp * Vector3(0, 0.154, -2.63 + j * 0.4),
			Vector3(2.94, 0.022, 0.049), ramp)

func _balcony() -> void:
	# Brass frames surround indigo enamel on the balcony's existing solid rail.
	for span: Vector2 in [Vector2(-7.5, 8.4), Vector2(5.6, 5.8)]:
		_box(INK, Vector3(span.x, 3.25, -3.55), Vector3(span.y, 0.83, 0.055))
		_box(GOLD, Vector3(span.x, 3.73, -3.63), Vector3(span.y, 0.064, 0.23))
		var n := roundi(span.y / 1.4)
		for i: int in n:
			var x := span.x - span.y * 0.5 + (i + 0.5) * span.y / n
			_box(BRASS, Vector3(x, 3.25, -3.49), Vector3(0.40, 0.40, 0.05), Basis(Vector3.BACK, PI / 4.0))
			_box(GOLD, Vector3(x, 3.25, -3.453), Vector3(0.21, 0.21, 0.04), Basis(Vector3.BACK, PI / 4.0))
			for side: int in [-1, 1]:
				_box(BRASS, Vector3(x + side * 0.56, 3.25, -3.5), Vector3(0.054, 0.78, 0.04))
	for i: int in 8:
		_box(OPAL, Vector3(-10.3 + i * 2.55, 2.45, -3.58), Vector3(0.53, 0.049, 0.19))

func _piano(origin: Vector3) -> void:
	# Open lid, gilt soundboard, three octaves of keys. The Area3D still owns the lure.
	_box(INK, origin + Vector3(0, 0.77, 0), Vector3(1.91, 0.38, 1.17))
	_box(BRASS, origin + Vector3(0, 0.975, -0.14), Vector3(1.75, 0.042, 0.79))
	var lid := Basis(Vector3.RIGHT, 0.43)
	var top := origin + Vector3(0, 1.191, -0.18)
	_box(INK, top, Vector3(1.96, 0.078, 1.05), lid)
	_box(GOLD, top + lid * Vector3(0, 0.04, 0.49), Vector3(1.95, 0.034, 0.04), lid)
	_box(BRASS, origin + Vector3(0.78, 1.18, 0.19), Vector3(0.04, 0.39, 0.04))
	for x: float in [-0.79, 0.79]:
		_box(INK, origin + Vector3(x, 0.34, 0.49), Vector3(0.14, 0.68, 0.14))
		_box(GOLD, origin + Vector3(x, 0.09, 0.49), Vector3(0.155, 0.07, 0.155))
	_box(INK, origin + Vector3(0, 0.34, -0.47), Vector3(0.15, 0.68, 0.15))
	for i: int in 21:
		var x := (i - 10) * 0.083
		_box(OPAL, origin + Vector3(x, 0.956, 0.566), Vector3(0.076, 0.065, 0.36))
		if i % 7 in [0, 1, 3, 4, 5]:
			_box(INK, origin + Vector3(x + 0.042, 1.01, 0.499), Vector3(0.044, 0.058, 0.204))

func _columns() -> void:
	for side: int in [-1, 1]:
		var foot := Vector3(5.2 * side, 0, 3.2)
		for i: int in 8:
			var spin := Basis(Vector3.UP, TAU * i / 8.0)
			_box(BRASS, foot + spin * Vector3(0, 2.53, 0.5), Vector3(0.048, 4.5, 0.09), spin)
		for y: float in [0.18, 0.36, 4.12, 4.49]:
			_ring(foot + Vector3.UP * y, 0.514, 0.095, GOLD if y > 4 else BRASS, 8)
		_box(OPAL, foot + Vector3(0, 3.07, 0.562), Vector3(0.16, 1.03, 0.09))
		# Extra emerald leaves between the animated palm fronds.
		for pos: Vector3 in [Vector3(9.8 * side, 0, -0.5), Vector3(10.2 * side, 0, 7.2)]:
			_ring(pos + Vector3.UP * 0.61, 0.40, 0.085, GOLD, 6)
			for i: int in 5:
				var spin := Basis(Vector3.UP, TAU * i / 5)
				_box(MINT, pos + spin * Vector3(0, 1.19, 0.26), Vector3(0.13, 1.27, 0.07),
					spin * Basis(Vector3.RIGHT, 0.43))
