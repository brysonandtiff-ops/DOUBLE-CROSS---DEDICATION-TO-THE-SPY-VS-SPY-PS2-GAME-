extends SceneTree
## Native input routing regression. Connection lists and input events are scripted.
## Run on an isolated copy with godot --headless --script res://tests/run_prank_input.gd

var passed := 0
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("[PASS] ", label)
	else:
		failed += 1
		print("[FAIL] ", label)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event.duplicate() as InputEvent)
	Input.flush_buffered_events()

func _exclusive(action: String, player: int) -> bool:
	return Input.is_action_pressed("p1_" + action) == (player == 1) \
		and Input.is_action_pressed("p2_" + action) == (player == 2)

func _button(device: int, player: int, button: JoyButton = JOY_BUTTON_DPAD_UP) -> bool:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = true
	_send(event)
	var ok := _exclusive("prank", player)
	event.pressed = false
	_send(event)
	return ok and _exclusive("prank", 0)

func _key(key: Key, player: int) -> bool:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	_send(event)
	var ok := _exclusive("prank", player)
	event.pressed = false
	_send(event)
	return ok and _exclusive("prank", 0)

func _stick(device: int, player: int) -> bool:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = 1.0
	_send(event)
	var ok := _exclusive("right", player)
	event.axis_value = 0.0
	_send(event)
	return ok and _exclusive("right", 0)

func _run() -> void:
	var matrix := HorizonTogetherMatrix.new()
	root.add_child(matrix)
	matrix.connected_pads.assign([2, 5])
	matrix._recompute_matrix()
	_check(_key(KEY_G, 1) and _key(KEY_P, 2), "G and P remain independent")
	_check(_button(2, 1) and _button(5, 2) and _button(7, 0), "D-pad up isolated by device")
	_check(_stick(2, 1) and _stick(5, 2), "Movement isolated")
	matrix.swap_input_slots()
	_check(_button(2, 2) and _button(5, 1), "Swapped controls")
	var held := InputEventJoypadButton.new()
	held.device = 2
	held.button_index = JOY_BUTTON_DPAD_UP
	held.pressed = true
	_send(held)
	matrix.connected_pads.assign([5])
	matrix._recompute_matrix()
	_check(_exclusive("prank", 0), "Held button clears when controller disconnects")
	_check(_button(5, 1) and _stick(5, 1) and _key(KEY_P, 2), "P1 pad retained on P2 disconnect")
	matrix.connected_pads.assign([8, 5])
	matrix._recompute_matrix()
	_check(_button(8, 2) and _button(5, 1), "P2 rejoins with a new ID and reversed enumeration")
	matrix.connected_pads.assign([8])
	matrix._recompute_matrix()
	_check(_button(8, 2) and _stick(8, 2) and _key(KEY_G, 1), "P2 pad retained on P1 disconnect")
	matrix.swap_input_slots()
	_check(_button(8, 1) and _stick(8, 1) and _key(KEY_P, 2), "Hybrid swap with one pad")
	matrix.assign_gamepad_slots(3, 6)
	var custom := InputEventJoypadButton.new()
	custom.device = 3
	custom.button_index = JOY_BUTTON_DPAD_LEFT
	InputMap.action_add_event("p1_prank", custom)
	matrix.configure_pair_b_hybrid_input(6, true)
	_check(_button(6, 2) and _button(6, 0, JOY_BUTTON_DPAD_LEFT), "No wildcard on keyboard slot")
	matrix.assign_gamepad_slots(9, 6)
	_check(_button(9, 1, JOY_BUTTON_DPAD_LEFT) and _button(9, 1), "Both inherited bindings restored")
	matrix.configure_pair_b_hybrid_input(9, false)
	_check(_button(9, 1) and _button(9, 1, JOY_BUTTON_DPAD_LEFT), "Pad on P1, keyboard on P2")
	matrix.connected_pads.clear()
	matrix._recompute_matrix()
	_check(_key(KEY_G, 1) and _key(KEY_P, 2), "Keyboard fallback after both pads disconnect")
	matrix.connected_pads.assign([6])
	matrix._recompute_matrix()
	_check(_button(6, 1) and _button(6, 1, JOY_BUTTON_DPAD_LEFT), "First pad rejoin retains custom input")
	matrix.connected_pads.assign([6, 9])
	matrix._recompute_matrix()
	_check(_button(6, 1) and _button(9, 2), "Both pads back in play")
	matrix.set_solo_mode(true)
	_check(_stick(6, 1) and _stick(9, 0), "Solo keeps first pad and isolates the AI")
	matrix.connected_pads.assign([9])
	matrix._recompute_matrix()
	_check(_stick(9, 1), "Solo uses remaining pad when P1 disconnects")
	matrix.set_solo_mode(false)
	_check(_stick(9, 2) and _key(KEY_G, 1), "Return to mixed mode restores surviving P2 pad")
	matrix.set_solo_mode(true)
	matrix.swap_input_slots()
	_check(_stick(9, 1) and _button(9, 1), "One pad controls P1 in solo, including after swap request")
	matrix.connected_pads.clear()
	matrix._recompute_matrix()
	_check(_stick(9, 0) and _key(KEY_G, 1), "Solo keyboard fallback without pads")
	matrix.connected_pads.assign([7])
	matrix._recompute_matrix()
	_check(_stick(7, 1) and _button(7, 1, JOY_BUTTON_DPAD_LEFT), "Solo rejoin retains custom binding")
	matrix.set_solo_mode(false)
	_check(_stick(7, 2) and _key(KEY_G, 1), "Hybrid preference survives solo hot-plugs")
	matrix.connected_pads.assign([7, 9])
	matrix._recompute_matrix()
	matrix.set_solo_mode(true)
	matrix.set_solo_mode(false)
	_check(_stick(7, 2) and _stick(9, 1), "Two-player ownership restored after solo")
	matrix.configure_pair_b_hybrid_input(9, false)
	matrix.free()
	_check(_button(7, 2) and _key(KEY_P, 2), "Bindings survive scene removal")
	print("SCRIPTED INPUT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
