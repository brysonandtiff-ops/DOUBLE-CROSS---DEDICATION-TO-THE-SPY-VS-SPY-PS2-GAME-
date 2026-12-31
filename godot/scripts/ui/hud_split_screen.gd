extends Control
class_name HUDSplitScreen

@export var player_id: int = 1
@onready var card_panel: PanelContainer = $TopLeftCard
@onready var portrait: SpyPortraitWidget = $TopLeftCard/Pad/HBox/Portrait
@onready var name_label: Label = $TopLeftCard/Pad/HBox/StatsCol/HeaderRow/AgentName
@onready var timer_pill: Label = $TopLeftCard/Pad/HBox/StatsCol/HeaderRow/TimerLabel
@onready var score_label: Label = $TopLeftCard/Pad/HBox/StatsCol/HeaderRow/ScoreLabel
@onready var hp_bar: SegmentedHPBar = $TopLeftCard/Pad/HBox/StatsCol/SegmentedHP
@onready var heist_slots: HeistSlotsWidget = $TopLeftCard/Pad/HBox/StatsCol/HeistSlots
@onready var alert_toast: PanelContainer = $AlertToast
@onready var alert_label: Label = $AlertToast/AlertLabel
@onready var gadget_dock: GadgetDockWidget = $GadgetDock
@onready var radar: MinimapRadar = $RadarWidget
@onready var gadget_wheel: RadialGadgetWheel = $RadialGadgetWheel
@onready var touch_overlay: TouchControlsOverlay = $TouchOverlay

var _alert_time: float = 0.0
var _last_hp: float = 100.0
var _streak_pill: PanelContainer
var _streak_label: Label
var _prompt_pill: PanelContainer
var _prompt_label: Label
var _hint_pill: PanelContainer
var _hint_label: Label
var _using_gamepad: bool = false
var _accent: Color = Color("#2CE6FF")

func _ready() -> void:
	_accent = Color("#2CE6FF") if player_id == 1 else Color("#FF2FA6")

	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.09, 0.15, 0.88)
	box.border_color = _accent
	box.border_width_left = 4
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 2
	box.set_corner_radius_all(7)
	card_panel.add_theme_stylebox_override("panel", box)

	var toast_box: StyleBoxFlat = StyleBoxFlat.new()
	toast_box.bg_color = Color(0.14, 0.09, 0.06, 0.94)
	toast_box.border_color = Color("#FF9F1C")
	toast_box.set_border_width_all(2)
	toast_box.set_corner_radius_all(6)
	alert_toast.add_theme_stylebox_override("panel", toast_box)
	alert_label.add_theme_color_override("font_color", Color("#FF9F1C"))

	_build_dynamic_pills()

	portrait.player_id = player_id
	portrait.accent_color = _accent
	hp_bar.accent_color = _accent
	gadget_dock.player_id = player_id
	gadget_dock.accent_color = _accent
	radar.accent_color = _accent
	gadget_wheel.accent_color = _accent

	set_coop_display_name(GameSession.selected_mode == 1)
	name_label.add_theme_color_override("font_color", _accent)
	score_label.add_theme_color_override("font_color", Color("#FFD080"))
	timer_pill.add_theme_color_override("font_color", Color("#E6F0FF"))

	touch_overlay.visible = DisplayServer.is_touchscreen_available()
	alert_toast.visible = false
	set_score(0)
	set_timer(300.0)

func set_coop_display_name(is_coop: bool) -> void:
	if is_coop:
		name_label.text = "P1 VEX (CYAN)" if player_id == 1 else "P2 ZARA (MAGENTA)"
	else:
		name_label.text = "AGENT CYAN" if player_id == 1 else "MAGENTA RIVAL"

func set_control_hint_mode(using_gamepad: bool) -> void:
	_using_gamepad = using_gamepad
	if _hint_label == null:
		return
	if using_gamepad:
		_hint_label.text = "PAD: Stick Move • A Jump • RB Dash • X Gadget • B Trap • Y Use • LB Outfit • Start Pause"
	elif player_id == 1:
		_hint_label.text = "P1: WASD Move • Space Jump • X Dash • Shift Sneak • F Use • E Gadget • C Wheel • Q Outfit"
	else:
		_hint_label.text = "P2: Arrows Move • Enter Jump • ; Dash • Ctrl/' Sneak • . Use • / Gadget • M Wheel • , Outfit"

func _build_dynamic_pills() -> void:
	# Combo Streak Pill (top-right below radar)
	_streak_pill = PanelContainer.new()
	_streak_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_streak_pill.offset_left = -126.0
	_streak_pill.offset_top = 158.0
	_streak_pill.offset_right = -12.0
	_streak_pill.offset_bottom = 184.0
	var ssb: StyleBoxFlat = StyleBoxFlat.new()
	ssb.bg_color = Color(0.12, 0.08, 0.16, 0.92)
	ssb.border_color = _accent
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(6)
	_streak_pill.add_theme_stylebox_override("panel", ssb)
	_streak_label = Label.new()
	_streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_streak_label.add_theme_font_size_override("font_size", 11)
	_streak_label.add_theme_color_override("font_color", Color("#FFD080"))
	_streak_pill.add_child(_streak_label)
	_streak_pill.visible = false
	add_child(_streak_pill)

	# Contextual Interaction Prompt Pill (above gadget dock)
	_prompt_pill = PanelContainer.new()
	_prompt_pill.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_pill.offset_left = 40.0
	_prompt_pill.offset_right = -40.0
	_prompt_pill.offset_top = -124.0
	_prompt_pill.offset_bottom = -96.0
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb: StyleBoxFlat = StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	psb.border_color = Color("#2BFF88")
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(6)
	_prompt_pill.add_theme_stylebox_override("panel", psb)
	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 11)
	_prompt_label.add_theme_color_override("font_color", Color("#2BFF88"))
	_prompt_pill.add_child(_prompt_label)
	_prompt_pill.visible = false
	add_child(_prompt_pill)

	# Persistent Subtle Control Hint Strip along bottom of each player's viewport
	_hint_pill = PanelContainer.new()
	_hint_pill.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_pill.offset_left = 10.0
	_hint_pill.offset_right = -10.0
	_hint_pill.offset_top = -32.0
	_hint_pill.offset_bottom = -8.0
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = Color(0.04, 0.06, 0.12, 0.80)
	hsb.border_color = Color(_accent.r, _accent.g, _accent.b, 0.45)
	hsb.set_border_width_all(1)
	hsb.set_corner_radius_all(5)
	_hint_pill.add_theme_stylebox_override("panel", hsb)
	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 10)
	_hint_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98, 0.90))
	_hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hint_pill.add_child(_hint_label)
	add_child(_hint_pill)
	set_control_hint_mode(false)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_touch_ui"):
		touch_overlay.visible = not touch_overlay.visible
	if _alert_time > 0.0:
		_alert_time -= delta
		alert_toast.modulate.a = 0.72 + 0.28 * absf(sin(_alert_time * 11.0))
		if _alert_time <= 0.0:
			alert_toast.visible = false

func sync_live_spy_state(spy: SpyController) -> void:
	if spy == null:
		return
	portrait.expression_id = int(spy.expression_rig.current_expression)
	var cloaked: bool = spy.hidden_in_wardrobe or spy.disguise_system.is_radar_cloaked()
	portrait.is_cloaked = cloaked
	gadget_dock.stealth_hidden = cloaked
	gadget_dock.gadget_id = spy.gadget_system.get_equipped_id()
	gadget_dock.cooldown_ratio = spy.gadget_system.get_cooldown_ratio()
	gadget_dock.dash_cooldown_ratio = spy.get_dash_cooldown_ratio()
	gadget_dock.speed_boost_active = (spy.speed_boost_timer > 0.0)
	gadget_dock.shield_active = spy.gadget_system.shield_active

	var prompt_txt: String = spy.get_nearby_prompt()
	if _prompt_pill != null:
		_prompt_pill.visible = (prompt_txt != "")
		_prompt_label.text = prompt_txt

func set_streak(mult: int) -> void:
	if _streak_pill == null:
		return
	_streak_pill.visible = (mult >= 2)
	if mult >= 2:
		_streak_label.text = "🔥 STREAK x%d" % mult

func set_health(val: float) -> void:
	if val < _last_hp:
		portrait.trigger_hit_flash()
	_last_hp = val
	hp_bar.set_hp(val)

func set_score(val: int) -> void:
	score_label.text = "%04d PTS" % val

func set_gadget(g_name: String, wheel_idx: int = -1) -> void:
	gadget_dock.gadget_name = g_name
	if wheel_idx >= 0:
		gadget_dock.gadget_id = wheel_idx
		gadget_wheel.flash_wheel(wheel_idx)

func set_disguise(d_name: String) -> void:
	gadget_dock.outfit_name = d_name

func set_inventory(items: Array[String], has_case: bool) -> void:
	heist_slots.update_slots(items, has_case)

func set_shared_slots_state(items: Array[String], has_case: bool, is_coop: bool, boss_blocking: bool) -> void:
	heist_slots.coop_shared_mode = is_coop
	heist_slots.boss_blocks_extract = boss_blocking
	heist_slots.update_slots(items, has_case)

func set_timer(seconds_left: float) -> void:
	timer_pill.text = "⏱ %02d:%02d" % [int(seconds_left) / 60, int(seconds_left) % 60]
	if seconds_left <= 60.0:
		timer_pill.add_theme_color_override("font_color", Color("#FF9F1C"))
	else:
		timer_pill.add_theme_color_override("font_color", Color("#E6F0FF"))

func show_trap_alert(msg: String = "TRAP ALERT!") -> void:
	alert_label.text = "  ▲  " + msg + "  "
	alert_toast.visible = true
	_alert_time = 2.2
	alert_toast.scale = Vector2(0.9, 0.9)
	var tw: Tween = create_tween()
	tw.tween_property(alert_toast, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
