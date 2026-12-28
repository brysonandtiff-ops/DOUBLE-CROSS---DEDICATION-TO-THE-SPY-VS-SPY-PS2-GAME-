extends CanvasLayer
class_name MatchOverlayUI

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
var _mode_text: String = "2P SPY-VS-SPY"
var _mood_text: String = "GOLDEN GALA"
var _boss_name: String = "GENERAL CLOCKWORK"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var pill_sb: StyleBoxFlat = StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	pill_sb.border_color = Color("#2CE6FF")
	pill_sb.border_width_bottom = 2
	pill_sb.set_corner_radius_all(8)
	top_pill.add_theme_stylebox_override("panel", pill_sb)

	var help_sb: StyleBoxFlat = StyleBoxFlat.new()
	help_sb.bg_color = Color(0.06, 0.09, 0.16, 0.94)
	help_sb.border_color = Color("#2CE6FF")
	help_sb.set_border_width_all(2)
	help_sb.set_corner_radius_all(8)
	help_drawer.add_theme_stylebox_override("panel", help_sb)
	help_drawer.visible = false

	var boss_sb: StyleBoxFlat = StyleBoxFlat.new()
	boss_sb.bg_color = Color(0.12, 0.07, 0.06, 0.92)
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
	_refresh_banner()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_help_ui"):
		help_drawer.visible = not help_drawer.visible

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
		boss_title.text = "▲ LOCKDOWN MECH-BOSS: %s ▲" % _boss_name
		boss_bar.accent_color = Color("#FF5E1A")

func _refresh_banner() -> void:
	top_banner.text = "DOUBLE CROSS V15  •  %s   |   %s   |   %s   |   [N] Music  []] Stage  [H] Help" % [_stage_text, _mode_text, _mood_text]

func show_pause(paused: bool) -> void:
	center_card.visible = paused
	if paused:
		center_title.text = "MISSION PAUSED"
		center_sub.text = "[Esc] Resume   •   [R] Instant Rematch   •   []] Next Chapter   •   [N] Music   •   [H] Controls   •   [F4] Menu"

func show_victory(headline: String, scores: Dictionary, awards_line: String = "", stars: int = 0, next_hint: bool = false) -> void:
	center_card.visible = true
	var star_str: String = ("  " + "★".repeat(stars) + "☆".repeat(maxi(0, 3 - stars))) if stars > 0 else ""
	center_title.text = "★  " + headline + star_str + "  ★"
	var footer: String = "[[] Next Chapter   •   [R] Rematch   •   [1/2/3] Switch Mode   •   [F4] Loadout Menu" if next_hint else "[A / Enter / R] Rematch   •   []] Next Stage   •   [1/2/3] Switch Mode   •   [F4] Loadout Menu"
	center_sub.text = "AGENT CYAN: %04d PTS     |     MAGENTA RIVAL: %04d PTS\n%s\n\n%s" % [
		int(scores.get(1, 0)),
		int(scores.get(2, 0)),
		awards_line,
		footer,
	]
