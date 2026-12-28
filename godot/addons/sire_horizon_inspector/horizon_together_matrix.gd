extends Node
class_name HorizonTogetherMatrix
## KRAIT x HORIZON Together Mode 2P Controller Matrix & Hot-Plug Orchestrator
## Routes Pair A (Dual Bluetooth Xbox Wireless Controllers) and
## Pair B (Hybrid 1x Xbox Controller + 1x Keyboard/Mouse interchangeable on Slot 1 or Slot 2).

signal together_matrix_updated(matrix_mode: String, slot_1_device: String, slot_2_device: String)

const P1_ACTIONS: Array[String] = [
	"p1_up", "p1_down", "p1_left", "p1_right",
	"p1_jump", "p1_sneak", "p1_dash", "p1_gadget", "p1_cycle_gadget",
	"p1_plant_trap", "p1_interact", "p1_cycle_disguise", "p1_prank", "p1_lamp",
]

const P2_ACTIONS: Array[String] = [
	"p2_up", "p2_down", "p2_left", "p2_right",
	"p2_jump", "p2_sneak", "p2_dash", "p2_gadget", "p2_cycle_gadget",
	"p2_plant_trap", "p2_interact", "p2_cycle_disguise", "p2_prank", "p2_lamp",
]

var connected_pads: Array[int] = []
var slot_1_device: String = "KEYBOARD_MOUSE"
var slot_2_device: String = "KEYBOARD_P2_OR_AI"
var keyboard_slot: int = 1
var slot_1_pad_id: int = 0
var slot_2_pad_id: int = 1
var active_matrix_mode: String = "SOLO_OR_SHARED_KB"
var _solo_mode := false
var _two_player_slots := Vector2i(-1, -1)

# -1 means ANY joypad to InputMap. Keep the keyboard slot's live bindings
# here while it has no pad, including any custom button or axis remaps.
var _parked_pad_events: Dictionary = {}

func _exit_tree() -> void:
	# InputMap survives scene changes. Restore any temporarily removed bindings.
	for action_name: String in _parked_pad_events:
		if InputMap.has_action(action_name):
			for event: InputEvent in _parked_pad_events[action_name]:
				InputMap.action_add_event(action_name, event)
	_parked_pad_events.clear()

func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	connected_pads = Input.get_connected_joypads()
	_recompute_matrix()

func _on_joy_connection_changed(_device_id: int, _connected: bool) -> void:
	connected_pads = Input.get_connected_joypads()
	_recompute_matrix()

func set_solo_mode(enabled: bool) -> void:
	if enabled == _solo_mode:
		return
	_solo_mode = enabled
	if enabled:
		_two_player_slots = Vector2i(slot_1_pad_id, slot_2_pad_id)
		if active_matrix_mode == "SOLO_OR_SHARED_KB":
			_two_player_slots = Vector2i(-1, -1)
	else:
		# Restore the two-player preference before reconciling any hot-plugs.
		slot_1_pad_id = _two_player_slots.x
		slot_2_pad_id = _two_player_slots.y
	_recompute_matrix()

func _recompute_matrix() -> void:
	if _solo_mode:
		# The only human in solo is P1. If their pad drops, use a spare.
		if slot_1_pad_id not in connected_pads:
			slot_1_pad_id = -1 if connected_pads.is_empty() else connected_pads[0]
		slot_2_pad_id = -1
		_apply_device_mapping(slot_1_pad_id, slot_2_pad_id)
		slot_1_device = "KEYBOARD_MOUSE" if slot_1_pad_id < 0 else "XBOX_PAD_%d" % slot_1_pad_id
		slot_2_device = "AI"
		active_matrix_mode = "SOLO"
		together_matrix_updated.emit(active_matrix_mode, slot_1_device, slot_2_device)
		return
	# Preserve the surviving player's slot even if the OS reorders devices
	# or assigns a fresh device ID to the pad that just rejoined.
	var assigned := active_matrix_mode != "SOLO_OR_SHARED_KB"
	var keep_one := assigned and slot_1_pad_id in connected_pads
	var keep_two := assigned and slot_2_pad_id in connected_pads
	if connected_pads.size() >= 2:
		var available := connected_pads.duplicate()
		if keep_one:
			available.erase(slot_1_pad_id)
		if keep_two:
			available.erase(slot_2_pad_id)
		var first: int = slot_1_pad_id if keep_one else available.pop_front()
		var second: int = slot_2_pad_id if keep_two else available.pop_front()
		assign_gamepad_slots(first, second)
	elif connected_pads.size() == 1:
		var keyboard_first := keep_two or (not keep_one and keyboard_slot == 1)
		configure_pair_b_hybrid_input(connected_pads[0], keyboard_first)
	else:
		slot_1_pad_id = 0
		slot_2_pad_id = 1
		_apply_device_mapping(slot_1_pad_id, slot_2_pad_id)
		slot_1_device = "KEYBOARD_MOUSE"
		slot_2_device = "KEYBOARD_ARROWS_OR_AI"
		active_matrix_mode = "SOLO_OR_SHARED_KB"
		together_matrix_updated.emit(active_matrix_mode, slot_1_device, slot_2_device)

func assign_gamepad_slots(slot_1_pad: int, slot_2_pad: int) -> void:
	if slot_1_pad < 0 or slot_2_pad < 0 or slot_1_pad == slot_2_pad:
		return
	slot_1_pad_id = slot_1_pad
	slot_2_pad_id = slot_2_pad
	_apply_device_mapping(slot_1_pad_id, slot_2_pad_id)
	slot_1_device = "XBOX_PAD_%d" % slot_1_pad
	slot_2_device = "XBOX_PAD_%d" % slot_2_pad
	active_matrix_mode = "PAIR_A_DUAL_GAMEPAD"
	together_matrix_updated.emit(active_matrix_mode, slot_1_device, slot_2_device)

func configure_pair_b_hybrid_input(pad_id: int, keyboard_on_slot_1: bool) -> void:
	if pad_id < 0:
		return
	keyboard_slot = 1 if keyboard_on_slot_1 else 2
	if keyboard_on_slot_1:
		slot_1_pad_id = -1
		slot_2_pad_id = pad_id
		slot_1_device = "KEYBOARD_MOUSE"
		slot_2_device = "XBOX_PAD_%d" % pad_id
	else:
		slot_1_pad_id = pad_id
		slot_2_pad_id = -1
		slot_1_device = "XBOX_PAD_%d" % pad_id
		slot_2_device = "KEYBOARD_MOUSE"
	_apply_device_mapping(slot_1_pad_id, slot_2_pad_id)
	active_matrix_mode = "PAIR_B_HYBRID_INPUT"
	together_matrix_updated.emit(active_matrix_mode, slot_1_device, slot_2_device)

func swap_input_slots() -> void:
	if _solo_mode:
		return
	var tmp_dev: String = slot_1_device
	slot_1_device = slot_2_device
	slot_2_device = tmp_dev
	var tmp_pad: int = slot_1_pad_id
	slot_1_pad_id = slot_2_pad_id
	slot_2_pad_id = tmp_pad
	keyboard_slot = 2 if keyboard_slot == 1 else 1
	_apply_device_mapping(slot_1_pad_id, slot_2_pad_id)
	together_matrix_updated.emit(active_matrix_mode, slot_1_device, slot_2_device)

func _apply_device_mapping(p1_pad: int, p2_pad: int) -> void:
	_remap_action_group(P1_ACTIONS, p1_pad)
	_remap_action_group(P2_ACTIONS, p2_pad)

func _remap_action_group(actions: Array[String], target_device: int) -> void:
	for action_name: String in actions:
		if not InputMap.has_action(action_name):
			continue
		var pads: Array[InputEvent] = []
		var changed := false
		for ev: InputEvent in InputMap.action_get_events(action_name):
			if ev is InputEventJoypadMotion or ev is InputEventJoypadButton:
				pads.append(ev)
				if ev.device != target_device or target_device < 0:
					changed = true
		if pads.is_empty() and target_device >= 0 and _parked_pad_events.has(action_name):
			pads = _parked_pad_events[action_name]
		elif changed:
			for ev: InputEvent in pads:
				InputMap.action_erase_event(action_name, ev)
		else:
			continue
		if target_device < 0:
			_parked_pad_events[action_name] = pads
		else:
			_parked_pad_events.erase(action_name)
			for ev: InputEvent in pads:
				var mapped := ev.duplicate() as InputEvent
				mapped.device = target_device
				InputMap.action_add_event(action_name, mapped)

func get_action_joypad_device(action_name: String) -> int:
	if not InputMap.has_action(action_name):
		return -1
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadMotion or ev is InputEventJoypadButton:
			return ev.device
	return -1

func get_matrix_summary() -> String:
	return "%s | S1=%s | S2=%s | Pads=%d" % [active_matrix_mode, slot_1_device, slot_2_device, connected_pads.size()]
