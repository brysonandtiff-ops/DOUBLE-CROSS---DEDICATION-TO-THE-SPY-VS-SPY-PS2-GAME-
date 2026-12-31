extends CanvasLayer
class_name StoryCommUI
## Mission Briefing / Epilogue Cutscene Card + Live Mid-Match Spy Radio Banter Pill.
## Automatically bypasses blocking pauses under headless/automation flags so CI & recorder runs stay hands-free.

signal sequence_finished()

var _briefing_panel: PanelContainer
var _title_lbl: Label
var _pips_lbl: Label
var _speaker_chip: PanelContainer
var _speaker_lbl: Label
var _body_lbl: Label
var _next_btn: Button
var _skip_btn: Button

var _banter_panel: PanelContainer
var _banter_speaker: Label
var _banter_text: Label
var _banter_timer: float = 0.0
var _banter_cooldown: float = 0.0

var _beats: Array = []
var _beat_idx: int = 0
var _active_callback: Callable = Callable()
var _sequence_active: bool = false

var _input_guard_timer: float = 0.0

func _ready() -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_briefing_panel()
	_build_banter_pill()
	_briefing_panel.visible = false
	_banter_panel.visible = false

func _build_briefing_panel() -> void:
	_briefing_panel = PanelContainer.new()
	_briefing_panel.set_anchors_preset(Control.PRESET_CENTER)
	_briefing_panel.offset_left = -360.0
	_briefing_panel.offset_top = -135.0
	_briefing_panel.offset_right = 360.0
	_briefing_panel.offset_bottom = 135.0
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.96)
	sb.border_color = Color("#2CE6FF")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	_briefing_panel.add_theme_stylebox_override("panel", sb)
	add_child(_briefing_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_briefing_panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_color_override("font_color", Color("#FF9F1C"))
	_title_lbl.add_theme_font_size_override("font_size", 16)
	top_row.add_child(_title_lbl)

	_pips_lbl = Label.new()
	_pips_lbl.add_theme_color_override("font_color", Color("#2CE6FF"))
	top_row.add_child(_pips_lbl)

	_speaker_chip = PanelContainer.new()
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	csb.bg_color = Color(0.09, 0.14, 0.24, 0.95)
	csb.border_color = Color("#2CE6FF")
	csb.border_width_left = 4
	csb.set_corner_radius_all(5)
	_speaker_chip.add_theme_stylebox_override("panel", csb)
	vbox.add_child(_speaker_chip)

	var smargin: MarginContainer = MarginContainer.new()
	smargin.add_theme_constant_override("margin_left", 12)
	smargin.add_theme_constant_override("margin_right", 12)
	smargin.add_theme_constant_override("margin_top", 9)
	smargin.add_theme_constant_override("margin_bottom", 9)
	_speaker_chip.add_child(smargin)

	var svbox: VBoxContainer = VBoxContainer.new()
	svbox.add_theme_constant_override("separation", 5)
	smargin.add_child(svbox)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 13)
	svbox.add_child(_speaker_lbl)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(0, 68)
	_body_lbl.add_theme_color_override("font_color", Color("#EEF4FF"))
	svbox.add_child(_body_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	var hint_lbl: Label = Label.new()
	hint_lbl.text = "P1 or P2: [Space / Enter / F / . / A] Next   •   [Esc] Skip"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.92, 0.88))
	btn_row.add_child(hint_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "SKIP"
	_skip_btn.custom_minimum_size = Vector2(88, 36)
	_skip_btn.pressed.connect(close_sequence)
	btn_row.add_child(_skip_btn)

	_next_btn = Button.new()
	_next_btn.text = "NEXT ▶"
	_next_btn.custom_minimum_size = Vector2(130, 36)
	_next_btn.pressed.connect(advance_beat)
	btn_row.add_child(_next_btn)

func _build_banter_pill() -> void:
	_banter_panel = PanelContainer.new()
	_banter_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_banter_panel.offset_left = 220.0
	_banter_panel.offset_right = -220.0
	_banter_panel.offset_top = -152.0
	_banter_panel.offset_bottom = -120.0
	_banter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb: StyleBoxFlat = StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	bsb.border_color = Color("#FFD080")
	bsb.border_width_left = 4
	bsb.set_corner_radius_all(6)
	_banter_panel.add_theme_stylebox_override("panel", bsb)
	add_child(_banter_panel)

	var bm: MarginContainer = MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 10)
	bm.add_theme_constant_override("margin_right", 10)
	bm.add_theme_constant_override("margin_top", 4)
	bm.add_theme_constant_override("margin_bottom", 4)
	_banter_panel.add_child(bm)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	bm.add_child(hb)

	_banter_speaker = Label.new()
	_banter_speaker.add_theme_font_size_override("font_size", 11)
	hb.add_child(_banter_speaker)

	_banter_text = Label.new()
	_banter_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banter_text.add_theme_font_size_override("font_size", 11)
	_banter_text.add_theme_color_override("font_color", Color("#E8F0FF"))
	_banter_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hb.add_child(_banter_text)

func _is_automated_run() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	return ("--sire-record" in args) or ("--horizon-test" in args) or ("--screenshots" in args) or ("--v15-proof-capture" in args) or ("--v16-proof-capture" in args)

func show_sequence(title: String, beats: Array, on_complete: Callable = Callable(), chapter_idx: int = 0) -> void:
	if beats.is_empty():
		if on_complete.is_valid():
			on_complete.call()
		sequence_finished.emit()
		return
	if _is_automated_run():
		_title_lbl.text = title
		_render_beat(beats[0])
		if on_complete.is_valid():
			on_complete.call()
		sequence_finished.emit()
		return
	_title_lbl.text = title
	var pips: String = ""
	for i: int in range(5):
		pips += "◆ " if i == chapter_idx else ("◇ " if i > chapter_idx else "● ")
	_pips_lbl.text = pips.strip_edges()
	_beats = beats
	_beat_idx = 0
	_active_callback = on_complete
	_sequence_active = true
	_input_guard_timer = 0.45
	_briefing_panel.visible = true
	_render_beat(_beats[0])
	get_tree().paused = true
	_next_btn.grab_focus()

func _render_beat(beat: Dictionary) -> void:
	var sp: String = String(beat.get("speaker", "Q-BYTE"))
	var ac: Color = Color(String(beat.get("accent", "#FFD080")))
	var txt: String = String(beat.get("text", ""))
	_speaker_lbl.text = sp
	_speaker_lbl.add_theme_color_override("font_color", ac)
	_body_lbl.text = txt
	var csb: StyleBoxFlat = _speaker_chip.get_theme_stylebox("panel") as StyleBoxFlat
	if csb != null:
		csb.border_color = ac
	_next_btn.text = "DEPLOY! ▶" if _beat_idx >= _beats.size() - 1 else "NEXT ▶"

func advance_beat() -> void:
	if not _sequence_active:
		return
	_input_guard_timer = 0.22
	_beat_idx += 1
	if _beat_idx >= _beats.size():
		close_sequence()
		return
	_render_beat(_beats[_beat_idx])

func close_sequence() -> void:
	_sequence_active = false
	_input_guard_timer = 0.0
	_briefing_panel.visible = false
	get_tree().paused = false
	var cb: Callable = _active_callback
	_active_callback = Callable()
	if cb.is_valid():
		cb.call()
	sequence_finished.emit()

func show_banter(speaker: String, accent: Color, line: String, force: bool = false) -> void:
	if _banter_panel == null or line == "":
		return
	if not force and _banter_cooldown > 0.0:
		return
	_banter_speaker.text = "[%s]" % speaker
	_banter_speaker.add_theme_color_override("font_color", accent)
	_banter_text.text = line
	var bsb: StyleBoxFlat = _banter_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if bsb != null:
		bsb.border_color = accent
	_banter_panel.visible = true
	_banter_timer = 3.5
	_banter_cooldown = 2.4

func _process(delta: float) -> void:
	if _input_guard_timer > 0.0:
		_input_guard_timer = maxf(0.0, _input_guard_timer - delta)
	elif _sequence_active:
		if Input.is_action_just_pressed("pause_match"):
			close_sequence()
		elif Input.is_action_just_pressed("p1_jump") \
				or Input.is_action_just_pressed("p2_jump") \
				or Input.is_action_just_pressed("p1_interact") \
				or Input.is_action_just_pressed("p2_interact"):
			advance_beat()
	if _banter_cooldown > 0.0:
		_banter_cooldown = maxf(0.0, _banter_cooldown - delta)
	if _banter_timer > 0.0:
		_banter_timer -= delta
		if _banter_timer <= 0.0 and _banter_panel != null:
			_banter_panel.visible = false
