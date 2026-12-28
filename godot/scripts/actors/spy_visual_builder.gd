extends Node3D
class_name SpyVisualBuilder
## Builds articulated low-poly neon spies using LowPolyMeshKit ArrayMeshes.
## Supports all 4 disguises (Coat, Tiny Tux, Bellhop, Lamp Stealth), carried Master Briefcase,
## expressive 3D mouth, articulated stilt legs & arms, cloak shimmer, and hit-flash shaders.

@export var accent_color: Color = Color("#2CE6FF")
@export var coat_color: Color = Color("#1A2233")
@export var is_magenta_rival: bool = false

var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var torso_node: MeshInstance3D
var head_pivot: Node3D
var mouth_node: MeshInstance3D
var hat_node: Node3D
var dizzy_stars_node: Node3D
var tiny_tux_node: Node3D
var lamp_disguise_node: Node3D
var bellhop_luggage_node: Node3D
var carried_case_node: MeshInstance3D
var shield_node: MeshInstance3D
var bounce_aura_node: MeshInstance3D
var face_mesh: MeshInstance3D
var pupils: MeshInstance3D
var left_brow: MeshInstance3D
var right_brow: MeshInstance3D
var marker_chevron: MeshInstance3D
var objective_arrow: Node3D

const CostumeMesh = preload("res://scripts/actors/spy_costume_mesh.gd")
var _cut: CostumeMesh
var left_knee: Node3D
var right_knee: Node3D
var left_elbow: Node3D
var right_elbow: Node3D
var lamp_shade: MeshInstance3D
var _table: StandardMaterial3D

var _obj_arrow_mat: StandardMaterial3D
var _coat_mat: ShaderMaterial
var _cloak_target: float = 0.0
var _cloak_current: float = 0.0
var _hit_flash: float = 0.0

func set_cloak_visual(cloaked: bool) -> void:
	_cloak_target = 1.0 if cloaked else 0.0
	if lamp_disguise_node != null:
		torso_node.visible = not cloaked
		hat_node.visible = not cloaked
		left_arm_pivot.visible = not cloaked
		right_arm_pivot.visible = not cloaked or carried_case_node.visible

func trigger_hit_flash() -> void:
	_hit_flash = 1.0

func point_objective_arrow(target_world_pos: Vector3, col: Color) -> void:
	if objective_arrow == null:
		return
	var diff: Vector3 = target_world_pos - global_position
	diff.y = 0.0
	if diff.length_squared() < 2.25:
		objective_arrow.visible = false
		return
	var dir: Vector3 = diff.normalized()
	objective_arrow.visible = true
	objective_arrow.global_position = global_position + Vector3(0.0, 2.05, 0.0) + dir * 1.15
	objective_arrow.look_at(objective_arrow.global_position + dir, Vector3.UP)
	if _obj_arrow_mat != null:
		_obj_arrow_mat.albedo_color = col
		_obj_arrow_mat.emission = col

func spawn_dash_ghost(world_parent: Node) -> void:
	if world_parent == null:
		return
	var gmat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(accent_color.r, accent_color.g, accent_color.b, 0.72), "pulse_speed": 8.0, "fresnel_power": 1.8}
	)
	var ghost: MeshInstance3D = MeshInstance3D.new()
	ghost.mesh = LowPolyMeshKit.make_tapered_prism(0.24, 0.50, 2.8, 6, gmat)
	world_parent.add_child(ghost)
	ghost.global_position = global_position + Vector3(0.0, 1.45, 0.0)
	var tw: Tween = ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "scale", Vector3(1.25, 0.92, 1.25), 0.28)
	tw.chain().tween_callback(ghost.queue_free)

func _process(delta: float) -> void:
	if lamp_disguise_node != null and lamp_disguise_node.visible:
		right_arm_pivot.visible = carried_case_node.visible
	if _coat_mat == null:
		return
	if not is_equal_approx(_cloak_current, _cloak_target):
		_cloak_current = move_toward(_cloak_current, _cloak_target, delta * 4.5)
		_coat_mat.set_shader_parameter("cloak_amount", _cloak_current)
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.0)
		_coat_mat.set_shader_parameter("hit_flash", _hit_flash)
		# The shader coat disappears under the flowerpot, so let the other
		# rigid sections carry the hit cue as well.
		_table.emission_energy_multiplier = _hit_flash * 1.5

func build_visuals(neon_shader: Shader) -> void:
	for child: Node in get_children():
		child.queue_free()

	_coat_mat = ShaderMaterial.new()
	_coat_mat.shader = neon_shader
	_coat_mat.set_shader_parameter("trim_color", accent_color)
	_coat_mat.set_shader_parameter("trim_intensity", 1.85)
	_coat_mat.set_shader_parameter("pulse_speed", 2.2)

	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_color = accent_color
	glow_mat.emission_enabled = true
	glow_mat.emission = accent_color
	glow_mat.emission_energy_multiplier = 2.2

	var brass_mat: StandardMaterial3D = StandardMaterial3D.new()
	brass_mat.albedo_color = Color("#B68B4C")
	brass_mat.metallic = 0.45
	brass_mat.roughness = 0.45

	var amber_mat: StandardMaterial3D = StandardMaterial3D.new()
	amber_mat.albedo_color = Color("#FF9F1C")
	amber_mat.emission_enabled = true
	amber_mat.emission = Color("#FF9F1C")
	amber_mat.emission_energy_multiplier = 2.2

	var shirt_mat: StandardMaterial3D = StandardMaterial3D.new()
	shirt_mat.albedo_color = Color("#F2F6FF")
	shirt_mat.roughness = 0.65

	var dark_hair_mat: StandardMaterial3D = StandardMaterial3D.new()
	dark_hair_mat.albedo_color = Color("#3E2119")
	dark_hair_mat.roughness = 0.85

	var scanner_mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(accent_color.r, accent_color.g, accent_color.b, 0.68), "pulse_speed": 3.5, "fresnel_power": 2.4}
	)

	var bounce_mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_scanner_pulse.gdshader",
		{"pulse_color": Color(0.17, 1.0, 0.53, 0.65), "pulse_speed": 5.2, "fresnel_power": 1.9}
	)

	var wind_mat: ShaderMaterial = LowPolyMeshKit.make_shader_material(
		"res://shaders/horizon_foliage_wind.gdshader",
		{"wind_strength": 0.29, "wind_speed": 2.6}
	)

	_cut = CostumeMesh.new()
	_build_costume()
	_head()

	# Floating 3D P1/P2 Overhead Identifier Chevron
	marker_chevron = MeshInstance3D.new()
	marker_chevron.mesh = LowPolyMeshKit.make_tapered_prism(0.16, 0.01, 0.24, 4, glow_mat)
	marker_chevron.rotation.x = deg_to_rad(180.0)
	marker_chevron.position = Vector3(0.0, 0.82, 0.0)
	head_pivot.add_child(marker_chevron)

	# Orbiting 3D Objective Waypoint Arrow
	_obj_arrow_mat = StandardMaterial3D.new()
	_obj_arrow_mat.albedo_color = Color("#FF9F1C")
	_obj_arrow_mat.emission_enabled = true
	_obj_arrow_mat.emission = Color("#FF9F1C")
	_obj_arrow_mat.emission_energy_multiplier = 2.4
	objective_arrow = Node3D.new()
	var tip: MeshInstance3D = MeshInstance3D.new()
	tip.mesh = LowPolyMeshKit.make_tapered_prism(0.18, 0.02, 0.44, 4, _obj_arrow_mat)
	tip.rotation.x = deg_to_rad(-90.0)
	objective_arrow.add_child(tip)
	objective_arrow.visible = false
	add_child(objective_arrow)

	# Dizzy Stars
	dizzy_stars_node = Node3D.new()
	dizzy_stars_node.position = Vector3(0.0, 0.67, 0.0)
	dizzy_stars_node.visible = false
	head_pivot.add_child(dizzy_stars_node)
	for i: int in range(3):
		var star: MeshInstance3D = MeshInstance3D.new()
		star.mesh = LowPolyMeshKit.make_octa_sphere(0.075, 0.15, 2, 4, amber_mat)
		var ang: float = TAU * float(i) / 3.0
		star.position = Vector3(cos(ang) * 0.30, 0.0, sin(ang) * 0.30)
		dizzy_stars_node.add_child(star)

	# Disguise 1: Tiny Tux & Oversized Handlebar Mustache
	tiny_tux_node = Node3D.new()
	tiny_tux_node.position = Vector3(0.0, 2.54, 0.0)
	tiny_tux_node.visible = false
	add_child(tiny_tux_node)
	var shirt_v: MeshInstance3D = MeshInstance3D.new()
	shirt_v.mesh = LowPolyMeshKit.make_tapered_prism(0.08, 0.22, 0.56, 4, shirt_mat)
	shirt_v.position = Vector3(0.0, 0.06, -0.34)
	tiny_tux_node.add_child(shirt_v)
	var bowtie: MeshInstance3D = MeshInstance3D.new()
	bowtie.mesh = LowPolyMeshKit.make_box(Vector3(0.26, 0.09, 0.08), glow_mat)
	bowtie.position = Vector3(0.0, 0.30, -0.44)
	tiny_tux_node.add_child(bowtie)
	for mx: float in [-0.14, 0.14]:
		var stache: MeshInstance3D = MeshInstance3D.new()
		stache.mesh = LowPolyMeshKit.make_box(Vector3(0.24, 0.07, 0.06), dark_hair_mat)
		stache.position = Vector3(mx, 0.53, -0.31)
		stache.rotation.z = deg_to_rad(-18.0 if mx < 0.0 else 18.0)
		tiny_tux_node.add_child(stache)

	# Disguise 2: Overloaded Bellhop Luggage Stack
	bellhop_luggage_node = Node3D.new()
	bellhop_luggage_node.position = Vector3(0.0, 2.75, 0.38)
	bellhop_luggage_node.visible = false
	add_child(bellhop_luggage_node)
	for idx: int in range(3):
		var bag: MeshInstance3D = MeshInstance3D.new()
		bag.mesh = LowPolyMeshKit.make_beveled_briefcase(Vector3(0.64 - float(idx) * 0.08, 0.26, 0.36), brass_mat if idx % 2 == 0 else glow_mat)
		bag.position = Vector3(0.0, float(idx) * 0.30, 0.0)
		bellhop_luggage_node.add_child(bag)

	_build_lamp(wind_mat)
	_table = _cut.finish()
	_table.emission_enabled = true
	_table.emission = Color("#FFD79D")
	_table.emission_energy_multiplier = 0.0
	wind_mat.set_shader_parameter("tex_albedo", _table.albedo_texture)
	_cut = null

	# Holo Umbrella Shield (horizon_scanner_pulse.gdshader)
	shield_node = MeshInstance3D.new()
	shield_node.mesh = LowPolyMeshKit.make_tapered_prism(0.95, 0.08, 0.44, 10, scanner_mat)
	shield_node.rotation.x = deg_to_rad(-75.0)
	shield_node.position = Vector3(0.0, 2.58, -0.74)
	shield_node.visible = false
	add_child(shield_node)

	# Inflatable Bounce Suit Aura (horizon_scanner_pulse.gdshader)
	bounce_aura_node = MeshInstance3D.new()
	bounce_aura_node.mesh = LowPolyMeshKit.make_octa_sphere(1.05, 2.0, 5, 10, bounce_mat)
	bounce_aura_node.position = Vector3(0.0, 2.45, 0.0)
	bounce_aura_node.visible = false
	add_child(bounce_aura_node)

func _head() -> void:
	head_pivot = Node3D.new()
	head_pivot.name = "Head"
	head_pivot.position = Vector3(0, 3.223, -0.059)
	head_pivot.scale = Vector3.ONE * 1.42
	add_child(head_pivot)
	var skin := Color("#FFAF81")
	var hair := Color("#512435") if is_magenta_rival else Color("#18203B")
	var ink := Color("#16152F")
	var pink := is_magenta_rival
	# A swept jaw with a forward chin, angular ears and swept-back hair.
	_cut.cut(Vector3(0, -0.30, -0.107), Vector3.ZERO, Vector2(0.136, 0.139), Vector2(0.279, 0.228), skin)
	_cut.cut(Vector3.ZERO, Vector3(0, 0.262, 0.025), Vector2(0.279, 0.228), Vector2(0.25, 0.222), skin)
	_cut.cut(Vector3(0, -0.09, 0.13), Vector3(0, 0.268, 0.11), Vector2(0.203, 0.125), Vector2(0.29, 0.192), hair)
	for x: float in [-1.0, 1.0]:
		_cut.cut(Vector3(x*0.247, -0.058, 0), Vector3(x*0.294, 0.078, 0.028), Vector2(0.042, 0.053), Vector2(0.068, 0.077), skin, 5)
		_cut.cut(Vector3(x*0.234, 0.08, 0), Vector3(x*0.235, 0.267, 0.022), Vector2(0.045, 0.093), Vector2(0.069, 0.176), hair, 5)
	# Angular, visibly pointed nose. Its lower plane stays clear of the grin.
	var tip := Vector3(0, -0.081, -0.598)
	var bridge := Vector3(0, 0.063, -0.245)
	var a := Vector3(-0.082, -0.036, -0.204)
	var b := Vector3(0.082, -0.036, -0.204)
	_cut.triangle(a, bridge, tip, Color("#FFBC8D"), Vector3.LEFT)
	_cut.triangle(b, bridge, tip, Color("#F58A64"), Vector3.RIGHT)
	_cut.triangle(a, b, tip, Color("#C86650"), Vector3.DOWN)
	# Lenses sit below the eyes on Cyan. Magenta has a half-lidded stare.
	for x: float in [-1.0, 1.0]:
		var eye := Vector3(x*0.143, 0.072, -0.245)
		_cut.block(Vector3(x*0.27, 0.062, -0.093), Vector3(0.041, 0.046, 0.32), ink)
		_cut.triangle(Vector3(x*0.18,-0.052,-0.171), Vector3(x*0.248,-0.019,-0.108), Vector3(x*0.185,-0.111,-0.165), Color("#EC735C"))
		if pink:
			_cut.disc(eye, Vector2(0.163, 0.141), Color("#420D37"), 14)
			_cut.disc(eye + Vector3.FORWARD*0.004, Vector2(0.142, 0.12), Color("#E62B90"), 14)
			_cut.disc(eye + Vector3.FORWARD*0.009, Vector2(0.122, 0.10), Color("#FCFAFF"), 12)
			_cut.patch(Vector3(x*0.027,0.093,-0.268), Vector3(x*0.055,0.143,-0.268), Vector3(x*0.183,0.173,-0.268), Vector3(x*0.267,0.096,-0.268),Color("#D965A7"))
			_cut.patch(Vector3(x*0.014,0.087,-0.269), Vector3(x*0.026,0.109,-0.269), Vector3(x*0.276,0.096,-0.269), Vector3(x*0.29,0.065,-0.269),ink)
		else:
			_cut.disc(eye + Vector3.UP*0.047, Vector2(0.103, 0.084), ink)
			_cut.disc(eye + Vector3(0,0.047,-0.005), Vector2(0.089, 0.068), Color("#FFFCED"))
			_cut.patch(Vector3(x*0.003, 0.067, -0.275), Vector3(x*0.343, 0.113, -0.275), Vector3(x*0.27, -0.059, -0.275), Vector3(x*0.063, -0.081, -0.275), ink)
			_cut.patch(Vector3(x*0.042, 0.046, -0.279), Vector3(x*0.298, 0.083, -0.279), Vector3(x*0.245, -0.035, -0.279), Vector3(x*0.084, -0.056, -0.279), Color("#007BAF"))
			_cut.patch(Vector3(x*0.125, 0.058, -0.283), Vector3(x*0.199, 0.069, -0.283), Vector3(x*0.144, -0.046, -0.283), Vector3(x*0.092, -0.054, -0.283), Color("#80F6FF"))
	_cut.block(Vector3(0, 0.073 if pink else 0.046, -0.26), Vector3(0.079, 0.032, 0.036), ink)
	face_mesh = _cut.mount(head_pivot, "Face")
	for x: float in [-1.0, 1.0]:
		var pupil := Vector3(x*0.135, 0.064 if pink else 0.116, -0.26)
		_cut.disc(pupil, Vector2(0.043, 0.056), ink)
		_cut.disc(pupil + Vector3(-0.013, 0.012, -0.004), Vector2(0.013, 0.013), Color.WHITE, 6)
	pupils = _cut.mount(head_pivot, "Pupils")
	# The grin curves towards the cheeks so it reads in three-quarter view.
	var corner := Vector3(-0.162, 0.046, 0.055)
	var smirk := Vector3(0.163, 0.075 if pink else 0.040, 0.048)
	var top := Vector3(0, 0.029, 0)
	var lip := Vector3(0, -0.077, 0.003)
	var dark := Color("#44142D")
	_cut.patch(corner, top, lip, Vector3(-0.081, -0.067, 0.006), dark)
	_cut.patch(top, smirk, Vector3(0.081, -0.059, 0.006), lip, dark)
	var teeth := Color("#FFFDDF")
	var edge := Vector3(0, -0.037 if pink else -0.009, -0.007)
	var middle := Vector3(0, 0.016, -0.007)
	_cut.patch(Vector3(-0.139,0.03,0.036), middle, edge, Vector3(-0.081, -0.019 if pink else -0.004, 0.007), teeth)
	_cut.patch(middle, Vector3(0.141,0.052 if pink else 0.023,0.031), Vector3(0.081, -0.01 if pink else 0.002, 0.003), edge, teeth)
	_cut.triangle(Vector3(-0.071,-0.057,-0.006), Vector3(-0.017,-0.031,-0.009), Vector3(0.061,-0.062,-0.005), Color("#FF6B6A"))
	mouth_node = _cut.mount(head_pivot, "Grin", Vector3(0, -0.154, -0.256))
	left_brow = _brow(-1, hair)
	right_brow = _brow(1, hair)
	if pink:
		for i in range(-3, 4):
			var f := i / 3.0
			_cut.cut(Vector3(0.169*f, 0, 0.048), Vector3(f*0.435, 0.365-absf(f)*0.22, 0.12), Vector2(0.146, 0.221), Vector2.ZERO, hair if i%2 == 0 else Color("#793750"), 5)
	else:
		_cut.cut(Vector3.ZERO, Vector3.UP*0.044, Vector2(0.441, 0.41), Vector2(0.444, 0.416), Color("#062344"), 10)
		_cut.cut(Vector3.UP*0.044, Vector3.UP*0.058, Vector2(0.444, 0.416), Vector2(0.417, 0.392), Color("#39D5FB"), 10)
		_cut.hoop(0.052, 0.285, 0.298, 0.216, Color("#147BA9"), 8)
		_cut.hoop(0.054, 0.126, 0.313, 0.287, ink, 8)
		_cut.hoop(0.284, 0.294, 0.217, 0.157, Color("#42DEF8"), 8)
	hat_node = _cut.mount(head_pivot, "Spikes" if pink else "Fedora", Vector3.UP*0.237)
	hat_node.rotation.z = 0.107 if pink else -0.096

func _brow(x: float, color: Color) -> MeshInstance3D:
	_cut.patch(Vector3(-0.118*x, -0.047, 0), Vector3(-0.099*x, 0.016, 0), Vector3(0.068*x, 0.041, 0), Vector3(0.136*x, -0.003, 0), color)
	return _cut.mount(head_pivot, "BrowLeft" if x < 0 else "BrowRight", Vector3(0.142*x, 0.208, -0.282))

func _build_costume() -> void:
	var blue := Color("#107FB4") if not is_magenta_rival else Color("#CC287C")
	var shadow := Color("#123C6A") if not is_magenta_rival else Color("#701C52")
	var wool := coat_color.lerp(blue, 0.63)
	_coat_mat.set_shader_parameter("base_color", wool)
	# The original neon shader supplies the hit flash, cloak and glowing edges.
	_cut.cut(Vector3(0, -0.225, 0), Vector3(0, 0.37, 0), Vector2(0.264, 0.227), Vector2(0.592, 0.323), wool)
	_cut.cut(Vector3(0, -0.543, 0), Vector3(0, -0.224, 0), Vector2(0.462, 0.315), Vector2(0.264, 0.227), wool)
	torso_node = _cut.mount(self, "TrenchCoat", Vector3(0, 2.48, 0), _coat_mat)
	# Pointed lapels, popped collar, shirt, tie and twin rows of brass buttons.
	for x: float in [-1.0, 1.0]:
		var neck := Vector3(0.124*x, 0.359, -0.285)
		var lapel := Vector3(x*0.537, 0.29, -0.202)
		var point := Vector3(x*0.018, -0.187, -0.251)
		_cut.triangle(neck, lapel, point, accent_color)
		_cut.triangle(neck, lapel + Vector3(-0.078*x, -0.036, -0.018), point + Vector3(0, 0.016, -0.005), blue)
		var cuff := Vector3(x*0.591, 0.617, 0.181)
		var base := Vector3(x*0.26, 0.207, 0.13)
		var rear := Vector3(0, 0.534, 0.31)
		_cut.patch(neck, base, cuff, neck + Vector3(0, 0.077, 0), blue, Vector3.RIGHT*x)
		_cut.triangle(base, cuff, rear, shadow, Vector3.BACK)
		_cut.triangle(base, rear, Vector3(0, 0.222, 0.266), blue, Vector3.BACK)
		_cut.patch(cuff, neck+Vector3(0, 0.077, 0), neck+Vector3(0, 0.049, 0), cuff-Vector3.UP*0.039, accent_color, Vector3.RIGHT*x)
		for j in range(2):
			_cut.disc(Vector3(x*0.088, -0.235-0.17*j, -0.223-0.035*j), Vector2.ONE*0.023, Color("#FFCD58"), 6)
	_cut.triangle(Vector3(-0.151, 0.371, -0.301), Vector3(0.151, 0.371, -0.301), Vector3(0, -0.123, -0.249), Color("#D3EFFF") if not is_magenta_rival else Color("#FF69AC"))
	_cut.patch(Vector3(0, 0.37, -0.316), Vector3(0.048, 0.278, -0.306), Vector3(0, -0.101, -0.262), Vector3(-0.045, 0.288, -0.317), Color("#11203E"))
	_cut.patch(Vector3(-0.262, -0.182, 0.056), Vector3(0.262, -0.182, 0.056), Vector3(0.179, -0.238, 0.229), Vector3(-0.179, -0.238, 0.229), shadow, Vector3.BACK)
	_cut.mount(torso_node, "Lapels")
	for x: float in [-1.0, 1.0]:
		var trouser := coat_color.lerp(shadow, 0.6).lightened(0.042)
		_cut.patch(Vector3(0.093*x, 0, -0.054), Vector3(0.104*x, 0, -0.018), Vector3(0.111*x, -1.0, -0.092), Vector3(0.104*x, -1.0, -0.111), blue, Vector3.RIGHT*x)
		_cut.cut(Vector3(0.054*x, -1.0, -0.081), Vector3.ZERO, Vector2(0.067, 0.075), Vector2(0.128, 0.147), trouser, 6)
		var thigh := _cut.mount(self, "LeftLeg" if x<0 else "RightLeg", Vector3(0.158*x, 2.033, 0))
		_cut.patch(Vector3(0.056*x, 0, -0.036), Vector3(0.064*x, 0, -0.011), Vector3(0.088*x, -0.945, 0.095), Vector3(0.083*x, -0.945, 0.08), blue, Vector3.RIGHT*x)
		_cut.cut(Vector3(0.039*x, -0.946, 0.109), Vector3(0, 0.034, 0), Vector2(0.055, 0.058), Vector2(0.072, 0.088), trouser, 6)
		_cut.cut(Vector3(0.04*x, -1.033, -0.015), Vector3(0.04*x, -0.947, 0.015), Vector2(0.109, 0.243), Vector2(0.09, 0.199), Color("#111129"), 6)
		_cut.cut(Vector3(0.04*x, -0.995, -0.01), Vector3(0.04*x, -0.876, 0.1), Vector2(0.114, 0.244), Vector2(0.089, 0.093), blue, 6)
		_cut.block(Vector3(0.037*x, -0.935, -0.099), Vector3(0.113, 0.031, 0.072), accent_color)
		var calf := _cut.mount(thigh, "Shin", Vector3(0.054*x, -1.0, -0.081))
		if x < 0:
			left_leg_pivot = thigh
			left_knee = calf
		else:
			right_leg_pivot = thigh
			right_knee = calf
		_cut.cut(Vector3(0.13*x, -0.43, 0.095), Vector3(0, 0.049, 0), Vector2(0.092, 0.111), Vector2(0.155, 0.172), wool, 6)
		var arm := _cut.mount(self, "LeftSleeve" if x<0 else "RightSleeve", Vector3(0.487*x, 2.767, 0))
		_cut.cut(Vector3(0, -0.368, -0.119), Vector3(0, 0.049, 0), Vector2(0.123, 0.124), Vector2(0.086, 0.112), wool, 6)
		_cut.cut(Vector3(0, -0.387, -0.118), Vector3(0, -0.337, -0.106), Vector2.ONE*0.118, Vector2.ONE*0.126, accent_color, 6)
		_cut.cut(Vector3(0, -0.528, -0.149), Vector3(0, -0.361, -0.106), Vector2(0.117, 0.123), Vector2(0.092, 0.099), Color("#FFA974"), 6)
		_cut.block(Vector3(x*0.051, -0.476, -0.232), Vector3(0.098, 0.16, 0.092), Color("#FFCB93"))
		if x < 0:
			# An open, imploring hand opposite the closed briefcase fist.
			for digit in range(4):
				var span := (digit - 1.5) * 0.068
				var end := Vector3(0, -0.751 + 0.04*absf(digit - 1.5), -0.168 + span*1.88)
				var start := Vector3(0, -0.485, -0.158 + span)
				_cut.cut(end, start, Vector2(0.03, 0.029), Vector2(0.04, 0.043), Color("#FFBD87"), 4)
		var elbow := _cut.mount(arm, "Forearm", Vector3(0.133*x, -0.403, 0.095))
		if x < 0:
			left_arm_pivot = arm
			left_elbow = elbow
		else:
			right_arm_pivot = arm
			right_elbow = elbow
	# Brass case with a leather grip and corner protectors.
	var gold := Color("#ED9B14")
	var glint := Color("#FFE686")
	_cut.block(Vector3.ZERO, Vector3(0.237, 0.435, 0.704), gold)
	_cut.block(Vector3(0, 0.368, 0), Vector3(0.074, 0.066, 0.28), Color("#73340E"))
	_cut.block(Vector3(0, 0, 0), Vector3(0.065, 0.46, 0.723), Color("#A35017"))
	for z: float in [-1.0, 1.0]:
		_cut.block(Vector3(0.0, 0.302, z*0.115), Vector3(0.05, 0.155, 0.05), gold)
		_cut.block(Vector3(0, 0, z*0.28), Vector3(0.252, 0.46, 0.042), glint)
		_cut.block(Vector3(0, 0.23, z*0.209), Vector3(0.122, 0.063, 0.1), glint)
		# A gold bevel and diagonal sheen on each side, baked into the shell.
		var normal := Vector3.RIGHT*z
		var x := z*0.12
		_cut.patch(Vector3(x,-0.215,-0.253), Vector3(x,0.215,0.093), Vector3(x,0.215,0.185), Vector3(x,-0.215,-0.161), Color("#FFCC4F"), normal)
		_cut.patch(Vector3(x,-0.215,-0.112), Vector3(x,0.215,0.234), Vector3(x,0.215,0.256), Vector3(x,-0.215,-0.09), Color("#FFE982"), normal)
		_cut.patch(Vector3(x,-0.217,-0.349), Vector3(x,-0.19,-0.349), Vector3(x,-0.19,0.349), Vector3(x,-0.217,0.349), Color("#9A4613"), normal)
	carried_case_node = _cut.mount(right_elbow, "MasterBriefcase", Vector3(0, -0.934, -0.144))
	carried_case_node.scale = Vector3(1.48, 1.28, 1.44)
	carried_case_node.hide()

func _build_lamp(wind_mat: ShaderMaterial) -> void:
	lamp_disguise_node = Node3D.new()
	lamp_disguise_node.name = "LampStealth"
	lamp_disguise_node.position = Vector3(0, 2.61, 0)
	lamp_disguise_node.hide()
	add_child(lamp_disguise_node)
	# Shade starts above the eyebrows. Its own joint lets it wobble as the spy runs.
	_cut.hoop(0.0, 0.487, 0.545, 0.301, Color("#009EB7"), 12)
	for rib in range(12):
		# Brass-bound satin panels, highlighted along their outer folds.
		var v := Vector2.from_angle(TAU * (rib + 0.5) / 12)
		var radial := Vector3(v.x, 0, v.y)
		var offset := Vector3(-v.y, 0, v.x) * 0.007
		var a := radial * 0.549
		var b := radial * 0.303 + Vector3.UP * 0.487
		_cut.patch(a-offset, a+offset, b+offset, b-offset, Color("#68E3ED"), radial)
	_cut.hoop(0.484, 0.506, 0.318, 0.305, Color("#96FFFF"), 12)
	_cut.hoop(-0.026, 0.012, 0.568, 0.561, Color("#77F9FF"), 12)
	_cut.hoop(0.506, 0.517, 0.271, 0.262, Color("#087692"), 12)
	_cut.hoop(-0.037, -0.021, 0.562, 0.567, Color("#0D3A61"), 12)
	lamp_shade = _cut.mount(lamp_disguise_node, "TealShade", Vector3(0, 1.04, -0.036))
	lamp_shade.scale = Vector3.ONE * 1.37
	_cut.hoop(-0.65, -0.063, 0.345, 0.495, Color("#B95D2D"))
	_cut.hoop(-0.134, -0.061, 0.475, 0.513, Color("#773221"))
	_cut.hoop(-0.088, 0.046, 0.528, 0.548, Color("#D78142"))
	_cut.hoop(0.046, 0.051, 0.476, 0.478, Color("#602D1A"))
	_cut.hoop(-0.628, -0.589, 0.358, 0.371, Color("#FFC755"))
	_cut.hoop(-0.394, -0.365, 0.414, 0.424, accent_color)
	_cut.cut(Vector3(0, 0.034, 0), Vector3(0, 0.358, 0), Vector2(0.16, 0.193), Vector2(0.198, 0.146), accent_color)
	_cut.mount(lamp_disguise_node, "Terracotta")
	_cut.hoop(-0.437, -0.394, 0.405, 0.415, Color.WHITE)
	_cut.mount(lamp_disguise_node, "CloakBand", Vector3.ZERO, _coat_mat)
	# Bent leaves have folded ridges. Leave a gap at the front for the spy's face.
	for i in range(9):
		var angle := -0.81 + i * 0.592
		var radius := Vector3(cos(angle), 0, sin(angle))
		var tangent := Vector3(-radius.z, 0, radius.x)
		var base := radius * 0.168 + Vector3.UP*0.035
		var spine := radius * 0.585 + Vector3.UP * (0.305+0.151*(i % 2))
		var tip := radius * (0.92+0.192*(i%2)) + Vector3.UP*(0.021+0.159*(i%2))
		var side_l := spine - tangent * 0.209 - Vector3.UP * 0.102
		var side_r := spine + tangent * 0.209 - Vector3.UP * 0.102
		_cut.patch(base, side_l, tip, spine, Color("#94CE38"), Vector3.UP)
		_cut.patch(base, side_r, tip, spine, Color("#38923C"), Vector3.UP)
	wind_mat.set_shader_parameter("foliage_tint", Color.WHITE)
	_cut.mount(lamp_disguise_node, "PalmFronds", Vector3.ZERO, wind_mat)
