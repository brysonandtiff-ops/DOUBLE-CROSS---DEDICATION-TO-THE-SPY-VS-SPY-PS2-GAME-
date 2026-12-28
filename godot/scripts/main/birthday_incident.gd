extends Node3D
## One hotel room-service call per spy per round. The other spy can always answer.
## State advances only on a fresh action from the correct side or a timeout.
const Trolley = preload("res://scripts/world/birthday_trolley.gd")
enum Beat { READY, BIRTHDAY, DENIAL, SHY, TWINS, BILL }
const WINDOW := 4.8
const PARTY := Color("#FFD080")

var beat := Beat.READY
var caller := 0
var remaining := 0.0
var _spent := [false, false]
var _spies: Array[SpyController] = []
var _buttons: Array[Button] = []
var _carts: Array[Node3D] = []
var _manager: MatchManager
var _split: SplitScreenManager
var _guard: RobotGuardAI
var _radio: StoryCommUI
var _fx: JuiceManager
var _hotel := false
var _previous_layout := -1
var _countdown := -1
var _last_line := ""
var _requests := 0
var _age := 0.0
var _quip_played := false
var verdict := ""

func bind(hotel: Node) -> void:
	_manager = hotel.match_manager
	_split = hotel.split_manager
	_guard = hotel.guard
	_radio = hotel.story_comm
	_fx = hotel.juice
	_spies.assign([hotel.cyan_spy, hotel.magenta_spy])
	for hud: HUDSplitScreen in [hotel.p1_hud, hotel.p2_hud]:
		var btn := Button.new()
		btn.name = "BirthdayCall"
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 15)
		var col := Color("#2CE6FF") if hud.player_id == 1 else Color("#FF2FA6")
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#0C1324ed")
		style.border_color = col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		for kind: String in ["normal", "hover", "pressed"]:
			btn.add_theme_stylebox_override(kind, style)
		btn.add_theme_color_override("font_hover_color", col)
		btn.pressed.connect(_request.bind(hud.player_id))
		hud.add_child(btn)
		btn.hide()
		_buttons.append(btn)

func reset(in_hotel: bool) -> void:
	_hotel = in_hotel
	_spent = [false, false]
	verdict = ""
	_clear_event()
	_layout()
	_refresh()

func _clear_event() -> void:
	for cart: Node3D in _carts:
		cart.queue_free()
	_carts.clear()
	if not _last_line.is_empty():
		_radio.dismiss_banter(_last_line)
	_last_line = ""
	_requests = 0
	beat = Beat.READY
	caller = 0
	remaining = 0.0

func _available() -> bool:
	return _hotel and _manager.match_mode != MatchManager.MatchMode.SINGLE_PLAYER \
		and _manager.state == MatchManager.MatchState.PLAYING \
		and _split.current_mode != SplitScreenManager.LayoutMode.SINGLE_PLAYER

func _layout() -> void:
	_previous_layout = _split.current_mode
	var stacked := _previous_layout == SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL
	_radio.position_banter(stacked)
	for btn: Button in _buttons:
		btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if stacked else Control.PRESET_CENTER_BOTTOM)
		btn.offset_left = -308.0 if stacked else 4.0
		btn.offset_right = -12.0 if stacked else 300.0
		btn.offset_top = -109.0 if stacked else -186.0
		btn.offset_bottom = btn.offset_top + (46.0 if stacked else 36.0)

func prompt(pid: int) -> String:
	if not _available() or pid not in [1, 2]:
		return ""
	match beat:
		Beat.READY:
			return "" if _spent[pid - 1] else "Fake their birthday"
		Beat.BIRTHDAY:
			return "It's not my birthday!" if pid != caller else ""
		Beat.DENIAL:
			return "They're just shy." if pid == caller else ""
		Beat.SHY:
			return "We're twins." if pid != caller else ""
	return ""

func _refresh() -> void:
	_countdown = ceili(remaining)
	for pid: int in [1, 2]:
		var btn := _buttons[pid - 1]
		var caption := prompt(pid)
		btn.visible = not caption.is_empty()
		if btn.visible:
			var clock := "   %ds" % _countdown if beat != Beat.READY else ""
			btn.text = "[%s / ↑]  %s%s" % ["G" if pid == 1 else "P", caption, clock]

func _request(pid: int) -> void:
	if not get_tree().paused and not prompt(pid).is_empty():
		_requests |= 1 << (pid - 1)

func _say(who: String, line: String, col: Color = PARTY) -> void:
	_last_line = line
	_radio.show_banter(who, col, line, true)

func _deliver(pid: int, mic: bool) -> void:
	var cart := Trolley.new()
	cart.name = "BirthdayTrolley%d" % pid
	if _carts.is_empty():
		cart.build()
	else:
		cart.share_geometry(_carts[0])
	add_child(cart)
	cart.microphone.visible = mic
	cart.set_meta("guest", pid)
	cart.global_position = _spies[pid - 1].global_position + Vector3(0, 0, -5.4)
	_carts.append(cart)

func _party(pid: int) -> void:
	var spy := _spies[pid - 1]
	if spy.hidden_in_wardrobe:
		return
	_fx.spawn_confetti(spy.global_position, spy.accent_color)
	_fx.spawn_shockwave(spy.global_position, PARTY, 2.0)

func _advance(next: Beat, seconds: float) -> void:
	beat = next
	remaining = seconds
	_age = 0.0
	_quip_played = false
	_refresh()

func _answer(pid: int) -> void:
	var spy := _spies[pid - 1]
	var who := "CYAN" if pid == 1 else "MAGENTA"
	if spy.hidden_in_wardrobe or spy.stun_timer > 0.0:
		return
	match beat:
		Beat.READY:
			var target := _spies[2 - pid]
			if target.hidden_in_wardrobe:
				return
			caller = pid
			_spent[pid - 1] = true
			verdict = "%s ordered the cake. Security got the address." % who
			_deliver(3 - pid, false)
			_say("ROOM SERVICE", "A little birdie says it's %s's birthday." % ("Magenta" if pid == 1 else "Cyan"))
			_guard.summon_to_alarm(target.global_position)
			_fx.play_sfx("tick")
			_party(3 - pid)
			_advance(Beat.BIRTHDAY, WINDOW)
		Beat.BIRTHDAY:
			_say(who, "It's not my bloody birthday!", spy.accent_color)
			_advance(Beat.DENIAL, WINDOW)
		Beat.DENIAL:
			_say(who, "They're just shy. Get the microphone.", spy.accent_color)
			_carts[0].get_node("Microphone").show()
			_fx.play_sfx("boing")
			_advance(Beat.SHY, WINDOW)
		Beat.SHY:
			_say(who, "We're twins.", spy.accent_color)
			verdict = "%s ordered one cake. %s made it two. Both deny knowing each other." % [("MAGENTA" if pid == 1 else "CYAN"), who]
			_advance(Beat.TWINS, 4.0)

func _payoff() -> void:
	_quip_played = true
	match beat:
		Beat.BIRTHDAY:
			_say("WAITER", "They want it kept quiet. EVERYONE, FACE %s!" % ("MAGENTA" if caller == 1 else "CYAN"))
		Beat.DENIAL:
			_say("WAITER", "Oh, sorry. I'll tell the other eleven.")
		Beat.SHY:
			_say("WAITER", "Testing, testing. Can all 412 rooms hear me?")
		Beat.TWINS:
			_deliver(caller, true)
			_party(1)
			_party(2)
			_fx.play_sfx("bumper")
			if _manager.match_mode == MatchManager.MatchMode.LOCAL_COOP:
				_guard.apply_trap_stun(3.5)
				_say("SECURITY", "Hold my taser. I'm doing the harmonies.")
			else:
				var prankster := _spies[caller - 1]
				if not prankster.hidden_in_wardrobe:
					_guard.summon_to_alarm(prankster.global_position)
				_say("WAITER", "Lock the bloody doors. We've got twins.")

func _process(delta: float) -> void:
	if _previous_layout != _split.current_mode:
		_layout()
		_refresh()
	if not _available():
		if beat != Beat.READY:
			_clear_event()
		_requests = 0
		return
	for pid: int in [1, 2]:
		if Input.is_action_just_pressed("p%d_prank" % pid):
			_request(pid)
	var actions := _requests
	_requests = 0
	if actions == 3:
		_say("WAITER", "Two anonymous calls. From the same table. Try again.")
	elif actions != 0:
		_answer(1 if actions == 1 else 2)
	if beat == Beat.READY:
		return
	_age += delta
	remaining -= delta
	if remaining > 0.0 and _countdown != ceili(remaining):
		_refresh()
	for cart: Node3D in _carts:
		var pid: int = cart.get_meta("guest")
		var spy := _spies[pid - 1]
		cart.visible = not spy.hidden_in_wardrobe
		if cart.visible:
			var dest := spy.global_position + Vector3(1.45 if pid == 1 else -1.45, 0.0, 0.72)
			dest.y = 2.82 if spy.global_position.y > 2.7 and spy.global_position.z < -4.0 else 0.0
			dest.x = clampf(dest.x, -11.1, 11.1)
			dest.z = clampf(dest.z, -8.2, 8.2)
			if cart.global_position.distance_to(dest) > 10.0:
				# Follow the guest through a secret passage without crossing the whole lobby.
				cart.global_position = dest
			else:
				cart.global_position = cart.global_position.move_toward(dest, delta * 9.6)
	if not _quip_played and _age >= 1.65:
		_payoff()
	if remaining <= 0.0:
		if beat == Beat.BILL:
			_clear_event()
			_refresh()
			return
		var end := "We've split the bill. Both halves went to Mum."
		if beat != Beat.TWINS:
			end = "No worries. We'll wait outside the lift." if beat != Beat.DENIAL else "Righto. Cancelling the marching band."
		_say("ROOM SERVICE", end)
		_advance(Beat.BILL, 2.8)
