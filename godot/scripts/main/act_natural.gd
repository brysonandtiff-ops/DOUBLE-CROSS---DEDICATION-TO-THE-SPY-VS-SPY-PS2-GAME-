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
var switched := false
var _resolved_spy := 0
var _click_time := -1.0
var _switch_queued := false
var _dark: Array[StandardMaterial3D] = []
var _tails: Array[Polygon2D] = []
var _heads: Array[HUDSplitScreen] = []
var _initial_markers := [false, false]
var _masked := false
var _reply_left := 0.0
var _face_font := FontVariation.new()
var _logo := VBoxContainer.new()
var _subtitle := Label.new()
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
	_face_font.base_font = ThemeDB.fallback_font
	_face_font.variation_embolden = 1.1
	_face_font.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.16, 1.0), Vector2.ZERO)
	_brand()
	for spy: SpyController in _spies:
		var off := spy.visual_builder._table.duplicate() as StandardMaterial3D
		off.albedo_color = Color("#3D3469")
		_dark.append(off)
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
		bubble.border_color = Color("#100D21")
		bubble.set_border_width_all(4)
		bubble.set_corner_radius_all(42)
		bubble.shadow_color = colour.darkened(0.32)
		bubble.shadow_size = 4
		bubble.shadow_offset = Vector2(2, 4)
		quote.add_theme_stylebox_override("normal", bubble)
		quote.add_theme_color_override("font_color", Color("#11152B"))
		quote.add_theme_font_override("font", _face_font)
		quote.add_theme_constant_override("line_spacing", -6)
		quote.add_theme_constant_override("outline_size", 1)
		quote.add_theme_color_override("font_outline_color", Color("#11152B"))
		quote.add_theme_font_size_override("font_size", 29)
		var fin := Polygon2D.new()
		fin.color = Color("#100D21")
		fin.show_behind_parent = true
		var side := 1.0 if hud.player_id == 1 else -1.0
		fin.scale.x = side
		fin.polygon = PackedVector2Array([Vector2(-32, -6), Vector2(43, 33), Vector2(17, -10)])
		quote.add_child(fin)
		var inside := Polygon2D.new()
		inside.color = bubble.bg_color
		inside.polygon = PackedVector2Array([Vector2(-22, -9), Vector2(31, 22), Vector2(13, -9)])
		fin.add_child(inside)
		_heads.append(hud)
		_tails.append(fin)
		quote.hide()
		hud.add_child(quote)
		_quotes.append(quote)
		_alerts.append(hud.alert_toast)
		hud.touch_overlay.visibility_changed.connect(_on_touch_change.bind(hud.player_id - 1))

func _brand() -> void:
	# Keep the mode readable between the two compact inventory cards.
	_logo.name = "HotelTitle"
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_logo.offset_left = -180
	_logo.offset_right = 180
	_logo.offset_top = 2
	_logo.add_theme_constant_override("separation", -7)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	_logo.add_child(row)
	for i: int in 2:
		var word := Label.new()
		word.text = "DOUBLE" if i == 0 else "CROSS"
		word.add_theme_font_override("font", _face_font)
		word.add_theme_font_size_override("font_size", 41)
		word.add_theme_color_override("font_color", Color("#28FFF9") if i == 0 else Color("#FF2487"))
		word.add_theme_color_override("font_outline_color", Color("#0A0A22"))
		word.add_theme_constant_override("outline_size", 10)
		row.add_child(word)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_constant_override("outline_size", 6)
	_subtitle.add_theme_color_override("font_outline_color", Color("#0A0A22"))
	_subtitle.add_theme_font_size_override("font_size", 17)
	_logo.add_child(_subtitle)
	_logo.hide()
	_hotel.overlay_ui.add_child(_logo)

func _layout() -> void:
	_mode = _split.current_mode
	var stacked := _mode == SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL
	for btn: Button in _buttons:
		btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if stacked else Control.PRESET_CENTER_BOTTOM)
		btn.offset_left = -596 if stacked else -298
		btn.offset_right = -324 if stacked else -26
		btn.offset_top = -109 if stacked else -186
		btn.offset_bottom = btn.offset_top + (46 if stacked else 36)
	for i: int in 2:
		var q := _quotes[i]
		q.set_anchors_preset(Control.PRESET_CENTER_TOP)
		q.offset_left = -157 if stacked else (-305 if i == 0 else 97)
		q.offset_right = q.offset_left + (314 if stacked else 208)
		q.offset_top = 34 if stacked else 140
		q.offset_bottom = q.offset_top + (46 if stacked else 91)
		q.add_theme_font_size_override("font_size", 20 if stacked else 27)
		_tails[i].position = Vector2(162 if i == 0 else 44, 89)
		_tails[i].visible = not stacked
	_mask(false)
	if actor:
		_mask(true)
		_dialogue()

func _mask(on: bool) -> void:
	# The compact HUD keeps the radar, inventory, clock and controls live.
	var compact := on and _mode == SplitScreenManager.LayoutMode.SPLIT_VERTICAL
	if compact == _masked:
		return
	_masked = compact
	_logo.visible = compact
	_hotel.overlay_ui.top_pill.visible = not compact
	_subtitle.text = "HOTEL HAVOC    /    " + _hotel.overlay_ui._mode_text
	for i: int in 2:
		var hud := _heads[i]
		hud.card_panel.scale = Vector2.ONE * (0.76 if compact else 1.0)
		hud.card_panel.position.x = 178.0 if compact and i == 1 else 12.0
		hud.radar.position.x = hud.size.x - (301 if compact and i == 0 else 104)
		hud.radar.pivot_offset = Vector2(hud.radar.size.x, 0)
		hud.radar.scale = Vector2.ONE * (0.77 if compact else 1.0)
		_place_actions(i)
		var marker := _spies[i].visual_builder.marker_chevron
		if compact:
			_initial_markers[i] = marker.visible
			marker.hide()
			_spies[i].visual_builder.objective_arrow.scale = Vector3.ONE * 0.52
		else:
			marker.visible = _initial_markers[i]
			_spies[i].visual_builder.objective_arrow.scale = Vector3.ONE

func _on_touch_change(i: int) -> void:
	if _masked and is_inside_tree() and _heads[i].is_inside_tree():
		_place_actions(i)

func _place_actions(i: int) -> void:
	var hud := _heads[i]
	var low := _masked and not hud.touch_overlay.visible
	hud.gadget_dock.position.y = hud.size.y - (64 if low else 112)
	hud._prompt_pill.position.y = hud.size.y - (97 if low else 148)
	var stacked := _mode == SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL
	for b: Button in [_buttons[i], hud.get_node("BirthdayCall")]:
		b.offset_top = -138 if low else (-109 if stacked else -186)
		b.offset_bottom = b.offset_top + (46 if stacked else 36)

func _dialogue() -> void:
	var lines := ["Sis, act\nnatural.", "Brys, I’m\na lamp."] if actor == 2 else ["I’m a\nfloor lamp.", "Brys, why\nthe legs?"]
	if switched:
		lines[2 - actor] = "Finally.\nSilence."
		lines[actor - 1] = "I’M ON\nBATTERIES!"
	for i: int in 2:
		_quotes[i].text = lines[i].replace("\n", " ") if _mode == SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL else lines[i]

func _perform(pid: int, role: int, t: float) -> void:
	var spy := _spies[pid - 1]
	spy.animator.set_lamp_beat(role, t)
	var rig := spy.visual_builder
	if role in [1, 2] and spy.global_position.z >= 4.0 and spy.velocity.length_squared() < 0.7:
		# Only the rig turns. Movement, aim and collision stay under player control.
		var yaw := (PI - 0.42) if pid == 2 else (-PI + 0.42)
		rig.rotation.y = wrapf(yaw - spy.rotation.y, -PI, PI)
	else:
		rig.rotation.y = 0.0

func _switch() -> void:
	switched = true
	_click_time = elapsed
	_dialogue()
	_spies[actor - 1].visual_builder.lamp_shade.material_override = _dark[actor - 1]
	_hotel.juice.play_sfx("tick")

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
	if actor:
		_spies[actor - 1].visual_builder.lamp_shade.material_override = null
	_mask(false)
	_switch_queued = false
	switched = false
	_click_time = -1.0
	_resolved_spy = 0
	_reply_left = 0.0
	actor = 0
	elapsed = 0.0
	_feedback = 0.0
	_requests = 0
	_split.lamp_closeup = false
	for spy: SpyController in _spies:
		spy.visual_builder.rotation.y = 0.0
		spy.animator.set_lamp_beat(0, 0.0)
	for q: Label in _quotes:
		q.hide()

func _refresh() -> void:
	var available: bool = _available() and _hotel.birthday.beat == 0
	var turn_mask := int(available) | (int(spent[0]) << 1) | (int(spent[1]) << 2)
	var can_switch := actor != 0 and not switched and elapsed >= 0.8 and elapsed <= 2.40
	var display := Vector3i(turn_mask | (int(can_switch) << 3), actor, ceili((HOLD - elapsed) * 10))
	if display == _last_display:
		return
	_last_display = display
	for i: int in 2:
		var b := _buttons[i]
		b.visible = available and (can_switch or i + 1 == actor or (actor == 0 and not spent[i]))
		if actor == i + 1:
			b.text = "Stand still    %.1f s" % (ceilf(maxf(0.0, HOLD - elapsed) * 10) / 10.0)
		elif can_switch:
			b.text = "[%s / ↓]   Switch %s off" % ["Z" if i == 0 else "O", "her" if i == 0 else "him"]
		elif b.visible:
			b.text = "[%s / ↓]   Be a lamp" % ("Z" if i == 0 else "O")

func _request(pid: int) -> void:
	if not _available() or get_tree().paused or _hotel.birthday.beat != 0:
		return
	if actor != 0 and pid != actor and not switched and elapsed >= 0.8 and elapsed <= 2.40:
		_switch_queued = true
	elif actor == 0 and not spent[pid - 1]:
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
	_mask(true)
	_dialogue()
	_quotes[2 - pid].visible = not _alerts[2 - pid].visible
	_hotel.juice.play_sfx("tick")

func _resolve(success: bool) -> void:
	var was_switched := switched
	# Keep a late punchline legible without extending the guard distraction.
	var reply := maxf(0.0, 1.63 - (elapsed - _click_time)) if success and switched else 0.0
	var pid := actor
	_restore_outfit()
	_clear()
	_resolved_spy = pid
	_reply_left = reply
	_reply()
	if success:
		result = "fooled"
		_hotel.guard.distract(DIVERSION)
		_line = "Control, the lamp told me to get stuffed.  •  4s" if was_switched else "I watered the plant. It said ‘Thanks, mate.’  •  4s"
		_hotel.juice.play_sfx("boing")
	else:
		result = "spotted"
		_hotel.guard.summon_to_alarm(_start)
		_line = "Control, the lamp’s pulled a hammy."
		_hotel.juice.play_sfx("alert")
	_feedback = 3.2
	_hotel.story_comm.show_banter("SECURITY", Color("#FFD080"), _line, true)

func _reply() -> void:
	var id := _resolved_spy - 1
	var q := _quotes[id]
	q.visible = _reply_left > 0.0 and not _alerts[id].visible
	if q.visible:
		q.text = "I’M ON BATTERIES!" if _mode == SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL else "I’M ON\nBATTERIES!"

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
		if _resolved_spy:
			_reply_left -= delta
			_reply()
			_perform(_resolved_spy, 3 if result == "fooled" else 4, 3.2 - _feedback)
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
		if _switch_queued:
			_switch_queued = false
			_switch()
		elapsed += delta
		if spy.hidden_in_wardrobe or _spies[2 - actor].hidden_in_wardrobe:
			_cancel()
		elif not _eligible(spy) or not spy.disguise_system.is_radar_cloaked() or spy.global_position.distance_to(_start) > 0.20:
			_resolve(false)
		elif elapsed >= HOLD:
			_resolve(true)
		else:
			_perform(actor, 2, elapsed)
			_perform(3 - actor, 1, elapsed)
			var dark := switched and elapsed - _click_time < 0.32
			if switched and not dark and spy.visual_builder.lamp_shade.material_override != null:
				spy.visual_builder.lamp_shade.material_override = null
				_hotel.juice.play_sfx("boing")
			# Each player's trap warning takes priority over their dialogue.
			_quotes[2 - actor].visible = not _alerts[2 - actor].visible
			_quotes[actor - 1].visible = elapsed >= 0.78 and not dark and not _alerts[actor - 1].visible
	_refresh()
