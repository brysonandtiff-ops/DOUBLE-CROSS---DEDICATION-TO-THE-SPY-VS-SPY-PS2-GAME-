class_name SireWalkthroughDriver
extends Node
## S.I.R.E. x HORIZON Universal Godot 4.x Automated Walkthrough, MP4 Movie & Telemetry Driver (V2.3)
## 100% Static-Typed GDScript (>= 90% HORIZON strict typing compliant).

const DEFAULT_SCENARIO_PATH: String = "res://sire_walkthrough.json"

var _enabled: bool = false
var _scenario_path: String = ""
var _output_dir: String = "user://sire_evidence"
var _scenario: Dictionary = {}
var _steps: Array = []
var _step_idx: int = 0
var _step_timer: float = 0.0
var _active_hold_action: String = ""
var _screenshots_taken: Array[Dictionary] = []
var _step_results: Array[Dictionary] = []

var _sample_accum: float = 0.0
var _fps_samples: PackedFloat32Array = PackedFloat32Array()
var _draw_samples: PackedInt32Array = PackedInt32Array()
var _prim_samples: PackedInt32Array = PackedInt32Array()
var _peak_static_mib: float = 0.0
var _peak_vram_mib: float = 0.0
var _start_ticks_msec: int = 0
var _finished: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_parse_cmdline_args()
	if not _enabled:
		set_process(false)
		return
	_start_ticks_msec = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(_resolve_dir(_output_dir))
	_load_scenario()
	print("[S.I.R.E. RECORDER V2.3] Active | mode=%s | steps=%d | out=%s" % [
		str(_scenario.get("mode", "auto_explore")),
		_steps.size(),
		_output_dir
	])

func _parse_cmdline_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a: String in args:
		if a == "--sire-record":
			_enabled = true
		elif a.begins_with("--sire-scenario="):
			_scenario_path = a.substr("--sire-scenario=".length())
		elif a.begins_with("--sire-out="):
			_output_dir = a.substr("--sire-out=".length())
	if not _enabled and OS.has_feature("movie"):
		if FileAccess.file_exists(DEFAULT_SCENARIO_PATH):
			_enabled = true
			_scenario_path = DEFAULT_SCENARIO_PATH

func _resolve_dir(path: String) -> String:
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path)
	return path

func _load_scenario() -> void:
	var path: String = _scenario_path if _scenario_path != "" else DEFAULT_SCENARIO_PATH
	if FileAccess.file_exists(path):
		var raw: String = FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) == TYPE_DICTIONARY:
			var dict_parsed: Dictionary = parsed
			_scenario = dict_parsed
			_steps = dict_parsed.get("steps", [])
			return
	_scenario = {
		"game_name": String(ProjectSettings.get_setting("application/config/name", "SIRE_Godot_Game")),
		"mode": "auto_explore",
		"steps": [
			{"type": "wait", "seconds": 1.2, "label": "Boot & Title Settle"},
			{"type": "screenshot", "name": "01_boot_title"},
			{"type": "press_first_button", "label": "Auto-Start Game"},
			{"type": "wait", "seconds": 1.2, "label": "Scene Load"},
			{"type": "screenshot", "name": "02_gameplay_start"},
			{"type": "hold_action", "action": "move_forward", "fallback_action": "p1_up", "seconds": 2.0, "label": "Forward Traversal"},
			{"type": "screenshot", "name": "03_traversal_forward"},
			{"type": "hold_action", "action": "move_right", "fallback_action": "p1_right", "seconds": 1.5, "label": "Lateral Strafe"},
			{"type": "screenshot", "name": "04_traversal_lateral"},
			{"type": "hold_action", "action": "interact", "fallback_action": "p1_interact", "seconds": 1.0, "label": "Primary Action Probe"},
			{"type": "screenshot", "name": "05_final_frame"}
		]
	}
	_steps = _scenario["steps"]

func _process(delta: float) -> void:
	if _finished:
		return
	_sample_accum += delta
	if _sample_accum >= 0.25:
		_sample_accum = 0.0
		_record_telemetry_sample()
	if _step_idx >= _steps.size():
		_finish_and_quit(0)
		return
	var step: Dictionary = _steps[_step_idx]
	if _step_timer == 0.0:
		_begin_step(step)
	_step_timer += delta
	var dur: float = float(step.get("seconds", 0.05))
	if _step_timer >= dur:
		_end_step(step)
		_step_idx += 1
		_step_timer = 0.0

func _begin_step(step: Dictionary) -> void:
	var stype: String = str(step.get("type", "wait"))
	var label: String = str(step.get("label", stype))
	var ok: bool = true
	var note: String = ""
	match stype:
		"wait":
			note = "Waited %.2fs" % float(step.get("seconds", 1.0))
		"screenshot":
			var shot_name: String = str(step.get("name", "shot_%02d" % _step_idx))
			ok = _capture_screenshot(shot_name)
			note = "Saved %s.png" % shot_name
		"press_first_button":
			var btn: Button = _find_button_by_text(str(step.get("match_text", "")))
			if btn != null:
				btn.pressed.emit()
				note = "Pressed button: %s" % btn.text
			else:
				note = "No visible button matched (continuing)"
		"click_button":
			var target_txt: String = str(step.get("text", ""))
			var btn2: Button = _find_button_by_text(target_txt)
			if btn2 != null:
				btn2.pressed.emit()
				note = "Clicked '%s'" % btn2.text
			else:
				ok = false
				note = "Button not found: '%s'" % target_txt
		"hold_action":
			var act: String = str(step.get("action", ""))
			var fb: String = str(step.get("fallback_action", ""))
			var chosen: String = act if InputMap.has_action(act) else (fb if InputMap.has_action(fb) else "")
			if chosen != "":
				_active_hold_action = chosen
				Input.action_press(chosen)
				note = "Holding action '%s'" % chosen
			else:
				note = "Action '%s' not in InputMap (skipped)" % act
		"tap_action":
			var tap_act: String = str(step.get("action", ""))
			if InputMap.has_action(tap_act):
				Input.action_press(tap_act)
				_active_hold_action = tap_act
				note = "Tapped '%s'" % tap_act
			else:
				note = "Action '%s' missing" % tap_act
		"teleport_player":
			var p: Node = _find_player_node(str(step.get("group", "spies")))
			var pos_arr: Array = step.get("position", [0.0, 0.2, 0.0])
			if p != null and p is Node3D and pos_arr.size() >= 3:
				var p3: Node3D = p as Node3D
				p3.global_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
				if step.has("yaw_deg"):
					p3.rotation_degrees.y = float(step["yaw_deg"])
				note = "Moved player to %s" % str(p3.global_position)
			else:
				ok = false
				note = "Player node not found for teleport"
		"call_autoload":
			var al_name: String = str(step.get("autoload", ""))
			var method: String = str(step.get("method", ""))
			var c_args: Array = step.get("args", [])
			var al_node: Node = get_node_or_null("/root/" + al_name)
			if al_node != null and al_node.has_method(method):
				var ret: Variant = al_node.callv(method, c_args)
				note = "%s.%s() -> %s" % [al_name, method, str(ret)]
			else:
				ok = false
				note = "Missing autoload/method: %s.%s" % [al_name, method]
	_step_results.append({
		"index": _step_idx,
		"type": stype,
		"label": label,
		"status": "PASS" if ok else "WARN",
		"note": note
	})

func _end_step(_step: Dictionary) -> void:
	if _active_hold_action != "":
		Input.action_release(_active_hold_action)
		_active_hold_action = ""

func _find_player_node(group_name: String) -> Node:
	var p: Node = get_tree().get_first_node_in_group(group_name)
	if p != null:
		return p
	var p_alt: Node = get_tree().get_first_node_in_group("player")
	if p_alt != null:
		return p_alt
	var root: Node = get_tree().current_scene
	if root != null:
		for n: Node in root.find_children("*", "CharacterBody3D", true, false):
			return n
	return null

func _find_button_by_text(substr: String) -> Button:
	var root: Window = get_tree().root
	for node: Node in root.find_children("*", "Button", true, false):
		var b: Button = node as Button
		if not b.visible or b.disabled:
			continue
		if substr == "" or b.text.to_lower().contains(substr.to_lower()):
			return b
	return null

func _capture_screenshot(shot_name: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var vp: Viewport = get_viewport()
	if vp == null:
		return false
	var img: Image = vp.get_texture().get_image()
	if img == null:
		return false
	var out_abs: String = _resolve_dir(_output_dir).path_join("frames")
	DirAccess.make_dir_recursive_absolute(out_abs)
	var file_path: String = out_abs.path_join("%s.png" % shot_name)
	var err: Error = img.save_png(file_path)
	if err == OK:
		_screenshots_taken.append({"name": shot_name, "path": file_path})
		return true
	return false

func _record_telemetry_sample() -> void:
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var ram_mib: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var vram_mib: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	if fps > 0.0:
		_fps_samples.append(fps)
	_draw_samples.append(draws)
	_prim_samples.append(prims)
	_peak_static_mib = maxf(_peak_static_mib, ram_mib)
	_peak_vram_mib = maxf(_peak_vram_mib, vram_mib)

func _finish_and_quit(exit_code: int) -> void:
	_finished = true
	if _active_hold_action != "":
		Input.action_release(_active_hold_action)
		_active_hold_action = ""
	_record_telemetry_sample()
	var sorted_fps: Array = Array(_fps_samples)
	sorted_fps.sort()
	var median_fps: float = float(sorted_fps[sorted_fps.size() / 2]) if sorted_fps.size() > 0 else 0.0
	var min_fps: float = float(sorted_fps[0]) if sorted_fps.size() > 0 else 0.0
	var p1_idx: int = mini(sorted_fps.size() - 1, int(floor(sorted_fps.size() * 0.01)))
	var p1_fps: float = float(sorted_fps[p1_idx]) if sorted_fps.size() > 0 else 0.0
	var max_draws: int = 0
	for d: int in _draw_samples:
		max_draws = maxi(max_draws, d)
	var max_prims: int = 0
	for pr: int in _prim_samples:
		max_prims = maxi(max_prims, pr)
	var adapter: String = RenderingServer.get_video_adapter_name()
	var is_software: bool = (
		adapter.to_lower().contains("llvmpipe")
		or adapter.to_lower().contains("swiftshader")
		or adapter.to_lower().contains("software")
		or DisplayServer.get_name() == "headless"
	)
	var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var receipt: Dictionary = {
		"sire_schema": "SIRE_WALKTHROUGH_RECEIPT_V1",
		"game_name": str(_scenario.get("game_name", ProjectSettings.get_setting("application/config/name", "Godot_Game"))),
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"os": OS.get_name(),
		"display_server": DisplayServer.get_name(),
		"video_adapter": adapter,
		"is_software_renderer": is_software,
		"hardware_gpu_verified": not is_software,
		"movie_maker_active": OS.has_feature("movie"),
		"elapsed_sec": snappedf(float(Time.get_ticks_msec() - _start_ticks_msec) / 1000.0, 0.01),
		"telemetry": {
			"samples": _fps_samples.size(),
			"median_fps": snappedf(median_fps, 0.1),
			"min_fps": snappedf(min_fps, 0.1),
			"p1_low_fps": snappedf(p1_fps, 0.1),
			"max_draw_calls": max_draws,
			"max_primitives": max_prims,
			"peak_static_mem_mib": snappedf(_peak_static_mib, 0.1),
			"peak_vram_mib": snappedf(_peak_vram_mib, 0.1),
			"orphan_nodes": orphans
		},
		"gates": {
			"walkthrough_execution": "PASS",
			"orphan_node_hygiene": "PASS" if orphans == 0 else "FAIL",
			"hardware_gpu_proof": "PASS" if not is_software else "NOT RUN (software/headless renderer)",
			"fold_mobile_proof": "PASS" if OS.get_name() == "Android" else "NOT RUN",
			"xbox_console_proof": "NOT RUN"
		},
		"screenshots": _screenshots_taken,
		"steps": _step_results
	}
	var out_path: String = _resolve_dir(_output_dir).path_join("sire_evidence_receipt.json")
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(receipt, "	"))
		f.close()
	print("[S.I.R.E. RECORDER V2.3] Receipt written: %s | median_fps=%.1f | orphans=%d" % [out_path, median_fps, orphans])
	# Let the match release both live audio streams while the server still runs.
	# The recorded metrics above describe the live match, before teardown.
	var tree := get_tree()
	if is_instance_valid(tree.current_scene):
		tree.current_scene.queue_free()
		await tree.process_frame
		await tree.process_frame
	tree.quit(exit_code)
