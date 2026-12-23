extends SceneTree
## Automated headless verification suite for DOUBLE CROSS V14
## (All 5 Visual Areas, Gameplay, Dash, Trap-Reclaim, Story Campaign & 5/5 HORIZON Shaders).

var _passed: int = 0
var _failed: int = 0

func _assert_ok(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		print("[FAIL] ", label, (" :: " + detail) if detail != "" else "")

func _collect_active_shader_paths(node: Node, out_set: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			for si: int in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(si)
				if mat is ShaderMaterial:
					var sm: ShaderMaterial = mat as ShaderMaterial
					if sm.shader != null:
						out_set[sm.shader.resource_path] = true
	for child: Node in node.get_children():
		_collect_active_shader_paths(child, out_set)

func _init() -> void:
	call_deferred("_run_all")

func _run_all() -> void:
	print("=== DOUBLE CROSS V14 VERIFICATION START ===")

	var packed: PackedScene = load("res://scenes/main/hotel_slice_main.tscn") as PackedScene
	_assert_ok("Load hotel_slice_main.tscn", packed != null)
	if packed == null:
		quit(1)
		return
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	await process_frame

	# 1. Main menu with Stage selector & Dossier Codex
	var menu_packed: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	_assert_ok("Load main_menu.tscn", menu_packed != null)
	if menu_packed != null:
		var menu_node: Node = menu_packed.instantiate()
		root.add_child(menu_node)
		await process_frame
		_assert_ok("MainMenu has StageBtn, CodexBtn, CodexModal & portraits",
			menu_node.has_node("Center/MainCard/Pad/VBox/MatchRow/StageBtn")
			and menu_node.has_node("Center/MainCard/Pad/VBox/StageRow/CodexBtn")
			and menu_node.has_node("CodexModal")
			and menu_node.has_node("Center/MainCard/Pad/VBox/LoadoutRow/P1Box/P1Portrait"))
		menu_node.queue_free()
		await process_frame

	var match_mgr: MatchManager = scene.get_node_or_null("MatchManager") as MatchManager
	var cyan: SpyController = scene.get_node_or_null("Actors/CyanAgent") as SpyController
	var magenta: SpyController = scene.get_node_or_null("Actors/MagentaRival") as SpyController
	var safe: SearchableSafe = scene.get_node_or_null("HeistFixtures/Safe_Microfilm") as SearchableSafe
	var boss: GeneralClockworkBoss = scene.get_node_or_null("Actors/GeneralClockwork") as GeneralClockworkBoss
	var together: HorizonTogetherMatrix = scene.get_node_or_null("HorizonTogetherMatrix") as HorizonTogetherMatrix
	var inspector: HorizonDevInspector = root.get_node_or_null("HorizonInspector") as HorizonDevInspector
	var env_b: HotelEnvironmentBuilder = scene.get_node_or_null("HotelGeometry") as HotelEnvironmentBuilder
	var banana_trap: TrapBase = scene.get_node_or_null("TrapsAndProps/HoloBanana") as TrapBase

	# 2. StoryCampaignData integrity & persistent lore/chapter save round-trip
	var chapters_ok: bool = StoryCampaignData.CHAPTERS.size() == 5
	for ch: Dictionary in StoryCampaignData.CHAPTERS:
		if (ch.get("intro_beats", []) as Array).is_empty() or (ch.get("outro_beats", []) as Array).is_empty():
			chapters_ok = false
		if String(ch.get("lore_id", "")) == "":
			chapters_ok = false
	StoryCampaignData.record_chapter_clear(2, 990, 3)
	StoryCampaignData.unlock_lore("lore_express_ticket")
	var cprog: Dictionary = StoryCampaignData.load_progress()
	var c_cleared: Dictionary = cprog.get("cleared_stages", {})
	var c_lore: Array = cprog.get("unlocked_lore", [])
	_assert_ok("StoryCampaignData 5 chapters + save/lore round-trip",
		chapters_ok and int(c_cleared.get("2", {}).get("stars", 0)) == 3 and c_lore.has("lore_express_ticket"))

	# 3. All 5 Playable Visual Areas load cleanly with 0 PrimitiveMesh & ALL 5/5 canonical HORIZON shaders live!
	var required_shaders: Array[String] = [
		"res://shaders/horizon_pbr_standard.gdshader",
		"res://shaders/horizon_orm_advanced.gdshader",
		"res://shaders/horizon_foliage_wind.gdshader",
		"res://shaders/horizon_scanner_pulse.gdshader",
		"res://shaders/horizon_volumetric_lantern.gdshader",
	]
	var all_stages_clean: bool = true
	var shader_fail_detail: String = ""
	for sid: int in range(5):
		scene.call("load_stage", sid, false)
		await process_frame
		await process_frame
		var rep_s: Dictionary = inspector.inspect_scene_tree_metrics()
		var p_cnt: int = int(rep_s.get("primitive_meshes", -1))
		var active_sh: Dictionary = {}
		_collect_active_shader_paths(scene, active_sh)
		for rsh: String in required_shaders:
			if not active_sh.has(rsh):
				all_stages_clean = false
				shader_fail_detail = "stage=%d missing %s" % [sid, rsh]
		if p_cnt != 0:
			all_stages_clean = false
			shader_fail_detail = "stage=%d prim_meshes=%d" % [sid, p_cnt]
	_assert_ok("All 5 visual stages load with 0 PrimitiveMesh & 5/5 live HORIZON shaders",
		all_stages_clean, shader_fail_detail)

	# 4. Chapter 5 Overlord Boss scaling (320 HP) & Phase 2/Defeat
	var phase2_fired: Array[bool] = [false]
	var defeated_fired: Array[bool] = [false]
	boss.boss_phase_changed.connect(func(p: int) -> void:
		if p == 2: phase2_fired[0] = true
	)
	boss.boss_defeated.connect(func(_pos: Vector3) -> void:
		defeated_fired[0] = true
	)
	var ch5_hp_ok: bool = is_equal_approx(boss.max_hp, 320.0)
	boss.set_boss_enabled(true)
	boss.take_overload_hit(170.0)
	boss.take_overload_hit(160.0)
	_assert_ok("Chapter 5 Boss 320 HP, Phase 2 overdrive & defeat",
		ch5_hp_ok and phase2_fired[0] and defeated_fired[0] and not boss.active_boss,
		"max_hp=%.1f p2=%s def=%s" % [boss.max_hp, str(phase2_fired[0]), str(defeated_fired[0])])

	# 5. Secret Dossier pickup unlocks lore & awards +250 score
	scene.call("load_stage", 0, false)
	await process_frame
	match_mgr.start_match(MatchManager.MatchMode.VERSUS_SPLIT_SCREEN)
	var dossier: SecretDossierPickup = env_b.find_child("SecretDossierPickup", true, false) as SecretDossierPickup
	var d_ok: bool = dossier != null and dossier.collect(cyan)
	_assert_ok("SecretDossierPickup collects & awards +250 PTS",
		d_ok and int(match_mgr.scores[1]) == 250,
		"d_ok=%s score=%d" % [str(d_ok), int(match_mgr.scores[1])])

	# 6. MatchManager combo streak bonus math
	match_mgr.start_match(MatchManager.MatchMode.VERSUS_SPLIT_SCREEN)
	match_mgr.add_score(1, 100) # x1 -> 100
	match_mgr.add_score(1, 100) # x2 -> 225
	match_mgr.add_score(1, 100) # x3 -> 375
	_assert_ok("MatchManager combo streak x1->x2->x3 bonus math",
		int(match_mgr.combo_streaks[1]) == 3 and int(match_mgr.scores[1]) == 375)

	# 7. Spy Dash / Dive-Roll invulnerability frames
	cyan.reset_spy(Vector3(-4.0, 0.1, 4.0))
	var dashed: bool = cyan.trigger_dash_action(Vector3(1.0, 0.0, 0.0))
	cyan.apply_trap_stun(1.2, Vector3.UP * 8.0, 25.0) # blocked by dash i-frames!
	_assert_ok("Spy Dash sets i-frames & blocks trap damage",
		dashed and cyan.dash_invuln_timer > 0.0 and is_equal_approx(cyan.health, 100.0))

	# 8. Sneak-Reclaim floor trap counterplay
	var reclaimed_flag: Array[bool] = [false]
	if banana_trap != null:
		banana_trap.armed = true
		banana_trap.trap_reclaimed.connect(func(_r: Node3D, _p: Vector3) -> void: reclaimed_flag[0] = true)
		var rec_ok: bool = banana_trap.reclaim_trap(cyan)
		_assert_ok("TrapBase Sneak-Reclaim disarms & emits signal",
			rec_ok and reclaimed_flag[0] and not banana_trap.armed)
	else:
		_assert_ok("TrapBase Sneak-Reclaim disarms & emits signal", false, "missing HoloBanana")

	# 9. Stationary Sneak-Defuse vs non-sneak booby trap
	safe.reset_safe()
	cyan.reset_spy(Vector3(-8.5, 0.1, -0.8))
	safe.rig_booby_trap(2)
	cyan.is_sneaking_input = true
	cyan.state = SpyController.State.IDLE
	safe.interact(cyan)
	var defuse_ok: bool = safe.booby_trapped_by == 0 and is_equal_approx(cyan.health, 100.0)
	safe.reset_safe()
	cyan.reset_spy(Vector3(-8.5, 0.1, -0.8))
	safe.rig_booby_trap(2)
	cyan.is_sneaking_input = false
	cyan.state = SpyController.State.IDLE
	safe.interact(cyan)
	_assert_ok("Stationary Sneak-Defuse & non-sneak booby damage",
		defuse_ok and cyan.health < 100.0)

	# 10. All 6 gadgets + Disguises (incl. Tiny Tux, Bellhop, Lamp) + 3D brows/chevron
	var all_gadgets_ok: bool = true
	var rc_spawned: bool = false
	for gid: int in range(6):
		cyan.reset_spy(Vector3(-4.0, 0.1, 4.0))
		cyan.gadget_system.reset_cooldown()
		cyan.gadget_system.set_gadget_by_id(gid)
		if not cyan.gadget_system.activate(cyan):
			all_gadgets_ok = false
		if gid == 4 and cyan.bounce_suit_timer <= 0.0:
			all_gadgets_ok = false
		if gid == 5:
			rc_spawned = cyan.get_parent().get_node_or_null("RCDecoyBot") != null
	_assert_ok("All 6 gadgets + RC Decoy Bot + brows/chevron",
		all_gadgets_ok and rc_spawned and cyan.visual_builder.left_brow != null and cyan.visual_builder.marker_chevron != null)

	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.TINY_TUX)
	var tux_ok: bool = cyan.visual_builder.tiny_tux_node.visible
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.OVERLOADED_BELLHOP)
	var bell_ok: bool = cyan.visual_builder.bellhop_luggage_node.visible
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.LAMP_STEALTH)
	var lamp_ok: bool = cyan.visual_builder.lamp_disguise_node.visible
	_assert_ok("DisguiseSystem toggles Tiny Tux, Bellhop, Lamp", tux_ok and bell_ok and lamp_ok)

	# 11. Save/Restore round-trip + Together Matrix remapping incl. dash
	cyan.reset_spy(Vector3(-4.8, 0.1, 5.8))
	magenta.reset_spy(Vector3(4.8, 0.1, 5.8))
	match_mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	match_mgr.scores[1] = 450
	match_mgr.scores[2] = 300
	cyan.health = 72.5
	cyan.give_intel_item("M")
	cyan.set_carrying_master_case(true)
	var saved: bool = bool(scene.call("save_game"))
	cyan.reset_spy(Vector3(-4.8, 0.1, 5.8))
	match_mgr.scores[1] = 0
	var restored: bool = bool(scene.call("restore_progress"))
	_assert_ok("save_game() + restore_progress() round-trip",
		saved and restored and int(match_mgr.scores[1]) == 450 and int(match_mgr.scores[2]) == 300
		and is_equal_approx(cyan.health, 72.5) and cyan.has_intel_item("M") and cyan.carrying_master_case)

	together.assign_gamepad_slots(2, 5)
	var d_before: int = together.get_action_joypad_device("p1_dash")
	together.swap_input_slots()
	var d_after: int = together.get_action_joypad_device("p1_dash")
	_assert_ok("HorizonTogetherMatrix remaps p1_dash on Pair A & swap", d_before == 2 and d_after == 5)

	# 12. HorizonInspector 9/9 audit
	var report: Dictionary = inspector.run_automated_slice_verification()
	var sm: Dictionary = report.get("scene_metrics", {})
	var passed_9: int = int(report.get("playable_slice_passed", 0))
	print("METRICS: slice=%d/9 | prim_meshes=%d | array_meshes=%d | shader_mats=%d | canonical_shaders=%d/5" % [
		passed_9,
		int(sm.get("primitive_meshes", -1)),
		int(sm.get("array_or_glb_meshes", 0)),
		int(sm.get("custom_shaders", 0)),
		int(sm.get("canonical_shaders_on_disk", 0)),
	])
	_assert_ok("HorizonInspector 9/9 slice pass", passed_9 == 9)
	_assert_ok("Zero PrimitiveMesh nodes remain", int(sm.get("primitive_meshes", -1)) == 0)

	print("=== V14 VERIFICATION SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
