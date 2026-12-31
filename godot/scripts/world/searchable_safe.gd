extends Area3D
class_name SearchableSafe

@export var item_code: String = "M"
@export var item_title: String = "MICROFILM"
@export var indicator_color: Color = Color("#2CE6FF")

var has_intel: bool = true
var booby_trapped_by: int = 0
var _beacon_mesh: MeshInstance3D
var _trap_led: MeshInstance3D
var _pulse_time: float = 0.0

signal safe_looted(spy: Node3D, item_code: String, item_title: String, world_pos: Vector3)
signal safe_booby_triggered(victim: Node3D, planter_id: int, world_pos: Vector3)
signal safe_defused(defuser: Node3D, world_pos: Vector3)
signal safe_rigged(planter_id: int, world_pos: Vector3)

func _ready() -> void:
	add_to_group("searchable_safes")
	_build_safe_visual()
	body_entered.connect(_on_body_entered)

func _build_safe_visual() -> void:
	var cabinet: MeshInstance3D = MeshInstance3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color("#253047")
	mat.metallic = 0.40
	mat.roughness = 0.55
	cabinet.mesh = LowPolyMeshKit.make_box(Vector3(1.15, 1.35, 0.85), mat)
	cabinet.position.y = 0.675
	add_child(cabinet)

	var dial: MeshInstance3D = MeshInstance3D.new()
	var brass: StandardMaterial3D = StandardMaterial3D.new()
	brass.albedo_color = Color("#B68B4C")
	brass.metallic = 0.6
	dial.mesh = LowPolyMeshKit.make_tapered_prism(0.18, 0.18, 0.08, 8, brass)
	dial.rotation.x = deg_to_rad(90.0)
	dial.position = Vector3(0.0, 0.72, 0.45)
	add_child(dial)

	_beacon_mesh = MeshInstance3D.new()
	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.albedo_color = indicator_color
	gmat.emission_enabled = true
	gmat.emission = indicator_color
	gmat.emission_energy_multiplier = 2.4
	_beacon_mesh.mesh = LowPolyMeshKit.make_octa_sphere(0.24, 0.48, 3, 6, gmat)
	_beacon_mesh.position = Vector3(0.0, 1.68, 0.0)
	add_child(_beacon_mesh)

	_trap_led = MeshInstance3D.new()
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.albedo_color = Color("#FF2FA6")
	rmat.emission_enabled = true
	rmat.emission = Color("#FF2FA6")
	rmat.emission_energy_multiplier = 2.8
	_trap_led.mesh = LowPolyMeshKit.make_octa_sphere(0.11, 0.22, 2, 6, rmat)
	_trap_led.position = Vector3(0.42, 1.25, 0.44)
	_trap_led.visible = false
	add_child(_trap_led)

func _process(delta: float) -> void:
	_pulse_time += delta
	if _beacon_mesh != null and _beacon_mesh.visible:
		_beacon_mesh.rotation.y += delta * 2.2
		_beacon_mesh.position.y = 1.68 + sin(_pulse_time * 3.5) * 0.08
	if _trap_led != null and _trap_led.visible:
		var s: float = 0.85 + 0.35 * absf(sin(_pulse_time * 9.0))
		_trap_led.scale = Vector3(s, s, s)

func reset_safe() -> void:
	has_intel = true
	booby_trapped_by = 0
	if _beacon_mesh != null:
		_beacon_mesh.visible = true
	if _trap_led != null:
		_trap_led.visible = false

func get_prompt(actor: Node3D) -> String:
	var pid: int = int(actor.get("player_id")) if actor.get("player_id") != null else 1
	var use_k: String = "F" if pid == 1 else "."
	var rig_k: String = "T" if pid == 1 else "B"
	var is_coop: bool = (GameSession.selected_mode == 1)
	if not is_coop and booby_trapped_by != 0 and booby_trapped_by != pid:
		return "[SHIFT+%s] DEFUSE RIGGED SAFE" % use_k
	if has_intel:
		if is_coop:
			return "[%s] LOOT %s" % [use_k, item_title]
		return "[%s] LOOT %s  •  [%s] RIG" % [use_k, item_title, rig_k]
	if not is_coop and booby_trapped_by == 0:
		return "[%s] RIG BOOBY TRAP" % rig_k
	return ""

func rig_booby_trap(planter_id: int) -> bool:
	if booby_trapped_by == planter_id:
		return false
	booby_trapped_by = planter_id
	if _trap_led != null:
		_trap_led.visible = true
	emit_signal("safe_rigged", planter_id, global_position)
	return true

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("spies"):
		interact(body)

func interact(actor: Node3D) -> void:
	var pid: int = int(actor.get("player_id")) if actor.get("player_id") != null else 1
	if GameSession.selected_mode != 1 and booby_trapped_by != 0 and booby_trapped_by != pid:
		var is_sneaking: bool = bool(actor.get("is_sneaking_input")) or (int(actor.get("state")) == 1)
		var planter_id: int = booby_trapped_by
		booby_trapped_by = 0
		if _trap_led != null:
			_trap_led.visible = false
		if is_sneaking:
			emit_signal("safe_defused", actor, global_position)
		else:
			if actor.has_method("apply_trap_stun"):
				actor.call("apply_trap_stun", 1.5, Vector3(0.0, 10.5, 3.5), 25.0)
			emit_signal("safe_booby_triggered", actor, planter_id, global_position)
			return

	if has_intel:
		if actor.has_method("has_intel_item") and bool(actor.call("has_intel_item", item_code)):
			return
		has_intel = false
		if _beacon_mesh != null:
			_beacon_mesh.visible = false
		if actor.has_method("give_intel_item"):
			actor.call("give_intel_item", item_code)
		emit_signal("safe_looted", actor, item_code, item_title, global_position)
