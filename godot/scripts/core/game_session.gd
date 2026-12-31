extends Node

var selected_mode: int = 1 # 0=Versus, 1=CoOp, 2=1P_AI
var selected_stage: int = 0 # 0..4 (5 Playable Chapters)
var story_campaign_active: bool = true
var music_enabled: bool = true
var p1_start_gadget: int = 0
var p2_start_gadget: int = 1
var p1_start_disguise: int = 0
var p2_start_disguise: int = 0
var round_duration_seconds: float = 300.0
var preferred_split_layout: int = 0 # 0=Vertical, 1=Horizontal
var launched_from_menu: bool = false
var input_swap_requested: bool = false

# 30-Minute 5-Chapter Trial Session Accumulators
var campaign_total_p1: int = 0
var campaign_total_p2: int = 0
var campaign_stars_total: int = 0
var campaign_dossiers_found: int = 0
var campaign_high_fives: int = 0
var campaign_bosses_defeated: int = 0
var campaign_chapters_cleared: int = 0
var campaign_hits_p1: int = 0
var campaign_hits_p2: int = 0
var campaign_safes_p1: int = 0
var campaign_safes_p2: int = 0
var campaign_elapsed_sec: float = 0.0

func reset_defaults() -> void:
	selected_mode = 1
	selected_stage = 0
	story_campaign_active = true
	music_enabled = true
	p1_start_gadget = 0
	p2_start_gadget = 1
	p1_start_disguise = 0
	p2_start_disguise = 0
	round_duration_seconds = 300.0
	preferred_split_layout = 0
	input_swap_requested = false

func reset_campaign_run() -> void:
	selected_stage = 0
	campaign_total_p1 = 0
	campaign_total_p2 = 0
	campaign_stars_total = 0
	campaign_dossiers_found = 0
	campaign_high_fives = 0
	campaign_bosses_defeated = 0
	campaign_chapters_cleared = 0
	campaign_hits_p1 = 0
	campaign_hits_p2 = 0
	campaign_safes_p1 = 0
	campaign_safes_p2 = 0
	campaign_elapsed_sec = 0.0

func record_chapter_session_stats(
	p1_sc: int,
	p2_sc: int,
	stars: int,
	p1_stats: Dictionary,
	p2_stats: Dictionary,
	elapsed_s: float
) -> void:
	campaign_total_p1 += maxi(0, p1_sc)
	campaign_total_p2 += maxi(0, p2_sc)
	campaign_stars_total += clampi(stars, 1, 3)
	campaign_chapters_cleared += 1
	campaign_hits_p1 += int(p1_stats.get("hits_taken", 0))
	campaign_hits_p2 += int(p2_stats.get("hits_taken", 0))
	campaign_safes_p1 += int(p1_stats.get("safes", 0))
	campaign_safes_p2 += int(p2_stats.get("safes", 0))
	campaign_elapsed_sec += maxf(0.0, elapsed_s)

func next_campaign_stage() -> bool:
	if selected_stage + 1 < 5:
		selected_stage += 1
		return true
	return false

func launch_hotel_slice() -> void:
	launched_from_menu = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/hotel_slice_main.tscn")

func open_menu() -> void:
	launched_from_menu = false
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
