extends Control

@onready var mode_btn: Button = $Center/MainCard/Pad/VBox/MatchRow/ModeBtn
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

const MODE_NAMES: Array[String] = ["MODE: 2P SPY-VS-SPY", "MODE: 2P LOCAL CO-OP", "MODE: 1P VS AI RIVAL"]
const ROUND_TIMES: Array[float] = [120.0, 180.0, 300.0]
const SPLIT_NAMES: Array[String] = ["SPLIT: VERTICAL", "SPLIT: HORIZONTAL"]
const GADGET_SHORT: Array[String] = ["Umbrella", "Boxing Glove", "Magnet Case", "Holo Clone", "Bounce Suit", "RC Decoy"]
const DISGUISE_SHORT: Array[String] = ["Spy Coat", "Tiny Tux", "Bellhop", "Lamp Stealth"]

func _ready() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.18, 0.94)
	sb.border_color = Color("#2CE6FF")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	$Center/MainCard.add_theme_stylebox_override("panel", sb)

	p1_portrait.player_id = 1
	p1_portrait.accent_color = Color("#2CE6FF")
	p2_portrait.player_id = 2
	p2_portrait.accent_color = Color("#FF2FA6")

	mode_btn.pressed.connect(_on_cycle_mode)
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
	hotel_btn.pressed.connect(func() -> void: GameSession.launch_hotel_slice())
	hotel_btn.grab_focus()
	_refresh_labels()

func _on_cycle_mode() -> void:
	GameSession.selected_mode = (GameSession.selected_mode + 1) % 3
	_refresh_labels()

func _on_cycle_time() -> void:
	var idx: int = ROUND_TIMES.find(GameSession.round_duration_seconds)
	var next_idx: int = (idx + 1) % ROUND_TIMES.size()
	GameSession.round_duration_seconds = ROUND_TIMES[next_idx]
	_refresh_labels()

func _on_cycle_split() -> void:
	GameSession.preferred_split_layout = (GameSession.preferred_split_layout + 1) % 2
	_refresh_labels()

func _refresh_labels() -> void:
	mode_btn.text = MODE_NAMES[clampi(GameSession.selected_mode, 0, 2)]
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

	briefing_lbl.text = (
		"MISSION 01 — HOTEL HAVOC (V13 UPGRADE EVERYWHERE PASS):\n"
		+ "• Grab the Master Briefcase [CASE] + loot all 4 Safes [M / K / D / C] to summon the Neon Escape Chopper!\n"
		+ "• Hold Sneak + [F / .] to Defuse rigged safes, chain Heist Combo Streaks, survive General Clockwork Phase 2\n"
		+ "  Overdrive Lockdown (01:00 or press [K]), and board the Chopper on the Mezzanine Extraction Pad!"
	)
