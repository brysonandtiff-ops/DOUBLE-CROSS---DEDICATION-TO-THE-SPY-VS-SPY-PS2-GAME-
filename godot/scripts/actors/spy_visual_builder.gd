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
var left_brow: MeshInstance3D
var right_brow: MeshInstance3D
var marker_chevron: MeshInstance3D
var objective_arrow: Node3D

var _obj_arrow_mat: StandardMaterial3D
var _coat_mat: ShaderMaterial
var _cloak_target: float = 0.0
var _cloak_current: float = 0.0
var _hit_flash: float = 0.0

func set_cloak_visual(cloaked: bool) -> void:
	_cloak_target = 1.0 if cloaked else 0.0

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
	if _coat_mat == null:
		return
	if not is_equal_approx(_cloak_current, _cloak_target):
		_cloak_current = move_toward(_cloak_current, _cloak_target, delta * 4.5)
		_coat_mat.set_shader_parameter("cloak_amount", _cloak_current)
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.0)
		_coat_mat.set_shader_parameter("hit_flash", _hit_flash)

func build_visuals(neon_shader: Shader) -> void:
	for child: Node in get_children():
		child.queue_free()

	_coat_mat = ShaderMaterial.new()
	_coat_mat.shader = neon_shader
	_coat_mat.set_shader_parameter("base_color", coat_color)
	_coat_mat.set_shader_parameter("trim_color", accent_color)
	_coat_mat.set_shader_parameter("trim_intensity", 1.85)
	_coat_mat.set_shader_parameter("pulse_speed", 2.2)

	var leg_mat: StandardMaterial3D = StandardMaterial3D.new()
	leg_mat.albedo_color = coat_color.darkened(0.28)
	leg_mat.roughness = 0.88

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

	var skin_mat: StandardMaterial3D = StandardMaterial3D.new()
	skin_mat.albedo_color = Color("#F2C29B")
	skin_mat.roughness = 0.78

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
		{"albedo_tint": Color("#1CE68A"), "wind_strength": 0.12, "wind_speed": 2.6}
	)

	# Extreme ~75% stilt legs per ART_SPEC
	left_leg_pivot = _build_stilt_leg(-0.16, leg_mat, glow_mat)
	right_leg_pivot = _build_stilt_leg(0.16, leg_mat, glow_mat)

	# Broad top-heavy inverted-triangle trench coat
	torso_node = MeshInstance3D.new()
	torso_node.mesh = LowPolyMeshKit.make_tapered_prism(0.22, 0.52, 0.82, 6, _coat_mat)
	torso_node.position = Vector3(0.0, 2.54, 0.0)
	add_child(torso_node)

	# Glowing neon lapel collar trim
	var lapel: MeshInstance3D = MeshInstance3D.new()
	lapel.mesh = LowPolyMeshKit.make_box(Vector3(0.32, 0.14, 0.14), glow_mat)
	lapel.position = Vector3(0.0, 0.30, -0.36)
	torso_node.add_child(lapel)

	# Articulated Arms + Gloves
	left_arm_pivot = _build_arm(-0.48, _coat_mat, glow_mat)
	right_arm_pivot = _build_arm(0.48, _coat_mat, glow_mat)

	# Physical Hand-Carried Master Spy Briefcase (attached to right arm!)
	carried_case_node = MeshInstance3D.new()
	carried_case_node.mesh = LowPolyMeshKit.make_beveled_briefcase(Vector3(0.16, 0.40, 0.54), amber_mat)
	carried_case_node.position = Vector3(0.10, -0.78, -0.06)
	carried_case_node.visible = false
	right_arm_pivot.add_child(carried_case_node)

	# Expressive Head Pivot
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 3.09, 0.0)
	add_child(head_pivot)

	face_mesh = MeshInstance3D.new()
	face_mesh.mesh = LowPolyMeshKit.make_box(Vector3(0.30, 0.34, 0.30), skin_mat)
	head_pivot.add_child(face_mesh)

	# Comically oversized pointy nose
	var nose: MeshInstance3D = MeshInstance3D.new()
	nose.mesh = LowPolyMeshKit.make_tapered_prism(0.06, 0.012, 0.28, 5, skin_mat)
	nose.rotation.x = deg_to_rad(-90.0)
	nose.position = Vector3(0.0, 0.01, -0.26)
	head_pivot.add_child(nose)

	# Expressive 3D Mouth Bar (morphed by SpyAnimator per ExpressionRig)
	mouth_node = MeshInstance3D.new()
	mouth_node.mesh = LowPolyMeshKit.make_box(Vector3(0.15, 0.04, 0.04), dark_hair_mat)
	mouth_node.position = Vector3(0.0, -0.09, -0.155)
	head_pivot.add_child(mouth_node)

	# Crooked glowing shades (P1 Cyan) or dual round goggles (P2 Magenta)
	if not is_magenta_rival:
		var shades: MeshInstance3D = MeshInstance3D.new()
		shades.mesh = LowPolyMeshKit.make_box(Vector3(0.35, 0.09, 0.06), glow_mat)
		shades.position = Vector3(0.0, 0.055, -0.16)
		shades.rotation.z = deg_to_rad(-5.0)
		head_pivot.add_child(shades)
	else:
		for gx: float in [-0.085, 0.085]:
			var gog: MeshInstance3D = MeshInstance3D.new()
			gog.mesh = LowPolyMeshKit.make_tapered_prism(0.072, 0.072, 0.06, 8, glow_mat)
			gog.rotation.x = deg_to_rad(90.0)
			gog.position = Vector3(gx, 0.055, -0.16)
			head_pivot.add_child(gog)

	# Hat (Cyan Fedora) / Wild Spiky Hair (Magenta Rival)
	hat_node = Node3D.new()
	hat_node.position = Vector3(0.0, 0.21, 0.0)
	head_pivot.add_child(hat_node)
	if not is_magenta_rival:
		var brim: MeshInstance3D = MeshInstance3D.new()
		brim.mesh = LowPolyMeshKit.make_tapered_prism(0.28, 0.25, 0.04, 8, _coat_mat)
		hat_node.add_child(brim)
		var crown: MeshInstance3D = MeshInstance3D.new()
		crown.mesh = LowPolyMeshKit.make_tapered_prism(0.18, 0.13, 0.16, 6, _coat_mat)
		crown.position.y = 0.09
		hat_node.add_child(crown)
		var band: MeshInstance3D = MeshInstance3D.new()
		band.mesh = LowPolyMeshKit.make_tapered_prism(0.185, 0.175, 0.04, 6, glow_mat)
		band.position.y = 0.03
		hat_node.add_child(band)
	else:
		for i: int in range(5):
			var spk: MeshInstance3D = MeshInstance3D.new()
			spk.mesh = LowPolyMeshKit.make_tapered_prism(0.09, 0.015, 0.28, 4, dark_hair_mat)
			var ang: float = lerpf(-0.9, 0.9, float(i) / 4.0)
			spk.position = Vector3(sin(ang) * 0.12, 0.08, cos(ang) * 0.04 - 0.04)
			spk.rotation.z = -ang * 0.75
			hat_node.add_child(spk)

	# Expressive 3D Eyebrows above shades/goggles
	left_brow = MeshInstance3D.new()
	left_brow.mesh = LowPolyMeshKit.make_box(Vector3(0.11, 0.032, 0.04), dark_hair_mat)
	left_brow.position = Vector3(-0.08, 0.135, -0.175)
	head_pivot.add_child(left_brow)
	right_brow = MeshInstance3D.new()
	right_brow.mesh = LowPolyMeshKit.make_box(Vector3(0.11, 0.032, 0.04), dark_hair_mat)
	right_brow.position = Vector3(0.08, 0.135, -0.175)
	head_pivot.add_child(right_brow)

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
	dizzy_stars_node.position = Vector3(0.0, 0.44, 0.0)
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
		stache.position = Vector3(mx, 0.49, -0.22)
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

	# Disguise 3: Lamp Stealth Potted Palm on Stilts (uses horizon_foliage_wind.gdshader!)
	lamp_disguise_node = Node3D.new()
	lamp_disguise_node.position = Vector3(0.0, 2.55, 0.0)
	lamp_disguise_node.visible = false
	add_child(lamp_disguise_node)
	var pot: MeshInstance3D = MeshInstance3D.new()
	pot.mesh = LowPolyMeshKit.make_tapered_prism(0.26, 0.40, 0.50, 6, brass_mat)
	lamp_disguise_node.add_child(pot)
	var shade: MeshInstance3D = MeshInstance3D.new()
	shade.mesh = LowPolyMeshKit.make_tapered_prism(0.50, 0.26, 0.52, 6, glow_mat)
	shade.position = Vector3(0.0, 0.62, 0.0)
	lamp_disguise_node.add_child(shade)
	for fi: int in range(4):
		var frond: MeshInstance3D = MeshInstance3D.new()
		frond.mesh = LowPolyMeshKit.make_palm_frond(0.68, 0.20, wind_mat)
		frond.position = Vector3(0.0, 0.86, 0.0)
		frond.rotation.y = TAU * float(fi) / 4.0
		frond.rotation.x = deg_to_rad(18.0)
		lamp_disguise_node.add_child(frond)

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

func _build_stilt_leg(x_offset: float, leg_mat: Material, glow_mat: Material) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = Vector3(x_offset, 2.15, 0.0)
	add_child(pivot)

	var leg: MeshInstance3D = MeshInstance3D.new()
	leg.mesh = LowPolyMeshKit.make_tapered_prism(0.032, 0.048, 2.15, 6, leg_mat)
	leg.position = Vector3(0.0, -1.075, 0.0)
	pivot.add_child(leg)

	var shoe: MeshInstance3D = MeshInstance3D.new()
	shoe.mesh = LowPolyMeshKit.make_box(Vector3(0.12, 0.09, 0.30), glow_mat)
	shoe.position = Vector3(0.0, -2.105, -0.09)
	pivot.add_child(shoe)
	return pivot

func _build_arm(x_offset: float, sleeve_mat: Material, glove_mat: Material) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = Vector3(x_offset, 2.86, 0.0)
	add_child(pivot)

	var sleeve: MeshInstance3D = MeshInstance3D.new()
	sleeve.mesh = LowPolyMeshKit.make_tapered_prism(0.042, 0.068, 0.72, 6, sleeve_mat)
	sleeve.position = Vector3(0.0, -0.36, 0.0)
	pivot.add_child(sleeve)

	var hand: MeshInstance3D = MeshInstance3D.new()
	hand.mesh = LowPolyMeshKit.make_octa_sphere(0.085, 0.16, 3, 6, glove_mat)
	hand.position = Vector3(0.0, -0.74, 0.0)
	pivot.add_child(hand)
	return pivot
