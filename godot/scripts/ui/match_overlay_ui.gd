extends CanvasLayer
class_name MatchOverlayUI

signal resume_requested()
signal next_chapter_requested()
signal rematch_requested()
signal replay_campaign_requested()
signal menu_requested()
signal help_toggled(visible_flag: bool)

@onready var top_pill: PanelContainer = $TopHeaderPill
@onready var top_banner: Label = $TopHeaderPill/Pad/BannerLabel
@onready var help_drawer: PanelContainer = $HelpDrawer
@onready var boss_box: PanelContainer = $BossCard
@onready var boss_title: Label = $BossCard/Pad/VBox/BossTitle
@onready var boss_bar: SegmentedHPBar = $BossCard/Pad/VBox/BossSegmentedHP
@onready var center_card: PanelContainer = $CenterCard
@onready var center_title: Label = $CenterCard/Pad/VBox/CenterTitle
@onready var center_sub: Label = $CenterCard/Pad/VBox/CenterSubtitle

var _stage_text: String = "CH 01: HOTEL HAVOC"
var _mode_text: String = "2P CO-OP"
var _mood_text: String = "GOLDEN GALA"
var _boss_name: String = "GENERAL CLOCKWORK"

var _obj_panel: PanelContainer
var _obj_label: Label
var _btn_row: HBoxContainer
var _btn_primary: Button
var _btn_secondary: Button
var _btn_tertiary: Button
var _card_mode: String = "NONE" # NONE, PAUSE, VICTORY, FINALE
var _victory_guard: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var pill_sb: StyleBoxFlat = StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	pill_sb.border_color = Color("#2CE6FF")
	pill_sb.border_width_bottom = 2
	pill_sb.set_corner_radius_all(8)
	top_pill.add_theme_stylebox_override("panel", pill_sb)

	_build_objective_pill()

	var help_sb: StyleBoxFlat = StyleBoxFlat.new()
	help_sb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	help_sb.border_color = Color("#2CE6FF")
	help_sb.set_border_width_all(2)
	help_sb.set_corner_radius_all(8)
	help_drawer.add_theme_stylebox_override("panel", help_sb)
	help_drawer.visible = false

	var boss_sb: StyleBoxFlat = StyleBoxFlat.new()
	boss_sb.bg_color = Color(0.12, 0.07, 0.06, 0.94)
	boss_sb.border_color = Color("#FF9F1C")
	boss_sb.set_border_width_all(2)
	boss_sb.set_corner_radius_all(7)
	boss_box.add_theme_stylebox_override("panel", boss_sb)
	boss_bar.max_hp = 240.0
	boss_bar.current_hp = 240.0
	boss_bar.ghost_hp = 240.0
	boss_bar.accent_color = Color("#FF5E1A")
	boss_box.visible = false

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	style.border_color = Color("#FF9F1C")
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	center_card.add_theme_stylebox_override("panel", style)
	center_card.visible = false

	_build_card_buttons()
	_refresh_banner()

func _build_objective_pill() -> void:
	_obj_panel = PanelContainer.new()
	_obj_panel.name = "ObjectivePill"
	_obj_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_obj_panel.offset_left = 250.0
	_obj_panel.offset_right = -250.0
	_obj_panel.offset_top = 31.0
	_obj_panel.offset_bottom = 55.0
	_obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var osb: StyleBoxFlat = StyleBoxFlat.new()
	osb.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	osb.border_color = Color("#FF9F1C")
	osb.set_border_width_all(1)
	osb.set_corner_radius_all(6)
	_obj_panel.add_theme_stylebox_override("panel", osb)
	_obj_label = Label.new()
	_obj_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_obj_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_obj_label.add_theme_font_size_override("font_size", 11)
	_obj_label.add_theme_color_override("font_color", Color("#FF9F1C"))
	_obj_label.text = "ACT 1: Grab [CASE] + 4 Safes Together!"
	_obj_panel.add_child(_obj_label)
	add_child(_obj_panel)

func _build_card_buttons() -> void:
	var vbox: VBoxContainer = center_card.get_node_or_null("Pad/VBox") as VBoxContainer
	if vbox == null:
		return
	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(_btn_row)

	_btn_primary = Button.new()
	_btn_primary.custom_minimum_size = Vector2(210, 40)
	_btn_primary.pressed.connect(_on_primary_btn)
	_btn_row.add_child(_btn_primary)

	_btn_secondary = Button.new()
	_btn_secondary.custom_minimum_size = Vector2(150, 40)
	_btn_secondary.pressed.connect(_on_secondary_btn)
	_btn_row.add_child(_btn_secondary)

	_btn_tertiary = Button.new()
	_btn_tertiary.custom_minimum_size = Vector2(130, 40)
	_btn_tertiary.pressed.connect(_on_tertiary_btn)
	_btn_row.add_child(_btn_tertiary)

func _on_primary_btn() -> void:
	match _card_mode:
		"PAUSE":
			emit_signal("resume_requested")
		"VICTORY":
			emit_signal("next_chapter_requested")
		"FINALE":
			emit_signal("replay_campaign_requested")

func _on_secondary_btn() -> void:
	match _card_mode:
		"PAUSE", "VICTORY":
			emit_signal("rematch_requested")
		"FINALE":
			emit_signal("menu_requested")

func _on_tertiary_btn() -> void:
	emit_signal("menu_requested")

func _process(delta: float) -> void:
	if _victory_guard > 0.0:
		_victory_guard = maxf(0.0, _victory_guard - delta)
	if Input.is_action_just_pressed("toggle_help_ui"):
		help_drawer.visible = not help_drawer.visible
		emit_signal("help_toggled", help_drawer.visible)

func can_accept_victory_shortcut() -> bool:
	return (_card_mode == "VICTORY" or _card_mode == "FINALE") and _victory_guard <= 0.0

func set_objective_banner(text: String, accent: Color = Color("#FF9F1C")) -> void:
	if _obj_label == null or _obj_panel == null:
		return
	_obj_label.text = text
	_obj_label.add_theme_color_override("font_color", accent)
	var osb: StyleBoxFlat = _obj_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if osb != null:
		osb.border_color = accent

func set_stage_label(txt: String) -> void:
	_stage_text = txt
	_refresh_banner()

func set_boss_name(txt: String) -> void:
	_boss_name = txt

func set_mode_label(txt: String) -> void:
	_mode_text = txt
	_refresh_banner()

func set_mood_label(txt: String) -> void:
	_mood_text = txt
	_refresh_banner()

func update_boss_bar(visible_flag: bool, cur_hp: float = 240.0, max_hp: float = 240.0, phase: int = 1) -> void:
	boss_box.visible = visible_flag
	boss_bar.max_hp = max_hp
	boss_bar.set_hp(cur_hp)
	if phase >= 2:
		boss_title.text = "▲ OVERDRIVE PHASE 2: %s ▲" % _boss_name
		boss_bar.accent_color = Color("#FF1E42")
	else:
		boss_title.text = "▲ ACT 2 BOSS: %s ▲" % _boss_name
		boss_bar.accent_color = Color("#FF5E1A")

func _refresh_banner() -> void:
	top_banner.text = "DOUBLE CROSS V16  •  %s   |   %s   |   %s   |   [N] Music  [H] Controls  [Esc] Pause" % [_stage_text, _mode_text, _mood_text]

func show_pause(paused: bool) -> void:
	center_card.visible = paused
	if paused:
		_card_mode = "PAUSE"
		center_title.text = "MISSION PAUSED"
		center_sub.text = "Take a breather, spies! Press [H] for controls or choose an action below."
		if _btn_primary != null:
			_btn_primary.text = "RESUME MISSION"
			_btn_secondary.text = "RESTART CHAPTER"
			_btn_tertiary.text = "MAIN MENU"
			_btn_tertiary.visible = true
			_btn_primary.grab_focus()
	else:
		_card_mode = "NONE"

func show_victory(
	headline: String,
	scores: Dictionary,
	awards_line: String = "",
	stars: int = 0,
	next_hint: bool = false,
	is_final_chapter: bool = false,
	campaign_summary: String = "",
	next_chapter_label: String = ""
) -> void:
	center_card.visible = true
	_victory_guard = 0.45
	var star_str: String = ("  " + "★".repeat(stars) + "☆".repeat(maxi(0, 3 - stars))) if stars > 0 else ""
	if is_final_chapter and campaign_summary != "":
		_card_mode = "FINALE"
		center_title.text = "★  30-MINUTE CAMPAIGN COMPLETE!  ★"
		center_sub.text = "CH 05 FINAL — CYAN: %04d  |  MAGENTA: %04d%s\n\n%s\n\n%s" % [
			int(scores.get(1, 0)),
			int(scores.get(2, 0)),
			star_str,
			campaign_summary,
			awards_line,
		]
		if _btn_primary != null:
			_btn_primary.text = "NEW 2P CAMPAIGN (CH 01)"
			_btn_secondary.text = "MAIN MENU"
			_btn_tertiary.visible = false
			_btn_primary.grab_focus()
	else:
		_card_mode = "VICTORY"
		center_title.text = "★  " + headline + star_str + "  ★"
		var footer: String = "Press [Enter] or click below to continue!" if next_hint else "Rematch or head to the next venue!"
		center_sub.text = "AGENT CYAN: %04d PTS     |     MAGENTA RIVAL: %04d PTS\n%s\n\n%s" % [
			int(scores.get(1, 0)),
			int(scores.get(2, 0)),
			awards_line,
			footer,
		]
		if _btn_primary != null:
			_btn_primary.text = ("NEXT CHAPTER ▶ %s" % next_chapter_label) if next_chapter_label != "" else "NEXT CHAPTER ▶"
			_btn_secondary.text = "REPLAY CHAPTER"
			_btn_tertiary.text = "MAIN MENU"
			_btn_tertiary.visible = true
			_btn_primary.grab_focus()
