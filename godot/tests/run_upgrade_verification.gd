extends SceneTree
## Automated headless verification suite for DOUBLE CROSS V13 Upgrade Everywhere Pass.

var _passed: int = 0
var _failed: int = 0

func _assert_ok(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		print("[FAIL] ", label, (" :: " + detail) if detail != "" else "")

func _init() -> void:
	call_deferred("_run_all")

func _run_all() -> void:
	print("=== DOUBLE CROSS V13 UPGRADE VERIFICATION START ===")

	# 1. Load main scene
	var packed: PackedScene = load("res://scenes/main/hotel_slice_main.tscn") as PackedScene
	_assert_ok("Load hotel_slice_main.tscn", packed != null)
	if packed == null:
		quit(1)
		return
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	current_scene = scene

	# Wait 2 frames for _ready() & deferred setup
	await process_frame
	await process_frame

	# 2. Main menu scene load check
	var menu_packed: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	_assert_ok("Load main_menu.tscn", menu_packed != null)
	if menu_packed != null:
		var menu_node: Node = menu_packed.instantiate()
		root.add_child(menu_node)
		await process_frame
		_assert_ok("MainMenu has portrait previews & independent buttons",
			menu_node.has_node("Center/MainCard/Pad/VBox/LoadoutRow/P1Box/P1Portrait")
			and menu_node.has_node("Center/MainCard/Pad/VBox/LoadoutRow/P2Box/P2Btns/P2OutfitBtn")
			and menu_node.has_node("Center/MainCard/Pad/VBox/MatchRow/TimeBtn"))
		menu_node.queue_free()
		await process_frame

	var match_mgr: MatchManager = scene.get_node_or_null("MatchManager") as MatchManager
	var cyan: SpyController = scene.get_node_or_null("Actors/CyanAgent") as SpyController
	var magenta: SpyController = scene.get_node_or_null("Actors/MagentaRival") as SpyController
	var safe: SearchableSafe = scene.get_node_or_null("HeistFixtures/Safe_Microfilm") as SearchableSafe
	var boss: GeneralClockworkBoss = scene.get_node_or_null("Actors/GeneralClockwork") as GeneralClockworkBoss
	var together: HorizonTogetherMatrix = scene.get_node_or_null("HorizonTogetherMatrix") as HorizonTogetherMatrix
	var inspector: HorizonDevInspector = root.get_node_or_null("HorizonInspector") as HorizonDevInspector

	# 3. MatchManager combo streak math & bonuses
	match_mgr.start_match(MatchManager.MatchMode.VERSUS_SPLIT_SCREEN)
	match_mgr.add_score(1, 100) # x1 -> +100
	match_mgr.add_score(1, 100) # x2 -> +125 (total 225)
	match_mgr.add_score(1, 100) # x3 -> +150 (total 375)
	_assert_ok("MatchManager combo streak x1->x2->x3 bonus math",
		int(match_mgr.combo_streaks[1]) == 3 and int(match_mgr.scores[1]) == 375,
		"streak=%s score=%s" % [str(match_mgr.combo_streaks[1]), str(match_mgr.scores[1])])

	# 4. Stationary Sneak-Defuse vs non-sneak booby trap
	safe.reset_safe()
	cyan.reset_spy(Vector3(-8.5, 0.1, -0.8))
	safe.rig_booby_trap(2)
	cyan.is_sneaking_input = true
	cyan.state = SpyController.State.IDLE
	safe.interact(cyan)
	_assert_ok("Stationary Sneak-Defuse disarms trap with zero damage",
		safe.booby_trapped_by == 0 and is_equal_approx(cyan.health, 100.0),
		"booby=%d hp=%.1f" % [safe.booby_trapped_by, cyan.health])

	safe.reset_safe()
	cyan.reset_spy(Vector3(-8.5, 0.1, -0.8))
	safe.rig_booby_trap(2)
	cyan.is_sneaking_input = false
	cyan.state = SpyController.State.IDLE
	safe.interact(cyan)
	_assert_ok("Non-sneak rigged safe triggers booby damage",
		safe.booby_trapped_by == 0 and cyan.health < 100.0,
		"booby=%d hp=%.1f" % [safe.booby_trapped_by, cyan.health])

	# 5. All 6 Gadgets distinct activation
	var all_gadgets_ok: bool = true
	var rc_spawned: bool = false
	for gid: int in range(6):
		cyan.reset_spy(Vector3(-4.0, 0.1, 4.0))
		cyan.gadget_system.reset_cooldown()
		cyan.gadget_system.set_gadget_by_id(gid)
		var fired: bool = cyan.gadget_system.activate(cyan)
		if not fired:
			all_gadgets_ok = false
		if gid == 4 and cyan.bounce_suit_timer <= 0.0:
			all_gadgets_ok = false
		if gid == 5:
			rc_spawned = cyan.get_parent().get_node_or_null("RCDecoyBot") != null
	_assert_ok("All 6 gadgets activate (incl. Bounce Suit timer & RC Decoy Bot)",
		all_gadgets_ok and rc_spawned,
		"all_ok=%s rc=%s" % [str(all_gadgets_ok), str(rc_spawned)])

	# 6. DisguiseSystem toggles all 3 3D disguises
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.TINY_TUX)
	var tux_ok: bool = cyan.visual_builder.tiny_tux_node.visible and not cyan.visual_builder.bellhop_luggage_node.visible and not cyan.visual_builder.lamp_disguise_node.visible
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.OVERLOADED_BELLHOP)
	var bell_ok: bool = not cyan.visual_builder.tiny_tux_node.visible and cyan.visual_builder.bellhop_luggage_node.visible and not cyan.visual_builder.lamp_disguise_node.visible
	cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.LAMP_STEALTH)
	var lamp_ok: bool = not cyan.visual_builder.tiny_tux_node.visible and not cyan.visual_builder.bellhop_luggage_node.visible and cyan.visual_builder.lamp_disguise_node.visible
	_assert_ok("DisguiseSystem toggles Tiny Tux, Bellhop, and Lamp 3D visuals",
		tux_ok and bell_ok and lamp_ok,
		"tux=%s bell=%s lamp=%s" % [str(tux_ok), str(bell_ok), str(lamp_ok)])

	# 7. Boss Phase 2 Overdrive & Defeat
	var phase2_fired: Array[bool] = [false]
	var defeated_fired: Array[bool] = [false]
	boss.boss_phase_changed.connect(func(p: int) -> void:
		if p == 2:
			phase2_fired[0] = true
	)
	boss.boss_defeated.connect(func(_pos: Vector3) -> void:
		defeated_fired[0] = true
	)
	boss.set_boss_enabled(true)
	boss.take_overload_hit(130.0) # 240 -> 110 (Phase 2)
	boss.take_overload_hit(120.0) # 110 -> 0 (Defeated)
	_assert_ok("General Clockwork Phase 2 overdrive & defeat signals",
		phase2_fired[0] and defeated_fired[0] and not boss.active_boss,
		"p2=%s def=%s active=%s" % [str(phase2_fired[0]), str(defeated_fired[0]), str(boss.active_boss)])

	# 8. Full Save & Restore round-trip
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
	_assert_ok("save_game() + restore_progress() full state round-trip",
		saved and restored and int(match_mgr.scores[1]) == 450 and int(match_mgr.scores[2]) == 300
		and is_equal_approx(cyan.health, 72.5) and cyan.has_intel_item("M") and cyan.carrying_master_case,
		"saved=%s rest=%s p1=%d hp=%.1f case=%s" % [str(saved), str(restored), int(match_mgr.scores[1]), cyan.health, str(cyan.carrying_master_case)])

	# 9. HorizonTogetherMatrix real InputMap joypad remapping
	together.assign_gamepad_slots(2, 5)
	var p1_dev_before: int = together.get_action_joypad_device("p1_up")
	var p2_dev_before: int = together.get_action_joypad_device("p2_up")
	together.swap_input_slots()
	var p1_dev_after: int = together.get_action_joypad_device("p1_up")
	var p2_dev_after: int = together.get_action_joypad_device("p2_up")
	_assert_ok("HorizonTogetherMatrix InputMap joypad remapping & swap",
		p1_dev_before == 2 and p2_dev_before == 5 and p1_dev_after == 5 and p2_dev_after == 2,
		"before=(%d,%d) after=(%d,%d)" % [p1_dev_before, p2_dev_before, p1_dev_after, p2_dev_after])

	# 10. HorizonInspector 9-step audit & Zero-Primitive mesh metrics
	var report: Dictionary = inspector.run_automated_slice_verification()
	var sm: Dictionary = report.get("scene_metrics", {})
	var passed_9: int = int(report.get("playable_slice_passed", 0))
	var prims: int = int(sm.get("primitive_meshes", -1))
	var arr_meshes: int = int(sm.get("array_or_glb_meshes", 0))
	var sh_mats: int = int(sm.get("custom_shaders", 0))
	var canon_sh: int = int(sm.get("canonical_shaders_on_disk", 0))
	print("METRICS: slice=%d/9 | prim_meshes=%d | array_meshes=%d | shader_mats=%d | canonical_shaders=%d/5" % [
		passed_9, prims, arr_meshes, sh_mats, canon_sh
	])
	_assert_ok("HorizonInspector 9/9 slice pass", passed_9 == 9, "passed=%d" % passed_9)
	_assert_ok("Zero PrimitiveMesh nodes remain", prims == 0, "primitive_meshes=%d" % prims)
	_assert_ok("Procedural ArrayMesh count > 30", arr_meshes > 30, "array_or_glb_meshes=%d" % arr_meshes)
	_assert_ok("Active ShaderMaterial count > 5", sh_mats > 5, "custom_shaders=%d" % sh_mats)
	_assert_ok("Canonical HORIZON shaders 5/5 on disk", canon_sh == 5, "canonical=%d" % canon_sh)

	print("=== VERIFICATION SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
