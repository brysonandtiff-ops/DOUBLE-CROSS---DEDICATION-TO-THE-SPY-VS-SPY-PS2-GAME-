extends "res://tests/run_act_natural.gd"
## Real scene and InputMap, synthetic controllers. Use --fixed-fps 60.
func tap(code: Key) -> void:
	key(code, true)
	await frames(2)
	key(code, false)
	await frames(1)

func press_pad(device: int) -> void:
	pad(device, true)
	await frames(2)
	pad(device, false)
	await frames(1)

func controls_clear() -> bool:
	if not laid_out():
		return false
	for hud: HUDSplitScreen in [game.p1_hud, game.p2_hud]:
		var button: Button = hud.get_node("ActNatural")
		var line: Label = hud.get_node("LampLine")
		if not line.visible or button.get_global_rect().intersects(line.get_global_rect()):
			return false
		if line.size.x < line.get_minimum_size().x or line.size.y < line.get_minimum_size().y:
			return false
	return true

func run() -> void:
	root.get_node("GameSession").selected_mode = MatchManager.MatchMode.LOCAL_COOP
	game = load("res://scenes/main/hotel_slice_main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(15)
	bluff = game.bluff
	var mgr: MatchManager = game.match_manager
	var a: SpyController = game.cyan_spy
	var b: SpyController = game.magenta_spy
	var matrix: HorizonTogetherMatrix = game.get_node("HorizonTogetherMatrix")
	var shade: MeshInstance3D = b.visual_builder.lamp_shade
	var normal: Material = shade.get_active_material(0)
	var dock_y: float = game.p1_hud.gadget_dock.position.y
	await tap(KEY_O)
	await tap(KEY_Z)
	expect(bluff.actor == 2 and not bluff.switched and not bluff._buttons[0].visible, "No early switch")
	await frames(47)
	expect(bluff._buttons[0].visible and bluff._buttons[0].text.contains("Switch her off"), "P1 gets the switch prompt")
	expect(a.animator._beat == SpyAnimator.Beat.PARTNER and b.animator._beat == SpyAnimator.Beat.LAMP, "Separate reaction roles")
	expect(a.visual_builder.mouth_node.scale.y > 1.2 and b.visual_builder.mouth_node.scale.x > 1.05, "Partner shouts while the lamp grins")
	expect(controls_clear(), "Vertical controls and both dialogue bubbles fit")
	await tap(KEY_O)
	expect(not bluff.switched, "A lamp cannot switch itself off")
	mgr.toggle_pause()
	await tap(KEY_Z)
	mgr.toggle_pause()
	await frames(2)
	expect(not bluff.switched, "Paused input does not queue a switch")
	await tap(KEY_Z)
	expect(bluff.switched and shade.material_override != null and shade.get_active_material(0) != normal, "Z darkens Magenta's shade")
	expect(not bluff._buttons[0].visible and not bluff._quotes[1].visible and bluff._quotes[0].visible, "Brief silence before the punchline")
	var start: float = bluff._click_time
	mgr.toggle_pause()
	var paused_at: float = bluff.elapsed
	await frames(25)
	expect(bluff.elapsed == paused_at and shade.material_override != null, "Pause freezes the blackout")
	mgr.toggle_pause()
	await tap(KEY_Z)
	expect(bluff._click_time == start, "Double tap cannot extend the blackout")
	for i: int in 25:
		if shade.material_override == null:
			break
		await frames(1)
	var seconds: float = bluff.elapsed - start
	expect(seconds >= 0.32 and seconds < 0.34 and shade.get_active_material(0) == normal, "Original material returns just after 0.32 seconds")
	expect(bluff._quotes[1].visible and bluff._quotes[1].text.contains("BATTERIES"), "The lamp gets the last word")
	expect(controls_clear() and bluff.spent == [false, true], "Comeback fits and preserves Cyan's own turn")
	var before := a.position
	key(KEY_D, true)
	await frames(9)
	key(KEY_D, false)
	expect(a.position.distance_to(before) > 0.2 and bluff.actor == 2, "Partner can still run")
	await frames(120)
	expect(bluff.result == "fooled" and game.guard._stun_timer > 0.0 and b.animator._beat == SpyAnimator.Beat.FOOLED, "The switch preserves a successful distraction")
	expect(mgr.scores == {1:0,2:0} and bluff._buttons[0].visible and not bluff._buttons[1].visible, "No extra score or turn")
	expect(is_equal_approx(game.p1_hud.gadget_dock.position.y, dock_y) and game.p1_hud.card_panel.scale == Vector2.ONE, "Full HUD restored after success")

	mgr.start_match(MatchManager.MatchMode.VERSUS_SPLIT_SCREEN)
	game.split_manager.apply_layout(1)
	await frames(12)
	matrix.assign_gamepad_slots(2,5)
	await press_pad(2)
	await frames(54)
	expect(bluff.actor == 1 and bluff._buttons[1].visible and bluff._buttons[1].text.contains("Switch him off"), "Versus reverses the roles")
	expect(controls_clear(), "Stacked layout keeps the switch accessible")
	await press_pad(5)
	shade = a.visual_builder.lamp_shade
	expect(bluff.switched and shade.material_override != null and bluff.spent == [true,false], "P2 gamepad darkens Cyan's lamp without spending P2's attempt")
	await frames(21)
	expect(controls_clear() and bluff._quotes[0].text.contains("BATTERIES"), "Stacked comeback is readable")
	key(KEY_D, true)
	await frames(9)
	key(KEY_D, false)
	expect(bluff.result == "spotted" and a.animator._beat == SpyAnimator.Beat.SPOTTED and game.guard._summon_timer > 0.0, "Movement breaks the bluff after a switch")

	mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	await frames(12)
	await tap(KEY_Z)
	await frames(145)
	await tap(KEY_O)
	expect(bluff.elapsed > 2.4 and not bluff._buttons[1].visible and not bluff.switched, "Late switch cannot interrupt the last beat")
	mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	game.split_manager.apply_layout(0)
	await frames(12)
	await tap(KEY_Z)
	await frames(53)
	await tap(KEY_O)
	expect(bluff.switched and shade.material_override != null, "Blackout active before interruption")
	await tap(KEY_P)
	expect(bluff.actor == 0 and shade.material_override == null and bluff.spent == [false,false], "Birthday interruption removes blackout and refunds turn")
	mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	await frames(10)
	await tap(KEY_Z)
	await frames(53)
	await tap(KEY_O)
	expect(bluff.switched and shade.material_override != null, "Blackout active before restart")
	mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	await frames(7)
	expect(bluff.actor == 0 and not bluff.switched and shade.material_override == null and bluff._buttons[0].visible and bluff._buttons[1].visible, "Restart restores both buttons and clears blackout")
	expect(a.animator._beat == SpyAnimator.Beat.FREE and b.animator._beat == SpyAnimator.Beat.FREE, "Rematch clears scripted poses")
	await tap(KEY_O)
	await frames(64)
	var first_hud: HUDSplitScreen = game.p1_hud
	first_hud.touch_overlay.show()
	await frames(3)
	var touch_row: HBoxContainer = first_hud.touch_overlay.get_child(0)
	expect(not first_hud.gadget_dock.get_global_rect().intersects(touch_row.get_global_rect()), "Touch controls keep their space during a close-up")
	first_hud.touch_overlay.hide()
	await frames(3)
	expect(first_hud.gadget_dock.position.y > dock_y, "Turning touch off restores the compact dock")
	await frames(65)
	await tap(KEY_Z)
	expect(bluff.switched and bluff._click_time > 2.2, "Partner can switch late")
	await frames(47)
	expect(bluff.actor == 0 and bluff._quotes[1].visible and bluff._quotes[1].text.contains("BATTERIES"), "Late comeback remains readable after guard distraction starts")
	await frames(70)
	expect(not bluff._quotes[1].visible, "Late comeback expires")
	print("PULL SWITCH ", total - failures, " passed / ", failures, " failed")
	quit(1 if failures else 0)
