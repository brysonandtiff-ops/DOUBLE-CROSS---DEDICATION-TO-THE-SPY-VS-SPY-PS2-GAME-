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
	"MODE: 2P STORY CO-OP (30-MIN)",
	"MODE: 2P STORY RIVALRY",
	"MODE: 1P STORY VS AI",
	"MODE: QUICK 2P VERSUS",
	"MODE: QUICK 2P CO-OP",
]
const ROUND_TIMES: Array[float] = [180.0, 300.0, 360.0]
const SPLIT_NAMES: Array[String] = ["SPLIT: VERTICAL", "SPLIT: HORIZONTAL"]
const GADGET_SHORT: Array[String] = ["Umbrella", "Boxing Glove", "Magnet Case", "Holo Clone", "Bounce Suit", "RC Decoy"]
const DISGUISE_SHORT: Array[String] = ["Spy Coat", "Tiny Tux", "Bellhop", "Lamp Stealth"]

var _menu_mode_idx: int = 0
var _controller_bar: PanelContainer
var _controller_lbl: Label
var _swap_btn: Button
var _swap_active: bool = false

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

	_build_controller_setup_bar()
	Input.joy_connection_changed.connect(func(_id: int, _conn: bool) -> void: _refresh_controller_bar())

	if GameSession.story_campaign_active:
		if GameSession.selected_mode == 1:
			_menu_mode_idx = 0
		elif GameSession.selected_mode == 0:
			_menu_mode_idx = 1
		else:
			_menu_mode_idx = 2
	else:
		_menu_mode_idx = 4 if GameSession.selected_mode == 1 else 3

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
		GameSession.input_swap_requested = _swap_active
		if GameSession.story_campaign_active and GameSession.selected_stage == 0:
			GameSession.reset_campaign_run()
		GameSession.launch_hotel_slice()
	)
	codex_btn.pressed.connect(_open_codex)
	codex_close_btn.pressed.connect(func() -> void: codex_modal.visible = false)

	hotel_btn.grab_focus()
	_refresh_labels()

func _build_controller_setup_bar() -> void:
	var vbox: VBoxContainer = $Center/MainCard/Pad/VBox as VBoxContainer
	if vbox == null:
		return
	_controller_bar = PanelContainer.new()
	var bsb: StyleBoxFlat = StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	bsb.border_color = Color(0.17, 0.90, 1.0, 0.45)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(6)
	_controller_bar.add_theme_stylebox_override("panel", bsb)

	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	_controller_bar.add_child(m)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	m.add_child(hb)

	_controller_lbl = Label.new()
	_controller_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controller_lbl.add_theme_font_size_override("font_size", 12)
	_controller_lbl.add_theme_color_override("font_color", Color("#CFE6FF"))
	hb.add_child(_controller_lbl)

	_swap_btn = Button.new()
	_swap_btn.text = "SWAP P1/P2 INPUTS"
	_swap_btn.custom_minimum_size = Vector2(165, 30)
	_swap_btn.pressed.connect(func() -> void:
		_swap_active = not _swap_active
		_refresh_controller_bar()
	)
	hb.add_child(_swap_btn)

	vbox.add_child(_controller_bar)
	vbox.move_child(_controller_bar, 4)

func _refresh_controller_bar() -> void:
	if _controller_lbl == null:
		return
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.size() >= 2:
		var s1: int = pads[1] if _swap_active else pads[0]
		var s2: int = pads[0] if _swap_active else pads[1]
		_controller_lbl.text = "🎮 %d GAMEPADS READY  •  P1 Vex: Pad %d   |   P2 Zara: Pad %d   (Stick Move, A Jump, RB Dash, X Gadget, Y Use, Start Pause)" % [pads.size(), s1, s2]
	elif pads.size() == 1:
		if _swap_active:
			_controller_lbl.text = "🎮 HYBRID 2P READY  •  P1 Vex: Pad %d   |   P2 Zara: Keyboard (Arrows / Enter / ; / .)" % pads[0]
		else:
			_controller_lbl.text = "🎮 HYBRID 2P READY  •  P1 Vex: Keyboard (WASD / Space / X / F)   |   P2 Zara: Pad %d" % pads[0]
	else:
		_controller_lbl.text = "⌨️ SHARED KEYBOARD 2P  •  P1 Vex: WASD + Space/X/F/E   |   P2 Zara: Arrows + Enter/;/.//   (Plug in controllers anytime!)"

func _sync_mode_to_session() -> void:
	match _menu_mode_idx:
		0:
			GameSession.story_campaign_active = true
			GameSession.selected_mode = 1 # 2P Story Co-Op
		1:
			GameSession.story_campaign_active = true
			GameSession.selected_mode = 0 # 2P Story Rivalry
		2:
			GameSession.story_campaign_active = true
			GameSession.selected_mode = 2 # 1P Story vs AI
		3:
			GameSession.story_campaign_active = false
			GameSession.selected_mode = 0 # Quick 2P Versus
		_:
			GameSession.story_campaign_active = false
			GameSession.selected_mode = 1 # Quick 2P Co-Op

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

	p1_gadget_btn.text = "P1 Vex Gadget: %s" % GADGET_SHORT[GameSession.p1_start_gadget]
	p1_outfit_btn.text = "P1 Vex Outfit: %s" % DISGUISE_SHORT[GameSession.p1_start_disguise]
	p1_portrait.is_cloaked = (GameSession.p1_start_disguise == 3)
	p1_portrait.expression_id = 3 if GameSession.p1_start_gadget == 1 else 0

	p2_gadget_btn.text = "P2 Zara Gadget: %s" % GADGET_SHORT[GameSession.p2_start_gadget]
	p2_outfit_btn.text = "P2 Zara Outfit: %s" % DISGUISE_SHORT[GameSession.p2_start_disguise]
	p2_portrait.is_cloaked = (GameSession.p2_start_disguise == 3)
	p2_portrait.expression_id = 3 if GameSession.p2_start_gadget == 1 else 0

	hotel_btn.text = "DEPLOY %s: %s" % [String(ch["code"]), String(ch["title"])]
	var tip: String = String(ch.get("chapter_tip", ""))
	briefing_lbl.text = (
		"%s — %s (%s):\n%s\n%s   •   Boss: %s (%.0f HP)   •   Extraction: %s"
		% [
			String(ch["code"]),
			String(ch["title"]),
			String(ch["venue"]),
			String(ch["summary"]),
			tip,
			String(ch["boss_name"]),
			float(ch["boss_hp"]),
			String(ch["extraction_name"]),
		]
	)
	_refresh_controller_bar()
