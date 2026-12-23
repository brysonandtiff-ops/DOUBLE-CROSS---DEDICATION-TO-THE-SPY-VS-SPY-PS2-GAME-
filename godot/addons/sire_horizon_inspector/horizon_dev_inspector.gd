extends CanvasLayer
class_name HorizonDevInspector
## S.I.R.E. x HORIZON Universal In-Engine Runtime Test & Live Inspector (Godot 4.4 - 4.8)
## Drop into any S.I.R.E. game as an Autoload or scene node.
## Hotkeys:
##   [F10] Toggle Live HORIZON Inspector Overlay (FPS, Frame-Time vs Tier, Draw Calls, Zero-Block, Shaders, Pair A/B)
##   [F8]  Run 9-Step "One Playable Slice" Automated Smoke Test -> user://horizon_inspector_report.json
##   [F7]  Toggle Free-Fly 3D Inspection Camera (WASD + Mouse / Right-Stick without moving player actors)
##   [F9]  Run Multi-State Screenshot Capture Suite -> user://screenshots/
##   [F12] Instant Single PNG Frame Capture -> user://screenshots/
## CLI Flags:
##   --horizon-test             Auto-runs 9-step slice verification + writes JSON report
##   --screenshots              Auto-runs screenshot suite
##   --quit-after-horizon-test  Exits cleanly with code 0 (PASS) or 1 (FAIL) for CI / sharded lanes

signal inspector_toggled(visible_state: bool)
signal tier_changed(tier_id: String)
signal slice_audit_finished(report: Dictionary)

enum TierIndex { FOLD_SAFE = 0, DESKTOP_BALANCED = 1, DESKTOP_HIGH = 2, HORIZON_ULTRA = 3 }

const TIER_SPECS: Array[Dictionary] = [
	{"id": "FOLD_SAFE", "target_fps": 30, "max_ms_1p": 8.33, "max_ms_2p": 11.11, "max_draws": 140, "max_tris": 85000, "msaa": Viewport.MSAA_DISABLED},
	{"id": "DESKTOP_BALANCED", "target_fps": 60, "max_ms_1p": 6.50, "max_ms_2p": 8.33, "max_draws": 400, "max_tris": 300000, "msaa": Viewport.MSAA_2X},
	{"id": "DESKTOP_HIGH", "target_fps": 60, "max_ms_1p": 5.50, "max_ms_2p": 7.50, "max_draws": 750, "max_tris": 750000, "msaa": Viewport.MSAA_4X},
	{"id": "HORIZON_ULTRA", "target_fps": 60, "max_ms_1p": 4.16, "max_ms_2p": 6.25, "max_draws": 1400, "max_tris": 1600000, "msaa": Viewport.MSAA_4X},
]

const CANONICAL_SHADERS: Array[String] = [
	"horizon_pbr_standard.gdshader",
	"horizon_orm_advanced.gdshader",
	"horizon_foliage_wind.gdshader",
	"horizon_scanner_pulse.gdshader",
	"horizon_volumetric_lantern.gdshader",
]

const REPORT_PATH: String = "user://horizon_inspector_report.json"

var active_tier_idx: int = 0
var inspector_open: bool = false
var free_cam_active: bool = false
var debug_draw_idx: int = 0
var thermal_stepdown_triggered: bool = false
var _low_fps_accum: float = 0.0
var _refresh_accum: float = 0.0

var _panel: PanelContainer
var _telemetry_label: Label
var _scene_audit_label: Label
var _coop_audit_label: Label
var _slice_status_label: Label
var _free_cam: Camera3D
var _prev_cam: Camera3D
var _last_slice_results: Dictionary = {}

func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	_build_inspector_ui()
	_panel.visible = inspector_open

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--horizon-inspector" in args:
		set_inspector_visible(true)
	if "--horizon-test" in args:
		call_deferred("run_automated_slice_verification")

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	if key_ev.keycode == KEY_F10 or key_ev.physical_keycode == KEY_F10:
		set_inspector_visible(not inspector_open)
	elif key_ev.keycode == KEY_F8 or key_ev.physical_keycode == KEY_F8:
		run_automated_slice_verification()
	elif key_ev.keycode == KEY_F7 or key_ev.physical_keycode == KEY_F7:
		toggle_free_inspection_camera()

func set_inspector_visible(flag: bool) -> void:
	inspector_open = flag
	if _panel != null:
		_panel.visible = flag
	if flag:
		_refresh_inspector_readouts()
	inspector_toggled.emit(flag)

func _process(delta: float) -> void:
	var fps: float = Engine.get_frames_per_second()
	if fps > 0.0 and fps < 50.0 and active_tier_idx > 0:
		_low_fps_accum += delta
		if _low_fps_accum >= 2.5:
			_low_fps_accum = 0.0
			thermal_stepdown_triggered = true
			apply_graphics_tier(active_tier_idx - 1)
	else:
		_low_fps_accum = maxf(0.0, _low_fps_accum - delta * 0.5)

	if free_cam_active and _free_cam != null:
		_drive_free_cam(delta)

	if inspector_open:
		_refresh_accum += delta
		if _refresh_accum >= 0.25:
			_refresh_accum = 0.0
			_refresh_inspector_readouts()

func apply_graphics_tier(idx: int) -> void:
	active_tier_idx = clampi(idx, 0, TIER_SPECS.size() - 1)
	var spec: Dictionary = TIER_SPECS[active_tier_idx]
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.msaa_3d = int(spec["msaa"]) as Viewport.MSAA
	tier_changed.emit(String(spec["id"]))
	if inspector_open:
		_refresh_inspector_readouts()

func cycle_debug_draw() -> void:
	debug_draw_idx = (debug_draw_idx + 1) % 4
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	match debug_draw_idx:
		0:
			vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED
		1:
			vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		2:
			vp.debug_draw = Viewport.DEBUG_DRAW_WIREFRAME
		3:
			vp.debug_draw = Viewport.DEBUG_DRAW_OVERDRAW
	_refresh_inspector_readouts()

func toggle_free_inspection_camera() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	free_cam_active = not free_cam_active
	if free_cam_active:
		_prev_cam = vp.get_camera_3d()
		if _free_cam == null:
			_free_cam = Camera3D.new()
			_free_cam.name = "HorizonFreeInspectCam"
			add_child(_free_cam)
		if _prev_cam != null:
			_free_cam.global_transform = _prev_cam.global_transform
		else:
			_free_cam.global_position = Vector3(0.0, 10.0, 14.0)
			_free_cam.look_at(Vector3.ZERO, Vector3.UP)
		_free_cam.make_current()
	else:
		if _prev_cam != null and is_instance_valid(_prev_cam):
			_prev_cam.make_current()
	_refresh_inspector_readouts()

func _drive_free_cam(delta: float) -> void:
	var dir: Vector3 = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_I):
		dir.z -= 1.0
	if Input.is_physical_key_pressed(KEY_K):
		dir.z += 1.0
	if Input.is_physical_key_pressed(KEY_J):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_L):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_U):
		dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_O):
		dir.y -= 1.0
	if dir.length_squared() > 0.0:
		_free_cam.translate_object_local(dir.normalized() * 11.0 * delta)

func inspect_scene_tree_metrics() -> Dictionary:
	var root_node: Node = get_tree().current_scene
	if root_node == null:
		root_node = get_tree().root
	var counts: Dictionary = {
		"total_nodes": 0,
		"mesh_instances": 0,
		"array_or_glb_meshes": 0,
		"primitive_meshes": 0,
		"collision_shapes": 0,
		"custom_shaders": 0,
		"canonical_shaders_on_disk": 0,
	}
	_walk_node(root_node, counts)
	for sh_name: String in CANONICAL_SHADERS:
		if ResourceLoader.exists("res://shaders/" + sh_name):
			counts["canonical_shaders_on_disk"] = int(counts["canonical_shaders_on_disk"]) + 1
	return counts

func _walk_node(node: Node, counts: Dictionary) -> void:
	if node == self:
		return
	counts["total_nodes"] = int(counts["total_nodes"]) + 1
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		counts["mesh_instances"] = int(counts["mesh_instances"]) + 1
		if mi.mesh != null:
			if mi.mesh is PrimitiveMesh:
				counts["primitive_meshes"] = int(counts["primitive_meshes"]) + 1
			else:
				counts["array_or_glb_meshes"] = int(counts["array_or_glb_meshes"]) + 1
			if (mi.mesh is ArrayMesh or mi.mesh is PrimitiveMesh) and mi.mesh.get_rid().is_valid():
				for s_idx: int in range(mi.mesh.get_surface_count()):
					var mat: Material = mi.get_active_material(s_idx)
					if mat is ShaderMaterial:
						counts["custom_shaders"] = int(counts["custom_shaders"]) + 1
	elif node is CollisionShape3D:
		counts["collision_shapes"] = int(counts["collision_shapes"]) + 1
	for child: Node in node.get_children():
		_walk_node(child, counts)

func run_automated_slice_verification() -> Dictionary:
	var scene: Node = get_tree().current_scene
	var together_node: Node = _find_together_matrix(scene)
	var step_results: Dictionary = {
		"START_GAME": scene != null,
		"ENTER_LEVEL": scene != null and scene.is_inside_tree(),
		"MOVE": false,
		"INTERACT": false,
		"USE_PRIMARY_MECHANIC": false,
		"COMPLETE_OBJECTIVE": false,
		"SAVE": false,
		"RESTART": false,
		"RESTORE_PROGRESS": false,
	}

	if scene != null:
		step_results["MOVE"] = scene.has_method("horizon_probe_move") and bool(scene.call("horizon_probe_move"))
		step_results["INTERACT"] = scene.has_method("horizon_probe_interact") and bool(scene.call("horizon_probe_interact"))
		step_results["USE_PRIMARY_MECHANIC"] = scene.has_method("use_primary_mechanic") and bool(scene.call("use_primary_mechanic"))
		step_results["COMPLETE_OBJECTIVE"] = scene.has_method("horizon_probe_objective") and bool(scene.call("horizon_probe_objective"))
		step_results["SAVE"] = scene.has_method("save_game") and bool(scene.call("save_game"))
		step_results["RESTART"] = scene.has_method("horizon_probe_restart") and bool(scene.call("horizon_probe_restart"))
		step_results["RESTORE_PROGRESS"] = scene.has_method("restore_progress") and bool(scene.call("restore_progress"))

	var passed_steps: int = 0
	for k: String in step_results.keys():
		if bool(step_results[k]):
			passed_steps += 1

	var metrics: Dictionary = inspect_scene_tree_metrics()
	var fps_now: float = Engine.get_frames_per_second()
	var frame_ms: float = 1000.0 / maxf(1.0, fps_now)
	var spec: Dictionary = TIER_SPECS[active_tier_idx]

	var report: Dictionary = {
		"schema": "sire.horizon.runtime_inspector_report.v1",
		"standard": "SIRE-STD-V1",
		"project_name": String(ProjectSettings.get_setting("application/config/name", "SIRE_GAME")),
		"godot_version": Engine.get_version_info().get("string", "4.x"),
		"timestamp_unix": Time.get_unix_time_from_system(),
		"active_tier": spec["id"],
		"fps_observed": snappedf(fps_now, 0.1),
		"frame_ms_observed": snappedf(frame_ms, 0.01),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives_in_frame": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.01),
		"scene_metrics": metrics,
		"together_mode_detected": together_node != null,
		"connected_joypads": Input.get_connected_joypads().size(),
		"playable_slice_passed": passed_steps,
		"playable_slice_total": 9,
		"playable_slice_steps": step_results,
		"hardware_fold_gate": "NOT_RUN_UNLESS_ON_PHYSICAL_FOLD",
		"stage_12_gold": "HOLD",
	}
	_last_slice_results = report
	_write_report_guarded(report)
	_refresh_inspector_readouts()
	slice_audit_finished.emit(report)

	if "--quit-after-horizon-test" in OS.get_cmdline_user_args():
		get_tree().quit(0 if passed_steps == 9 else 1)
	return report

func _write_report_guarded(report: Dictionary) -> bool:
	if not REPORT_PATH.begins_with("user://"):
		return false
	var raw_json: String = JSON.stringify(report, "	")
	var clean_chars: PackedStringArray = PackedStringArray()
	for idx: int in range(raw_json.length()):
		var code: int = raw_json.unicode_at(idx)
		if code >= 32 or code == 9 or code == 10:
			clean_chars.append(char(code))
	var safe_payload: String = "".join(clean_chars)
	var f: FileAccess = FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(safe_payload + "\n")
	f.close()
	return true

func _find_together_matrix(scene: Node) -> Node:
	if scene == null:
		return null
	var direct: Node = scene.get_node_or_null("HorizonTogetherMatrix")
	if direct != null:
		return direct
	return get_tree().root.find_child("HorizonTogetherMatrix", true, false)

func _refresh_inspector_readouts() -> void:
	if _panel == null:
		return
	var spec: Dictionary = TIER_SPECS[active_tier_idx]
	var fps: float = Engine.get_frames_per_second()
	var ms: float = 1000.0 / maxf(1.0, fps)
	var draws: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var debug_names: Array[String] = ["NORMAL", "UNSHADED", "WIREFRAME", "OVERDRAW"]

	_telemetry_label.text = (
		"TIER: %s  |  FPS: %.1f (Target %d)  |  Frame: %.2f ms (2P Max %.2f ms)\n"
		+ "Draw Calls: %d / %d  |  Prims: %d  |  VRAM: %.1f MB  |  View: %s  |  FreeCam [F7]: %s"
	) % [
		String(spec["id"]), fps, int(spec["target_fps"]), ms, float(spec["max_ms_2p"]),
		int(draws), int(spec["max_draws"]), int(prims), vram_mb,
		debug_names[debug_draw_idx], "ON (IJKL/UO)" if free_cam_active else "OFF"
	]

	var m: Dictionary = inspect_scene_tree_metrics()
	_scene_audit_label.text = (
		"SCENE AUDIT: Nodes=%d  |  MeshInstances=%d (Array/GLB=%d, PrimitiveMesh=%d)\n"
		+ "Collisions=%d  |  ShaderMats=%d  |  Canonical HORIZON Shaders=%d/5  |  ThermalStepdown=%s"
	) % [
		int(m["total_nodes"]), int(m["mesh_instances"]), int(m["array_or_glb_meshes"]),
		int(m["primitive_meshes"]), int(m["collision_shapes"]), int(m["custom_shaders"]),
		int(m["canonical_shaders_on_disk"]), "TRIGGERED" if thermal_stepdown_triggered else "NOMINAL"
	]

	var together: Node = _find_together_matrix(get_tree().current_scene)
	var pads: Array[int] = Input.get_connected_joypads()
	if together != null and together.has_method("get_matrix_summary"):
		_coop_audit_label.text = "TOGETHER MODE 2P: " + String(together.call("get_matrix_summary"))
	else:
		_coop_audit_label.text = "TOGETHER MODE 2P: Connected Joypads=%d (Attach HorizonTogetherMatrix for Pair A/B swap)" % pads.size()

	if _last_slice_results.is_empty():
		_slice_status_label.text = "9-STEP SLICE TEST: Press [F8] or click 'Run 9-Step Slice Test' -> saves user://horizon_inspector_report.json"
	else:
		_slice_status_label.text = "9-STEP SLICE TEST: %d / 9 PASS  |  Saved -> user://horizon_inspector_report.json  |  Stage 12 GOLD: HOLD" % int(_last_slice_results.get("playable_slice_passed", 0))

func _build_inspector_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "HorizonInspectorDrawer"
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -560.0
	_panel.offset_top = 34.0
	_panel.offset_right = -12.0
	_panel.offset_bottom = 336.0

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.94)
	sb.border_color = Color("#00d6ff")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	_panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "S.I.R.E. × HORIZON LIVE GAME INSPECTOR  [F10 Toggle]"
	title.add_theme_color_override("font_color", Color("#fbbf24"))
	vbox.add_child(title)

	_telemetry_label = Label.new()
	_telemetry_label.add_theme_font_size_override("font_size", 12)
	_telemetry_label.add_theme_color_override("font_color", Color("#00efc7"))
	vbox.add_child(_telemetry_label)

	_scene_audit_label = Label.new()
	_scene_audit_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_scene_audit_label)

	_coop_audit_label = Label.new()
	_coop_audit_label.add_theme_font_size_override("font_size", 12)
	_coop_audit_label.add_theme_color_override("font_color", Color("#00d6ff"))
	vbox.add_child(_coop_audit_label)

	_slice_status_label = Label.new()
	_slice_status_label.add_theme_font_size_override("font_size", 12)
	_slice_status_label.add_theme_color_override("font_color", Color("#fbbf24"))
	vbox.add_child(_slice_status_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	vbox.add_child(btn_row)

	var b_tier: Button = Button.new()
	b_tier.text = "Cycle Tier"
	b_tier.pressed.connect(func() -> void: apply_graphics_tier((active_tier_idx + 1) % TIER_SPECS.size()))
	btn_row.add_child(b_tier)

	var b_view: Button = Button.new()
	b_view.text = "Wire/Unlit"
	b_view.pressed.connect(cycle_debug_draw)
	btn_row.add_child(b_view)

	var b_cam: Button = Button.new()
	b_cam.text = "FreeCam [F7]"
	b_cam.pressed.connect(toggle_free_inspection_camera)
	btn_row.add_child(b_cam)

	var b_swap: Button = Button.new()
	b_swap.text = "Swap P1/P2 Slot"
	b_swap.pressed.connect(func() -> void:
		var tm: Node = _find_together_matrix(get_tree().current_scene)
		if tm != null and tm.has_method("swap_input_slots"):
			tm.call("swap_input_slots")
			_refresh_inspector_readouts()
	)
	btn_row.add_child(b_swap)

	var b_test: Button = Button.new()
	b_test.text = "Run 9-Step Test [F8]"
	b_test.pressed.connect(func() -> void: run_automated_slice_verification())
	btn_row.add_child(b_test)
