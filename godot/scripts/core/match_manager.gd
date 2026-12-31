extends Node
class_name MatchManager

enum MatchMode { VERSUS_SPLIT_SCREEN, LOCAL_COOP, SINGLE_PLAYER }
enum MatchState { PLAYING, PAUSED, VICTORY }

const COMBO_WINDOW_SECONDS: float = 6.5
const MAX_COMBO_STREAK: int = 5

@export var match_mode: MatchMode = MatchMode.VERSUS_SPLIT_SCREEN
@export var round_duration_seconds: float = 180.0
@export var versus_win_score: int = 1200
@export var coop_win_score: int = 1400

var state: MatchState = MatchState.PLAYING
var time_remaining: float = 180.0
var scores: Dictionary = {1: 0, 2: 0}
var stats: Dictionary = {
	1: {"hits_taken": 0, "rigged": 0, "defused": 0, "safes": 0, "max_streak": 1},
	2: {"hits_taken": 0, "rigged": 0, "defused": 0, "safes": 0, "max_streak": 1},
}
var climax_fired: bool = false
var elapsed_round_sec: float = 0.0
var combo_streaks: Dictionary = {1: 1, 2: 1}
var _combo_timers: Dictionary = {1: 0.0, 2: 0.0}

signal state_changed(new_state: int)
signal mode_changed(new_mode: int)
signal score_updated(player_id: int, new_score: int)
signal combo_streak_changed(player_id: int, multiplier: int)
signal timer_tick(seconds_left: float)
signal final_minute_climax()
signal match_ended(winner_label: String, final_scores: Dictionary, awards_line: String)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	match_mode = GameSession.selected_mode as MatchMode
	round_duration_seconds = GameSession.round_duration_seconds
	start_match(match_mode)

func start_match(new_mode: MatchMode = match_mode) -> void:
	match_mode = new_mode
	GameSession.selected_mode = int(match_mode)
	round_duration_seconds = GameSession.round_duration_seconds
	time_remaining = round_duration_seconds
	elapsed_round_sec = 0.0
	scores = {1: 0, 2: 0}
	stats = {
		1: {"hits_taken": 0, "rigged": 0, "defused": 0, "safes": 0, "max_streak": 1},
		2: {"hits_taken": 0, "rigged": 0, "defused": 0, "safes": 0, "max_streak": 1},
	}
	climax_fired = false
	combo_streaks = {1: 1, 2: 1}
	_combo_timers = {1: 0.0, 2: 0.0}
	state = MatchState.PLAYING
	get_tree().paused = false
	emit_signal("mode_changed", match_mode)
	emit_signal("score_updated", 1, 0)
	emit_signal("score_updated", 2, 0)
	emit_signal("combo_streak_changed", 1, 1)
	emit_signal("combo_streak_changed", 2, 1)
	emit_signal("state_changed", state)

func trigger_climax() -> bool:
	if climax_fired or state != MatchState.PLAYING:
		return false
	climax_fired = true
	emit_signal("final_minute_climax")
	return true

func record_stat(player_id: int, key: String) -> void:
	if stats.has(player_id) and stats[player_id].has(key):
		stats[player_id][key] = int(stats[player_id][key]) + 1

func get_combo_timer_ratio(player_id: int) -> float:
	return clampf(float(_combo_timers.get(player_id, 0.0)) / COMBO_WINDOW_SECONDS, 0.0, 1.0)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("open_main_menu"):
		GameSession.open_menu()
		return
	if Input.is_action_just_pressed("pause_match"):
		toggle_pause()
	# Guard destructive restart/mode switches so shared-keyboard players cannot fat-finger mid-heist
	if state == MatchState.PAUSED or state == MatchState.VICTORY:
		if Input.is_action_just_pressed("restart_match"):
			start_match(match_mode)
		if Input.is_action_just_pressed("mode_1p"):
			start_match(MatchMode.SINGLE_PLAYER)
		elif Input.is_action_just_pressed("mode_coop"):
			start_match(MatchMode.LOCAL_COOP)
		elif Input.is_action_just_pressed("mode_versus"):
			start_match(MatchMode.VERSUS_SPLIT_SCREEN)

	if state != MatchState.PLAYING:
		return
	elapsed_round_sec += delta
	for pid_key: int in [1, 2]:
		var ct: float = float(_combo_timers.get(pid_key, 0.0))
		if ct > 0.0:
			ct = maxf(0.0, ct - delta)
			_combo_timers[pid_key] = ct
			if ct == 0.0 and int(combo_streaks.get(pid_key, 1)) > 1:
				combo_streaks[pid_key] = 1
				emit_signal("combo_streak_changed", pid_key, 1)
	time_remaining = maxf(0.0, time_remaining - delta)
	emit_signal("timer_tick", time_remaining)
	if not climax_fired and (time_remaining <= 60.0 or Input.is_action_just_pressed("trigger_boss_lockdown")):
		trigger_climax()
	if time_remaining <= 0.0:
		finish_match()

func add_score(player_id: int, points: int) -> void:
	if state != MatchState.PLAYING:
		return
	var current_timer: float = float(_combo_timers.get(player_id, 0.0))
	var next_streak: int = 1
	if current_timer > 0.0:
		next_streak = mini(MAX_COMBO_STREAK, int(combo_streaks.get(player_id, 1)) + 1)
	combo_streaks[player_id] = next_streak
	_combo_timers[player_id] = COMBO_WINDOW_SECONDS
	if stats.has(player_id):
		stats[player_id]["max_streak"] = maxi(int(stats[player_id].get("max_streak", 1)), next_streak)
	var streak_bonus: int = (next_streak - 1) * 25
	scores[player_id] = int(scores.get(player_id, 0)) + points + streak_bonus
	emit_signal("combo_streak_changed", player_id, next_streak)
	emit_signal("score_updated", player_id, int(scores[player_id]))

func toggle_pause() -> void:
	if state == MatchState.PLAYING:
		state = MatchState.PAUSED
		get_tree().paused = true
	elif state == MatchState.PAUSED:
		state = MatchState.PLAYING
		get_tree().paused = false
	emit_signal("state_changed", state)

func _build_awards_summary() -> String:
	var punchline: String = "Cyan" if int(stats[1]["hits_taken"]) >= int(stats[2]["hits_taken"]) else "Magenta"
	var saboteur: String = "Cyan" if int(stats[1]["rigged"]) >= int(stats[2]["rigged"]) else "Magenta"
	var defuser: String = "Cyan" if int(stats[1]["defused"]) >= int(stats[2]["defused"]) else "Magenta"
	var base: String = "Awards — Master Saboteur: %s  |  Bomb Squad: %s  |  Walking Punchline: %s" % [saboteur, defuser, punchline]
	var s1: int = int(stats[1].get("max_streak", 1))
	var s2: int = int(stats[2].get("max_streak", 1))
	var top_streak: int = maxi(s1, s2)
	if top_streak >= 3:
		var holder: String = "Cyan" if s1 >= s2 else "Magenta"
		base += "  |  Streak Master: %s (x%d)" % [holder, top_streak]
	return base

func finish_match(custom_label: String = "") -> void:
	if state == MatchState.VICTORY:
		return
	state = MatchState.VICTORY
	var label: String = custom_label
	if label == "":
		if match_mode == MatchMode.LOCAL_COOP:
			var total: int = int(scores[1]) + int(scores[2])
			label = "CO-OP CLEAR!" if total >= coop_win_score else "TIME UP — TEAM SCORE: %d" % total
		elif int(scores[1]) == int(scores[2]):
			label = "DOUBLE CROSS DRAW!"
		elif int(scores[1]) > int(scores[2]):
			label = "AGENT CYAN WINS!"
		else:
			label = "MAGENTA RIVAL WINS!"
	emit_signal("state_changed", state)
	emit_signal("match_ended", label, scores, _build_awards_summary())
