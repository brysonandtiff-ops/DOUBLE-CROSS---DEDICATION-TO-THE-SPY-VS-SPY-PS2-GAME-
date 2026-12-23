extends Node

var selected_mode: int = 0 # 0=Versus, 1=CoOp, 2=1P_AI
var selected_stage: int = 0 # 0..4 (5 Playable Chapters)
var story_campaign_active: bool = false
var music_enabled: bool = true
var p1_start_gadget: int = 0
var p2_start_gadget: int = 1
var p1_start_disguise: int = 0
var p2_start_disguise: int = 0
var round_duration_seconds: float = 180.0
var preferred_split_layout: int = 0 # 0=Vertical, 1=Horizontal

func reset_defaults() -> void:
	selected_mode = 0
	selected_stage = 0
	story_campaign_active = false
	music_enabled = true
	p1_start_gadget = 0
	p2_start_gadget = 1
	p1_start_disguise = 0
	p2_start_disguise = 0
	round_duration_seconds = 180.0
	preferred_split_layout = 0

func next_campaign_stage() -> bool:
	if selected_stage + 1 < 5:
		selected_stage += 1
		return true
	return false

func launch_hotel_slice() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/hotel_slice_main.tscn")

func open_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
