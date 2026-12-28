extends Node
## A one-button lamp bluff. Only the spy wearing the shade has to freeze.
## Guard movement and the other player's controls continue throughout.
const HOLD := 3.0
const DIVERSION := 4.0
const COLOURS := [Color("#2CE6FF"), Color("#FF4BAE")]
const LAMP := DisguiseSystem.DisguiseKind.LAMP_STEALTH
var actor := 0
var elapsed := 0.0
var spent := [false, false]
var result := ""
var _lobby := false
var _feedback := 0.0
var _start := Vector3.ZERO
var _line := ""
var _spies: Array[SpyController] = []
var _buttons: Array[Button] = []
var _quotes: Array[Label] = []
var _alerts: Array[PanelContainer] = []
var _hotel: Node
var _split: SplitScreenManager
var _mode := -1
var _requests := 0
var _last_display := Vector3i(-1, -1, -1)
var _outfit := DisguiseSystem.DisguiseKind.NONE

func bind(hotel: Node) -> void:
	_hotel = hotel
	_split = hotel.split_manager
	_spies.assign([hotel.cyan_spy, hotel.magenta_spy])
	for hud: HUDSplitScreen in [hotel.p1_hud, hotel.p2_hud]:
		var btn := Button.new()
		btn.name = "ActNatural"
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 16)
		var colour: Color = COLOURS[hud.player_id - 1]
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#0A1628ed")
		style.border_color = colour
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		for s: String in ["normal", "hover", "pressed"]:
			btn.add_theme_stylebox_override(s, style)
		btn.add_theme_color_override("font_color", colour)
		btn.pressed.connect(_request.bind(hud.player_id))
		btn.hide()
		hud.add_child(btn)
		_buttons.append(btn)
		var quote := Label.new()
		quote.name = "LampLine"
		quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quote.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var bubble := StyleBoxFlat.new()
		bubble.bg_color = Color("#FFFAF0")
		bubble.border_color = colour
		bubble.set_border_width_all(3)
		bubble.set_corner_radius_all(22)
		bubble.corner_radius_bottom_left = 2
		bubble.shadow_size = 4
		bubble.shadow_offset = Vector2(2, 4)
		quote.add_theme_stylebox_override("normal", bubble)
		quote.add_theme_color_override("font_color", Color("#11152B"))
		quote.add_theme_font_size_override("font_size", 23)
		quote.hide()
		hud.add_child(quote)
		_quotes.append(quote)
		_alerts.append(hud.alert_toast)

func _layout() -> void:
	_mode = _split.current_mode
	var stacked := _mode == SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL
	for btn: Button in _buttons:
		btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if stacked else Control.PRESET_CENTER_BOTTOM)
		btn.offset_left = -596 if stacked else -298
		btn.offset_right = -324 if stacked else -26
		btn.offset_top = -109 if stacked else -186
		btn.offset_bottom = btn.offset_top + (46 if stacked else 36)
	for q: Label in _quotes:
		q.set_anchors_preset(Control.PRESET_CENTER_TOP)
		q.offset_left = -165
		q.offset_right = 165
		q.offset_top = 36 if stacked else 128
		q.offset_bottom = q.offset_top + 44

func _available() -> bool:
	return _lobby and _hotel.match_manager.match_mode != MatchManager.MatchMode.SINGLE_PLAYER \
		and _hotel.match_manager.state == MatchManager.MatchState.PLAYING \
		and _split.current_mode != SplitScreenManager.LayoutMode.SINGLE_PLAYER

func reset(lobby: bool) -> void:
	_cancel()
	_lobby = lobby
	_split.hotel_framing = lobby
	spent = [false, false]
	result = ""
	_layout()
	_refresh()

func _clear() -> void:
	if not _line.is_empty():
		_hotel.story_comm.dismiss_banter(_line)
		_line = ""
	actor = 0
	elapsed = 0.0
	_feedback = 0.0
	_requests = 0
	_split.lamp_closeup = false
	for spy: SpyController in _spies:
		spy.visual_builder.rotation.y = 0.0
	for q: Label in _quotes:
		q.hide()

func _refresh() -> void:
	var available: bool = _available() and _hotel.birthday.beat == 0
	var turn_mask := int(available) | (int(spent[0]) << 1) | (int(spent[1]) << 2)
	var display := Vector3i(turn_mask, actor, ceili((HOLD - elapsed) * 10)) * 32
	if display == _last_display:
		return
	_last_display = display
	for i: int in 2:
		var b := _buttons[i]
		b.visible = available and (i + 1 == actor or (actor == 0 and not spent[i]))
		if actor == i + 1:
			b.text = "Stand still    %.1f s" % (ceilf(maxf(0.0, HOLD - elapsed) * 10) / 10.0)
		elif b.visible:
			b.text = "[%s / ↓]   Be a lamp" % ("Z" if i == 0 else "O")

func _request(pid: int) -> void:
	if _available() and not get_tree().paused and not spent[pid - 1] and actor == 0 and _hotel.birthday.beat == 0:
		_requests |= 1 << (pid - 1)

func _eligible(spy: SpyController) -> bool:
	return not spy.hidden_in_wardrobe and spy.stun_timer <= 0.0 and spy.dash_timer <= 0.0 and spy.is_on_floor()

func _start_bluff(pid: int) -> void:
	var spy := _spies[pid - 1]
	if not _eligible(spy) or _spies[2 - pid].hidden_in_wardrobe:
		return
	_clear()
	actor = pid
	result = ""
	spent[pid - 1] = true
	_start = spy.global_position
	_outfit = spy.disguise_system.current_disguise
	_split.lamp_closeup = true
	spy.disguise_system.set_disguise(LAMP)
	_quotes[2 - pid].text = "Sis, act natural." if pid == 2 else "Brys, act natural."
	_quotes[pid - 1].text = "Brys, I’m a lamp." if pid == 2 else "Sis, I’m a lamp."
	_quotes[2 - pid].visible = not _alerts[2 - pid].visible
	# The handler can stay on the move. A stationary actor plays to their camera.
	if spy.global_position.z >= 4.0:
		spy.visual_builder.rotation.y = wrapf((PI - 0.48 if pid == 2 else -PI + 0.48) - spy.rotation.y, -PI, PI)
	_hotel.juice.play_sfx("tick")

func _resolve(success: bool) -> void:
	_restore_outfit()
	_clear()
	if success:
		result = "fooled"
		_hotel.guard.distract(DIVERSION)
		_line = "Mum, the lamp’s breathing again.  •  Guard busy for 4s"
		_hotel.juice.play_sfx("boing")
	else:
		result = "spotted"
		_hotel.guard.summon_to_alarm(_start)
		_line = "Control, the lamp’s done a runner."
		_hotel.juice.play_sfx("alert")
	_feedback = 3.2
	_hotel.story_comm.show_banter("SECURITY", Color("#FFD080"), _line, true)

func _restore_outfit() -> void:
	if actor and _spies[actor - 1].disguise_system.is_radar_cloaked():
		_spies[actor - 1].disguise_system.set_disguise(_outfit)

func _cancel() -> void:
	if actor:
		# A wardrobe, cake delivery or layout switch interrupted the attempt.
		spent[actor - 1] = false
		_restore_outfit()
	_clear()

func _process(delta: float) -> void:
	if _mode != _split.current_mode:
		_layout()
	if not _available() or _hotel.birthday.beat != 0:
		if actor or _feedback > 0.0:
			_cancel()
		_requests = 0
		_refresh()
		return
	if _feedback > 0.0:
		_feedback -= delta
		if _feedback <= 0.0:
			_clear()
	for pid: int in [1, 2]:
		if Input.is_action_just_pressed("p%d_lamp" % pid):
			_request(pid)
	if _requests == 3:
		_line = "Two lamps? We only ordered one. Try again."
		_feedback = 3.2
		_hotel.story_comm.show_banter("SECURITY", Color("#FFD080"), _line, true)
	elif _requests != 0:
		_start_bluff(1 if _requests == 1 else 2)
	_requests = 0
	if actor != 0:
		var spy := _spies[actor - 1]
		elapsed += delta
		if spy.hidden_in_wardrobe or _spies[2 - actor].hidden_in_wardrobe:
			_cancel()
		elif not _eligible(spy) or not spy.disguise_system.is_radar_cloaked() or spy.global_position.distance_to(_start) > 0.20:
			_resolve(false)
		elif elapsed >= HOLD:
			_resolve(true)
		else:
			# Each player's trap warning takes priority over their dialogue.
			_quotes[2 - actor].visible = not _alerts[2 - actor].visible
			_quotes[actor - 1].visible = elapsed >= 0.78 and not _alerts[actor - 1].visible
	_refresh()
