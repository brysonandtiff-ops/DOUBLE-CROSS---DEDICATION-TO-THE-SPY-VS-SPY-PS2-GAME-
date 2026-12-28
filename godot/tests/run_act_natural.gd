extends SceneTree
## Isolated 60 Hz regression. Inputs are simulated. No hardware certification.
var game: Node
var bluff: Node
var total := 0
var failures := 0

func _init() -> void:
	run.call_deferred()

func expect(ok: bool, what: String) -> void:
	total += 1
	if not ok:
		failures += 1
	print("[PASS] " if ok else "[FAIL] ", what)

func frames(n: int) -> void:
	for i: int in n:
		await process_frame

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func key(code: Key, down: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = code
	k.pressed = down
	send(k)

func pad(id: int, down: bool) -> void:
	var p := InputEventJoypadButton.new()
	p.device = id
	p.button_index = JOY_BUTTON_DPAD_DOWN
	p.pressed = down
	send(p)

func laid_out() -> bool:
	for hud: HUDSplitScreen in [game.p1_hud, game.p2_hud]:
		var rect: Rect2 = hud.get_global_rect()
		var button: Rect2 = hud.get_node("ActNatural").get_global_rect()
		var bubble: Rect2 = hud.get_node("LampLine").get_global_rect()
		if not rect.encloses(button) or not rect.encloses(bubble):
			return false
		for other: Control in [hud.card_panel, hud.gadget_dock, hud.radar, hud.get_node("BirthdayCall"), hud._prompt_pill]:
			if button.intersects(other.get_global_rect()) or bubble.intersects(other.get_global_rect()):
				return false
	return true

func run() -> void:
	root.get_node("GameSession").selected_mode = 1
	game = load("res://scenes/main/hotel_slice_main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(12)
	bluff = game.bluff
	var mgr: MatchManager = game.match_manager
	var spy1: SpyController = game.cyan_spy
	var spy2: SpyController = game.magenta_spy
	var matrix: HorizonTogetherMatrix = game.get_node("HorizonTogetherMatrix")
	expect(laid_out() and bluff._buttons[0].visible and bluff._buttons[1].visible, "Each spy has a separate lamp button")
	expect(game.env_builder._stage_dynamic_root.has_node("GalaArchitecture"), "Hotel lobby loads")
	key(KEY_3, true)
	await frames(2)
	key(KEY_3, false)
	expect(mgr.match_mode == MatchManager.MatchMode.VERSUS_SPLIT_SCREEN, "3 selects versus")
	key(KEY_2, true)
	await frames(2)
	key(KEY_2, false)
	expect(mgr.match_mode == MatchManager.MatchMode.LOCAL_COOP, "2 selects co-op")
	await frames(25)
	var camera: Camera3D = game.split_manager.p2_camera
	var initial_height := camera.global_position.y
	matrix.assign_gamepad_slots(2,5)
	pad(5, true)
	await frames(2)
	pad(5, false)
	expect(bluff.actor == 2 and not spy1.disguise_system.is_radar_cloaked(), "Only P2 becomes a lamp on pad 5")
	expect(spy2.visual_builder.lamp_shade.is_visible_in_tree() and spy2.visual_builder.face_mesh.is_visible_in_tree(), "Shade and face both shown")
	expect(bluff._quotes[0].visible and not bluff._quotes[1].visible, "The other spy speaks first")
	game.p1_hud.show_trap_alert()
	await frames(2)
	expect(not bluff._quotes[0].visible, "A trap warning takes priority over dialogue")
	game.p1_hud._alert_time = 0.01
	await frames(49)
	expect(bluff._quotes[0].visible, "Dialogue resumes when the warning clears")
	expect(bluff._quotes[1].visible and bluff._quotes[1].text.contains("lamp"), "Delayed reply")
	expect(game.split_manager.lamp_closeup and game.split_manager.p2_camera.fov < 64.0, "Camera moves in")
	expect(initial_height - camera.global_position.y > 2.0 and camera.global_position.distance_to(spy2.global_position) < 8.0, "The camera moves down and closer to Magenta")
	game.split_manager.apply_layout(1)
	await frames(4)
	expect(laid_out(), "Stacked layout keeps the buttons and lines clear")
	game.split_manager.apply_layout(0)
	await frames(4)
	expect(laid_out(), "Vertical layout restores both lanes")
	var t: float = bluff.elapsed
	mgr.toggle_pause()
	await frames(12)
	expect(is_equal_approx(t, bluff.elapsed), "Pausing freezes the bluff")
	mgr.toggle_pause()
	var before := spy1.position
	key(KEY_D, true)
	await frames(12)
	key(KEY_D, false)
	expect(spy1.position.distance_to(before) > 0.3 and bluff.actor == 2, "The partner is free to move")
	await frames(125)
	expect(bluff.result == "fooled" and game.guard._stun_timer > 3.3, "Hold still for three seconds to distract security for four")
	expect(not game.split_manager.lamp_closeup and not bluff._quotes[0].visible and not bluff._quotes[1].visible, "Cameras and dialogue return to gameplay")
	expect(not spy2.disguise_system.is_radar_cloaked(), "The temporary disguise ends after the distraction")
	expect(bluff.spent == [false,true] and mgr.scores == {1:0,2:0}, "No bonus loot and no second turn for the same spy")
	key(KEY_O, true)
	await frames(3)
	key(KEY_O, false)
	expect(bluff.actor == 0, "Keyboard cannot replay a spent pad action")
	mgr.start_match(0)
	await frames(12)
	key(KEY_Z, true)
	key(KEY_O, true)
	await frames(2)
	key(KEY_Z, false)
	key(KEY_O, false)
	expect(bluff.actor == 0 and bluff.spent == [false,false], "Simultaneous requests spend neither turn")
	expect(bluff._line.contains("Two lamps"), "Security calls out a tie")
	mgr.start_match(0)
	await frames(8)
	expect(bluff._line.is_empty() and bluff._feedback <= 0.0, "A rematch clears the tie")
	var address := spy1.global_position
	key(KEY_Z, true)
	await frames(2)
	key(KEY_Z, false)
	expect(bluff.actor == 1 and bluff._quotes[1].text.contains("Brys"), "Cyan can reverse the joke")
	key(KEY_D, true)
	await frames(12)
	key(KEY_D, false)
	expect(bluff.result == "spotted" and not spy1.disguise_system.is_radar_cloaked(), "Walking breaks cover and restores the costume")
	expect(game.guard._summon_timer > 3.7 and game.guard._summon_pos.distance_to(address) < 0.1, "Security checks where the spy started")
	mgr.start_match(1)
	await frames(10)
	var btn: Button = bluff._buttons[0]
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = btn.get_global_rect().get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click, true)
		await frames(2)
	expect(bluff.actor == 1, "Visible P1 button receives pointer input")
	game.load_stage(1,false)
	await frames(4)
	expect(not spy1.disguise_system.is_radar_cloaked() and not bluff._buttons[0].visible and not game.split_manager.hotel_framing, "Leaving the hotel cancels the bluff and resets camera")
	expect(not game.env_builder._stage_dynamic_root.has_node("GalaArchitecture"), "No hotel scenery in Underlab")
	game.load_stage(0,false)
	mgr.start_match(2)
	await frames(10)
	key(KEY_Z,true)
	await frames(2)
	key(KEY_Z,false)
	expect(bluff.actor == 0 and not bluff._buttons[0].visible, "Solo and AI are excluded")
	mgr.start_match(0)
	await frames(10)
	matrix.assign_gamepad_slots(2,5)
	matrix.swap_input_slots()
	pad(5,true)
	await frames(2)
	pad(5,false)
	expect(bluff.actor == 1, "Controller swaps also swap lamp controls")
	mgr.start_match(1)
	await frames(8)
	key(KEY_Z,true)
	await frames(3)
	key(KEY_Z,false)
	expect(bluff.actor == 1, "P1 starts before room service")
	key(KEY_P,true)
	await frames(3)
	key(KEY_P,false)
	key(KEY_Z,true)
	await frames(3)
	key(KEY_Z,false)
	expect(not bluff.spent[0] and not spy1.disguise_system.is_radar_cloaked(), "Interrupted bluff refunds the turn and restores the outfit")
	expect(game.birthday.beat == 1 and bluff.actor == 0 and not bluff._buttons[0].visible, "Cake delivery has dialogue priority")
	mgr.start_match(1)
	await frames(10)
	expect(bluff.actor == 0 and bluff.spent == [false,false] and bluff._buttons[0].visible, "Restart restores both turns")
	key(KEY_O, true)
	await frames(3)
	key(KEY_O, false)
	expect(bluff.actor == 2 and bluff.spent[1], "Magenta begins a bluff before hiding")
	var wardrobe: HideWardrobe = game.get_node("HeistFixtures/WardrobeEast")
	wardrobe.interact(spy2)
	await frames(3)
	expect(spy2.hidden_in_wardrobe and bluff.actor == 0 and not bluff.spent[1] and not spy2.disguise_system.is_radar_cloaked(), "Wardrobe entry cancels the bluff and refunds Magenta")
	wardrobe.eject_occupant(false)
	mgr.start_match(1)
	await frames(10)
	spy1.reset_spy(Vector3(0.45,0.08,3))
	key(KEY_W,true)
	var walked := false
	for i: int in 140:
		await physics_frame
		if spy1.global_position.y >= 2.75 and spy1.global_position.z < -3.89:
			walked = true
			break
	key(KEY_W,false)
	expect(walked, "Walk up the corrected lobby ramp to the balcony")
	print("ACT NATURAL ", total - failures, " passed / ", failures, " failed")
	quit(1 if failures else 0)
