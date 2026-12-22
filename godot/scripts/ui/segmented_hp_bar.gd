extends Control
class_name SegmentedHPBar
## AAA action-style segmented neon HP bar with trailing white damage-ghost & low-HP pulse.

var current_hp: float = 100.0
var ghost_hp: float = 100.0
var max_hp: float = 100.0
var accent_color: Color = Color("#2CE6FF")
var _time: float = 0.0

func set_hp(val: float) -> void:
	current_hp = clampf(val, 0.0, max_hp)
	if current_hp > ghost_hp:
		ghost_hp = current_hp

func _process(delta: float) -> void:
	_time += delta
	if ghost_hp > current_hp:
		ghost_hp = move_toward(ghost_hp, current_hp, delta * 32.0)
	queue_redraw()

func _draw() -> void:
	var bg_rect := Rect2(Vector2.ZERO, size)
	draw_rect(bg_rect, Color(0.05, 0.07, 0.12, 0.92), true)

	var ratio := clampf(current_hp / maxf(1.0, max_hp), 0.0, 1.0)
	var ghost_ratio := clampf(ghost_hp / maxf(1.0, max_hp), 0.0, 1.0)

	if ghost_ratio > ratio:
		draw_rect(Rect2(2, 2, (size.x - 4) * ghost_ratio, size.y - 4), Color(1.0, 0.95, 0.85, 0.85), true)

	var fill_col := accent_color
	if ratio <= 0.30:
		var pulse := 0.55 + 0.45 * absf(sin(_time * 10.0))
		fill_col = Color("#FF3B30").lerp(Color("#FF9F1C"), pulse)
	draw_rect(Rect2(2, 2, (size.x - 4) * ratio, size.y - 4), fill_col, true)

	# 10 crisp segment dividers
	for i in range(1, 10):
		var sx := 2.0 + (size.x - 4.0) * (float(i) / 10.0)
		draw_line(Vector2(sx, 1), Vector2(sx, size.y - 1), Color(0.05, 0.07, 0.12, 0.9), 1.5)

	draw_rect(bg_rect, accent_color.darkened(0.25), false, 1.5)
