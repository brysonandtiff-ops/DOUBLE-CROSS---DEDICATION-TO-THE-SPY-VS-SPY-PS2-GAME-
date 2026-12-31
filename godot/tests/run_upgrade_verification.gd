extends SceneTree
## Automated OpenGL3 / Headless Verification Suite for DOUBLE CROSS V15
## Writes structured JSON evidence to user://v15_verification_report.json (or --report-out=<path>).

var _passed: int = 0
var _failed: int = 0
var _results: Array[Dictionary] = []

func _assert_ok(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		print("[FAIL] ", label, (" :: " + detail) if detail != "" else "")
	_results.append({
		"name": label,
		"status": "PASS" if condition else "FAIL",
		"detail": detail,
	})

func _collect_active_shader_paths(node: Node, out_set: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null and (mi.mesh is ArrayMesh or mi.mesh is PrimitiveMesh) and mi.mesh.get_rid().is_valid():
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
	print("=== DOUBLE CROSS V16 VERIFICATION START ===")
	var gs_boot: Node = root.get_node_or_null("/root/GameSession")
	if gs_boot != null:
		gs_boot.set("launched_from_menu", true)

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

	# 3. All 5 Playable Visual Areas: 0 PrimitiveMesh, 5/5 HORIZON shaders, Marquee, Medallion, Espresso Bar & unique set-pieces
	var required_shaders: Array[String] = [
		"res://shaders/horizon_pbr_standard.gdshader",
		"res://shaders/horizon_orm_advanced.gdshader",
		"res://shaders/horizon_foliage_wind.gdshader",
		"res://shaders/horizon_scanner_pulse.gdshader",
		"res://shaders/horizon_volumetric_lantern.gdshader",
	]
	var stage_setpieces: Array[String] = [
		"GrandNeonPiano",
		"CryoVentPad",
		"EmergencyBrakeLever",
		"CarnivalBumper",
		"OrbitalLaserSweep",
	]
	var all_stages_clean: bool = true
	var setpieces_ok: bool = true
	var stage_fail_detail: String = ""
	var stage_metrics_list: Array[Dictionary] = []
	for sid: int in range(5):
		scene.call("load_stage", sid, false)
		await process_frame
		await process_frame
		var rep_s: Dictionary = inspector.inspect_scene_tree_metrics()
		var p_cnt: int = int(rep_s.get("primitive_meshes", -1))
		var active_sh: Dictionary = {}
		_collect_active_shader_paths(scene, active_sh)
		stage_metrics_list.append({
			"stage_id": sid,
			"array_meshes": int(rep_s.get("array_or_glb_meshes", 0)),
			"primitive_meshes": p_cnt,
			"shader_materials": int(rep_s.get("custom_shaders", 0)),
			"active_horizon_shaders": active_sh.size(),
		})
		for rsh: String in required_shaders:
			if not active_sh.has(rsh):
				all_stages_clean = false
				stage_fail_detail = "stage=%d missing %s" % [sid, rsh]
		if p_cnt != 0:
			all_stages_clean = false
			stage_fail_detail = "stage=%d prim_meshes=%d" % [sid, p_cnt]
		if env_b.find_child("StageMarqueeSign", true, false) == null \
				or env_b.find_child("AtriumMedallion", true, false) == null \
				or env_b.find_child("SpyEspressoBar", true, false) == null \
				or env_b.find_child(stage_setpieces[sid], true, false) == null:
			setpieces_ok = false
			stage_fail_detail = "stage=%d missing marquee/medallion/espresso/%s" % [sid, stage_setpieces[sid]]

	_assert_ok("All 5 visual stages load with 0 PrimitiveMesh & 5/5 live HORIZON shaders", all_stages_clean, stage_fail_detail)
	_assert_ok("All 5 stages include Marquee, Medallion, Espresso Bar & unique set-piece", setpieces_ok, stage_fail_detail)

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
		ch5_hp_ok and phase2_fired[0] and defeated_fired[0] and not boss.active_boss)

	# 5. Story Campaign advance_to_next_chapter() CH 01 -> CH 02
	scene.call("load_stage", 0, false)
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameSession")
	if gs != null:
		gs.set("story_campaign_active", true)
	var adv_ok: bool = bool(scene.call("advance_to_next_chapter"))
	var next_stage: int = int(gs.get("selected_stage")) if gs != null else -1
	_assert_ok("Story Campaign advance_to_next_chapter() CH 01 -> CH 02",
		gs != null and adv_ok and next_stage == 1)
	if gs != null:
		gs.set("story_campaign_active", false)

	# 6. Spy Espresso heal + speed boost & 3D Objective Waypoint Arrow
	scene.call("load_stage", 0, false)
	await process_frame
	cyan.reset_spy(Vector3(-4.8, 0.1, 5.8))
	cyan.health = 50.0
	cyan.heal_spy(35.0, 4.5)
	cyan.visual_builder.point_objective_arrow(Vector3(0.0, 0.1, 6.2), Color("#FF9F1C"))
	_assert_ok("Spy Espresso heal +35 HP & speed boost timer",
		is_equal_approx(cyan.health, 85.0) and cyan.speed_boost_timer > 4.0)
	_assert_ok("3D Objective Waypoint Arrow exists & aims at target",
		cyan.visual_builder.objective_arrow != null and cyan.visual_builder.objective_arrow.visible)

	# 7. Secret Dossier pickup unlocks lore & awards +250 score
	match_mgr.start_match(MatchManager.MatchMode.VERSUS_SPLIT_SCREEN)
	var dossier: SecretDossierPickup = env_b.find_child("SecretDossierPickup", true, false) as SecretDossierPickup
	var d_ok: bool = dossier != null and dossier.collect(cyan)
	_assert_ok("SecretDossierPickup collects & awards +250 PTS",
		d_ok and int(match_mgr.scores[1]) == 250)

	# 8. MatchManager combo streak bonus math
	match_mgr.start_match(MatchManager.MatchMode.VERSUS_SPLIT_SCREEN)
	match_mgr.add_score(1, 100)
	match_mgr.add_score(1, 100)
	match_mgr.add_score(1, 100)
	_assert_ok("MatchManager combo streak x1->x2->x3 bonus math",
		int(match_mgr.combo_streaks[1]) == 3 and int(match_mgr.scores[1]) == 375)

	# 9. Spy Dash / Dive-Roll invulnerability frames
	cyan.reset_spy(Vector3(-4.0, 0.1, 4.0))
	var dashed: bool = cyan.trigger_dash_action(Vector3(1.0, 0.0, 0.0))
	cyan.apply_trap_stun(1.2, Vector3.UP * 8.0, 25.0)
	_assert_ok("Spy Dash sets i-frames & blocks trap damage",
		dashed and cyan.dash_invuln_timer > 0.0 and is_equal_approx(cyan.health, 100.0))

	# 10. Sneak-Reclaim floor trap counterplay
	var reclaimed_flag: Array[bool] = [false]
	if banana_trap != null:
		banana_trap.armed = true
		banana_trap.trap_reclaimed.connect(func(_r: Node3D, _p: Vector3) -> void: reclaimed_flag[0] = true)
		var rec_ok: bool = banana_trap.reclaim_trap(cyan)
		_assert_ok("TrapBase Sneak-Reclaim disarms & emits signal",
			rec_ok and reclaimed_flag[0] and not banana_trap.armed)
	else:
		_assert_ok("TrapBase Sneak-Reclaim disarms & emits signal", false, "missing HoloBanana")

	# 11. Stationary Sneak-Defuse vs non-sneak booby trap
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
	_assert_ok("Stationary Sneak-Defuse & non-sneak booby damage", defuse_ok and cyan.health < 100.0)

	# 12. All 6 gadgets + Disguises + brows/chevron + ACES/Bloom/Fog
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

	var wenv: WorldEnvironment = scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_assert_ok("Post-FX ACES tonemap, glow bloom & fog enabled",
		wenv != null and wenv.environment != null
		and wenv.environment.tonemap_mode == Environment.TONE_MAPPER_ACES
		and wenv.environment.glow_enabled
		and wenv.environment.fog_enabled)

	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.TINY_TUX)
	var tux_ok: bool = cyan.visual_builder.tiny_tux_node.visible
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.OVERLOADED_BELLHOP)
	var bell_ok: bool = cyan.visual_builder.bellhop_luggage_node.visible
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.LAMP_STEALTH)
	var lamp_ok: bool = cyan.visual_builder.lamp_disguise_node.visible
	_assert_ok("DisguiseSystem toggles Tiny Tux, Bellhop, Lamp", tux_ok and bell_ok and lamp_ok)

	# 13. Save/Restore + Together Matrix remapping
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

	# 13b. V16 2-Player Story Co-Op Assertions
	var gs_v16: Node = root.get_node_or_null("/root/GameSession")
	if gs_v16 != null:
		gs_v16.call("reset_defaults")
	_assert_ok("V16 defaults to 2P Story Co-Op (5-min chapters)",
		gs_v16 != null and bool(gs_v16.get("story_campaign_active"))
		and int(gs_v16.get("selected_mode")) == 1
		and is_equal_approx(float(gs_v16.get("round_duration_seconds")), 300.0))

	var richness_ok: bool = true
	for ch_v16: Dictionary in StoryCampaignData.CHAPTERS:
		if String(ch_v16.get("chapter_tip", "")) == "" or String(ch_v16.get("boss_banter", "")) == "":
			richness_ok = false
	_assert_ok("StoryCampaignData V16: all 5 chapters have chapter_tip & boss_banter",
		richness_ok and StoryCampaignData.BANTER.has("high_five") and StoryCampaignData.BANTER.has("boss_down"))

	# Co-Op High-Five heals both spies with zero friendly fire
	match_mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	cyan.reset_spy(Vector3(0.0, 0.1, 4.0))
	magenta.reset_spy(Vector3(0.4, 0.1, 4.0))
	cyan.health = 50.0
	magenta.health = 60.0
	var hf_fired: Array[bool] = [false]
	cyan.interact_area.coop_high_five.connect(func(_a: Node3D, _b: Node3D, _p: Vector3) -> void: hf_fired[0] = true)
	cyan.interact_area._high_five_cooldown = 0.0
	cyan.interact_area._on_body_entered(magenta)
	_assert_ok("Co-Op High-Five heals both spies (+20 HP) & skips bump stun",
		hf_fired[0] and is_equal_approx(cyan.health, 70.0) and is_equal_approx(magenta.health, 80.0)
		and cyan.stun_timer <= 0.0 and magenta.stun_timer <= 0.0)

	# Co-Op Boxing Glove skips teammate & player trap ignores teammate/owner
	magenta.reset_spy(Vector3(0.8, 0.1, 4.0))
	cyan.reset_spy(Vector3(0.0, 0.1, 4.0))
	cyan.gadget_system.reset_cooldown()
	cyan.gadget_system.set_gadget_by_id(1)
	cyan.gadget_system.activate(cyan)
	var glove_safe: bool = is_equal_approx(magenta.health, 100.0) and magenta.stun_timer <= 0.0
	var trap_safe: bool = true
	if banana_trap != null:
		banana_trap.owner_id = 1
		banana_trap.armed = true
		banana_trap._on_body_entered(magenta)
		trap_safe = banana_trap.armed and is_equal_approx(magenta.health, 100.0)
		banana_trap.owner_id = 0
	_assert_ok("Co-Op zero friendly fire (Boxing Glove & player-planted Trap)", glove_safe and trap_safe)

	# MatchManager trigger_climax() + GameSession campaign stats accumulation
	match_mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	var climax_ok: bool = match_mgr.trigger_climax() and match_mgr.climax_fired and boss.active_boss
	if gs_v16 != null:
		gs_v16.call("reset_campaign_run")
		gs_v16.call("record_chapter_session_stats", 450, 380, 3, {"hits_taken": 1, "safes": 2}, {"hits_taken": 2, "safes": 2}, 145.0)
	_assert_ok("Act 2 trigger_climax() activates boss & campaign stats accumulate",
		climax_ok and gs_v16 != null and int(gs_v16.get("campaign_total_p1")) == 450 and int(gs_v16.get("campaign_total_p2")) == 380 and int(gs_v16.get("campaign_stars_total")) == 3)

	# MatchOverlayUI objective banner & Finale/Victory buttons
	var ovl: MatchOverlayUI = scene.get_node_or_null("MatchOverlayUI") as MatchOverlayUI
	ovl.set_objective_banner("ACT 1 TEST", Color("#2BFF88"))
	ovl.show_victory("CH 05", {1: 600, 2: 650}, "Awards", 3, true, true, "TEAM SCORE: 1250", "")
	_assert_ok("MatchOverlayUI ObjectivePill & Grand Finale interactive buttons",
		ovl.has_node("ObjectivePill") and ovl._card_mode == "FINALE" and ovl._btn_primary != null and ovl._btn_primary.visible)

	# 14. HorizonInspector 9/9 audit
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

	# Write structured JSON proof report
	var out_path: String = "user://v16_verification_report.json"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--report-out="):
			out_path = a.substr("--report-out=".length())
	var payload: Dictionary = {
		"schema": "double_cross.v16_verification_report",
		"godot_version": Engine.get_version_info().get("string", "4.3"),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"passed": _passed,
		"failed": _failed,
		"stage_metrics": stage_metrics_list,
		"horizon_slice_metrics": sm,
		"tests": _results,
	}
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t") + "\n")
		f.close()
		print("[REPORT SAVED] ", out_path)

	print("=== V16 VERIFICATION SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
