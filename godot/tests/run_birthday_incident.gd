extends SceneTree
## End-to-end Hotel Havoc tests. Use a temporary HOME/XDG_DATA_HOME.
var passed := 0
var failed := 0
var hotel: Node
var b: Node
var mgr: Node
var spy1: Node
var spy2: Node

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("[PASS] " if ok else "[FAIL] ", label)

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func action(pid: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_G if pid == 1 else KEY_P
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(2)
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(2)

func layout_fits() -> bool:
	for hud: Control in [hotel.p1_hud, hotel.p2_hud]:
		var box: Rect2 = hud.get_parent().get_global_rect()
		var btn: Rect2 = hud.get_node("BirthdayCall").get_global_rect()
		var radio: Rect2 = hotel.story_comm._banter_panel.get_global_rect()
		if not box.has_area() or hud.get_global_rect() != box or not box.encloses(btn):
			return false
		for peer: Control in [hud.gadget_dock, hud.radar, hud._prompt_pill, hud.card_panel]:
			if not box.encloses(peer.get_global_rect()) or btn.intersects(peer.get_global_rect()) or radio.intersects(peer.get_global_rect()):
				return false
	return not hotel.p1_hud.get_global_rect().intersects(hotel.p2_hud.get_global_rect())

func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.selected_mode = 1
	hotel = load("res://scenes/main/hotel_slice_main.tscn").instantiate()
	root.add_child(hotel)
	current_scene = hotel
	await frames(6)
	b = hotel.birthday
	mgr = hotel.match_manager
	spy1 = hotel.cyan_spy
	spy2 = hotel.magenta_spy
	check(mgr.match_mode == 1 and not spy2.ai_controlled and b.prompt(2) != "", "Co-op boots with two human slots")
	check(layout_fits(), "Vertical HUD and prompt bounds")
	paused = true
	var clock: float = mgr.time_remaining
	await frames(6)
	check(is_equal_approx(clock, mgr.time_remaining), "External briefing pause preserves the match clock")
	paused = false
	hotel.split_manager.apply_layout(1)
	await frames(4)
	check(layout_fits(), "Horizontal HUD and prompt bounds")
	Input.action_press("p1_prank")
	Input.action_press("p2_prank")
	await frames(2)
	Input.action_release("p1_prank")
	Input.action_release("p2_prank")
	check(b.beat == 0 and b.prompt(1) != "" and b.prompt(2) != "", "Same-tick calls cancel without spending either call")
	await action(2)
	check(b.beat == 1 and b.caller == 2 and b.get_child_count() == 1 and b.prompt(2) == "", "P2 orders for P1")
	check(hotel.guard._summon_timer > 0.0 and hotel.guard._summon_pos.distance_to(spy1.global_position) < 0.2, "Guard responds to birthday address")
	check(not b.get_node("BirthdayTrolley1/Microphone").visible, "No microphone until escalation")
	await action(2)
	check(b.beat == 1, "Caller cannot answer for sibling")
	mgr.toggle_pause()
	var before: float = b.remaining
	await action(1)
	check(b.beat == 1 and is_equal_approx(before,b.remaining), "Pause freezes timer and blocks answer")
	mgr.toggle_pause()
	await frames(2)
	await action(1)
	check(b.beat == 2 and b.prompt(2) == "They're just shy.", "P1 denial opens P2 escalation")
	await action(2)
	check(b.beat == 3 and b.get_node("BirthdayTrolley1/Microphone").visible, "Caller reveals the microphone")
	await action(1)
	check(b.beat == 4 and b.get_child_count() == 1, "Twin counter has a comic delay")
	await frames(110)
	check(b.get_child_count() == 2 and b.get_node("BirthdayTrolley2/Microphone").visible, "Second trolley and microphone arrive")
	check(hotel.guard._stun_timer > 2.0, "Co-op harmonies distract the guard")
	check(mgr.scores[1] == 0 and mgr.scores[2] == 0 and spy1.carried_intel.is_empty() and spy2.carried_intel.is_empty(), "No free score or intel")
	check(hotel.save_game() and hotel.restore_progress(), "Existing save round-trip")
	await frames(325)
	check(b.beat == 0 and b.get_child_count() == 0 and b.prompt(2) == "" and b.prompt(1) != "", "Delivery cleans up and only caller has spent prank")
	mgr.finish_match()
	check(hotel.overlay_ui.center_sub.text.contains("MAGENTA ordered one cake") and b.prompt(1) == "", "Family court identifies the instigator and closes input")
	Input.action_press("ui_accept")
	await frames(2)
	Input.action_release("ui_accept")
	check(mgr.state == 0 and mgr.match_mode == 1 and not hotel.overlay_ui.center_card.visible, "Accept rematches co-op after a verdict")
	mgr.start_match(0)
	await frames(4)
	check(b.prompt(1) != "" and b.prompt(2) != "" and b.verdict == "", "Fresh rematch clears incident")
	var btn: Button = hotel.p1_hud.get_node("BirthdayCall")
	var click := InputEventMouseButton.new()
	click.position = btn.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	for down: bool in [true, false]:
		click.pressed = down
		root.push_input(click.duplicate(), true)
		await frames(2)
	check(b.beat == 1 and b.caller == 1, "P1 pointer hits the visible prank button")
	await action(2)
	await action(1)
	await action(2)
	await frames(110)
	check(b.beat == 4 and b.caller == 1 and hotel.guard._summon_timer > 3.0 and hotel.guard._summon_pos.distance_to(spy1.global_position) < 0.5, "Versus counter redirects security to original caller")
	hotel.load_stage(1, false)
	await frames(3)
	await action(2)
	check(b.get_child_count() == 0 and b.beat == 0 and b.prompt(1) == "" and b.verdict == "", "Stage change cancels event and removes prompts")
	hotel.load_stage(0, false)
	mgr.start_match(2)
	await action(2)
	check(b.beat == 0 and b.prompt(2) == "" and spy2.ai_controlled, "Solo AI mode cannot trigger event")
	mgr.start_match(1)
	spy1.hidden_in_wardrobe = true
	await action(2)
	check(b.beat == 0 and not b._spent[1], "Hidden target cannot be exposed")
	spy1.hidden_in_wardrobe = false
	await action(2)
	await frames(480)
	check(b.beat == 0 and b.get_child_count() == 0 and b.prompt(2) == "", "No response times out without blocking play")
	mgr.start_match(0)
	await action(1)
	hotel.split_manager.apply_layout(2)
	await frames(4)
	check(b.beat == 0 and b.get_child_count() == 0 and not btn.visible, "Single viewport drops pending delivery")
	var matrix = hotel.get_node("HorizonTogetherMatrix")
	matrix.connected_pads.assign([8])
	matrix._recompute_matrix()
	mgr.start_match(2)
	check(matrix.get_action_joypad_device("p1_prank") == 8 and spy2.ai_controlled, "Single pad belongs to human in solo")
	hotel.load_stage(2, false)
	check(hotel.restore_progress() and mgr.match_mode == 1 and not spy2.ai_controlled and hotel.env_builder.active_stage_id == 0 and b.prompt(1) != "" and matrix.get_action_joypad_device("p2_prank") == 8, "Restore from other stage restores hotel, co-op and input")
	gs.story_campaign_active = true
	mgr.start_match(2)
	mgr.finish_match()
	check(hotel.advance_to_next_chapter() and mgr.state == 0 and hotel.env_builder.active_stage_id == 1 and b.prompt(1) == "", "Story advance restarts clock and leaves the hotel")
	print("BIRTHDAY CHECKS ",passed," passed / ",failed," failed")
	quit(1 if failed else 0)
