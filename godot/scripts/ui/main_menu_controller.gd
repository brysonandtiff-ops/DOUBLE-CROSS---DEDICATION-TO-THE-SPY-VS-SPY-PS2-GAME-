extends Control

@onready var mode_btn: Button = $Center/MainCard/Pad/VBox/MatchRow/ModeBtn
@onready var stage_btn: Button = $Center/MainCard/Pad/VBox/MatchRow/StageBtn
@onready var time_btn: Button = $Center/MainCard/Pad/VBox/MatchRow/TimeBtn
@onready var split_btn: Button = $Center/MainCard/Pad/VBox/MatchRow/SplitBtn

@onready var p1_portrait: SpyPortraitWidget = $Center/MainCard/Pad/VBox/LoadoutRow/P1Box/P1Portrait
@onready var p1_gadget_btn: Button = $Center/MainCard/Pad/VBox/LoadoutRow/P1Box/P1Btns/P1GadgetBtn
@onready var p1_outfit_btn: Button = $Center/MainCard/Pad/VBox/LoadoutRow/P1Box/P1Btns/P1OutfitBtn

@onready var p2_portrait: SpyPortraitWidget = $Center/MainCard/Pad/VBox/LoadoutRow/P2Box/P2Portrait
@onready var p2_gadget_btn: Button = $Center/MainCard/Pad/VBox/LoadoutRow/P2Box/P2Btns/P2GadgetBtn
@onready var p2_outfit_btn: Button = $Center/MainCard/Pad/VBox/LoadoutRow/P2Box/P2Btns/P2OutfitBtn

@onready var briefing_lbl: Label = $Center/MainCard/Pad/VBox/BriefingBox/BriefingText
@onready var hotel_btn: Button = $Center/MainCard/Pad/VBox/StageRow/HotelBtn
@onready var codex_btn: Button = $Center/MainCard/Pad/VBox/StageRow/CodexBtn
@onready var codex_modal: PanelContainer = $CodexModal
@onready var codex_text: Label = $CodexModal/Pad/VBox/CodexText
@onready var codex_close_btn: Button = $CodexModal/Pad/VBox/CodexCloseBtn

const MODE_LABELS: Array[String] = [
	"MODE: STORY CAMPAIGN",
	"MODE: 2P SPY-VS-SPY",
	"MODE: 2P LOCAL CO-OP",
	"MODE: 1P VS AI RIVAL",
]
const ROUND_TIMES: Array[float] = [120.0, 180.0, 300.0]
const SPLIT_NAMES: Array[String] = ["SPLIT: VERTICAL", "SPLIT: HORIZONTAL"]
const GADGET_SHORT: Array[String] = ["Umbrella", "Boxing Glove", "Magnet Case", "Holo Clone", "Bounce Suit", "RC Decoy"]
const DISGUISE_SHORT: Array[String] = ["Spy Coat", "Tiny Tux", "Bellhop", "Lamp Stealth"]

var _menu_mode_idx: int = 0

func _ready() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.18, 0.94)
	sb.border_color = Color("#2CE6FF")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	$Center/MainCard.add_theme_stylebox_override("panel", sb)

	var csb: StyleBoxFlat = StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.08, 0.15, 0.98)
	csb.border_color = Color("#FF9F1C")
	csb.set_border_width_all(3)
	csb.set_corner_radius_all(10)
	codex_modal.add_theme_stylebox_override("panel", csb)
	codex_modal.visible = false

	_menu_mode_idx = 0 if GameSession.story_campaign_active else (clampi(GameSession.selected_mode, 0, 2) + 1)

	p1_portrait.player_id = 1
	p1_portrait.accent_color = Color("#2CE6FF")
	p2_portrait.player_id = 2
	p2_portrait.accent_color = Color("#FF2FA6")

	mode_btn.pressed.connect(_on_cycle_mode)
	stage_btn.pressed.connect(_on_cycle_stage)
	time_btn.pressed.connect(_on_cycle_time)
	split_btn.pressed.connect(_on_cycle_split)
	p1_gadget_btn.pressed.connect(func() -> void:
		GameSession.p1_start_gadget = (GameSession.p1_start_gadget + 1) % 6
		_refresh_labels()
	)
	p1_outfit_btn.pressed.connect(func() -> void:
		GameSession.p1_start_disguise = (GameSession.p1_start_disguise + 1) % 4
		_refresh_labels()
	)
	p2_gadget_btn.pressed.connect(func() -> void:
		GameSession.p2_start_gadget = (GameSession.p2_start_gadget + 1) % 6
		_refresh_labels()
	)
	p2_outfit_btn.pressed.connect(func() -> void:
		GameSession.p2_start_disguise = (GameSession.p2_start_disguise + 1) % 4
		_refresh_labels()
	)
	hotel_btn.pressed.connect(func() -> void:
		_sync_mode_to_session()
		GameSession.launch_hotel_slice()
	)
	codex_btn.pressed.connect(_open_codex)
	codex_close_btn.pressed.connect(func() -> void: codex_modal.visible = false)

	hotel_btn.grab_focus()
	_refresh_labels()

func _sync_mode_to_session() -> void:
	if _menu_mode_idx == 0:
		GameSession.story_campaign_active = true
		GameSession.selected_mode = 2 # 1P vs AI Rival for Story Campaign default
	else:
		GameSession.story_campaign_active = false
		GameSession.selected_mode = _menu_mode_idx - 1

func _on_cycle_mode() -> void:
	_menu_mode_idx = (_menu_mode_idx + 1) % MODE_LABELS.size()
	_sync_mode_to_session()
	_refresh_labels()

func _on_cycle_stage() -> void:
	GameSession.selected_stage = (GameSession.selected_stage + 1) % StoryCampaignData.CHAPTERS.size()
	_refresh_labels()

func _on_cycle_time() -> void:
	var idx: int = ROUND_TIMES.find(GameSession.round_duration_seconds)
	var next_idx: int = (idx + 1) % ROUND_TIMES.size()
	GameSession.round_duration_seconds = ROUND_TIMES[next_idx]
	_refresh_labels()

func _on_cycle_split() -> void:
	GameSession.preferred_split_layout = (GameSession.preferred_split_layout + 1) % 2
	_refresh_labels()

func _open_codex() -> void:
	var prog: Dictionary = StoryCampaignData.load_progress()
	var cleared: Dictionary = prog.get("cleared_stages", {})
	var lore_list: Array = prog.get("unlocked_lore", [])
	var lines: Array[String] = []
	lines.append("OPERATION: PRISM HEIST — CHAPTER PROGRESS & DOSSIER CODEX")
	lines.append("")
	lines.append("CHAPTER STARS:")
	for ch: Dictionary in StoryCampaignData.CHAPTERS:
		var cid: String = str(int(ch["id"]))
		var entry: Dictionary = cleared.get(cid, {})
		var stars: int = int(entry.get("stars", 0))
		var star_txt: String = "★".repeat(stars) + "☆".repeat(3 - stars)
		var best: int = int(entry.get("best_score", 0))
		lines.append("  %s %s — %s  (Best: %04d)" % [String(ch["code"]), String(ch["title"]), star_txt, best])
	lines.append("")
	lines.append("CAST BIOS:")
	for bio: Dictionary in StoryCampaignData.CAST_BIOS:
		lines.append("  • %s (%s): %s" % [String(bio["name"]), String(bio["role"]), String(bio["bio"])])
	lines.append("")
	lines.append("SECRET LORE DOSSIERS (%d / %d):" % [lore_list.size(), StoryCampaignData.CHAPTERS.size()])
	for ch: Dictionary in StoryCampaignData.CHAPTERS:
		var lid: String = String(ch["lore_id"])
		if lore_list.has(lid):
			lines.append("  ✓ %s: %s" % [String(ch["lore_title"]), String(ch["lore_body"])])
		else:
			lines.append("  🔒 %s — Hidden inside %s" % [String(ch["lore_title"]), String(ch["title"])])
	codex_text.text = "\n".join(lines)
	codex_modal.visible = true

func _refresh_labels() -> void:
	var ch: Dictionary = StoryCampaignData.get_chapter(GameSession.selected_stage)
	mode_btn.text = MODE_LABELS[_menu_mode_idx]
	stage_btn.text = "%s: %s" % [String(ch["code"]), String(ch["title"])]
	time_btn.text = "TIME: %d MIN" % int(round(GameSession.round_duration_seconds / 60.0))
	split_btn.text = SPLIT_NAMES[clampi(GameSession.preferred_split_layout, 0, 1)]

	p1_gadget_btn.text = "P1 Gadget: %s" % GADGET_SHORT[GameSession.p1_start_gadget]
	p1_outfit_btn.text = "P1 Outfit: %s" % DISGUISE_SHORT[GameSession.p1_start_disguise]
	p1_portrait.is_cloaked = (GameSession.p1_start_disguise == 3)
	p1_portrait.expression_id = 3 if GameSession.p1_start_gadget == 1 else 0

	p2_gadget_btn.text = "P2 Gadget: %s" % GADGET_SHORT[GameSession.p2_start_gadget]
	p2_outfit_btn.text = "P2 Outfit: %s" % DISGUISE_SHORT[GameSession.p2_start_disguise]
	p2_portrait.is_cloaked = (GameSession.p2_start_disguise == 3)
	p2_portrait.expression_id = 3 if GameSession.p2_start_gadget == 1 else 0

	hotel_btn.text = "DEPLOY: %s" % String(ch["title"])
	briefing_lbl.text = (
		"%s — %s (%s):\n%s\n• Boss: %s (%.0f HP)   •   Extraction: %s   •   Controls: Dash [X/;], Sneak-Defuse/Reclaim [Shift+F/.], Music [N]"
		% [
			String(ch["code"]),
			String(ch["title"]),
			String(ch["venue"]),
			String(ch["summary"]),
			String(ch["boss_name"]),
			float(ch["boss_hp"]),
			String(ch["extraction_name"]),
		]
	)
