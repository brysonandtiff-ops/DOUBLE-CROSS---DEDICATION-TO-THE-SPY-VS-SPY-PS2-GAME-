extends Control
class_name RadialGadgetWheel
## Board 07 Panel 6 Radial Gadget Wheel with vector gadget icons inside all 6 slices.

var selected_idx: int = 0
var accent_color: Color = Color("#2CE6FF")
var _show_timer: float = 0.0

const SHORT_LABELS: Array[String] = ["UMBRELLA", "GLOVE", "MAGNET", "CLONE", "BOUNCE", "DECOY"]

func _ready() -> void:
	visible = false

func flash_wheel(new_idx: int) -> void:
	selected_idx = clampi(new_idx, 0, 5)
	_show_timer = 1.65
	var p: Control = get_parent() as Control
	if p != null and p.size.x > 10.0 and p.size.y > 10.0:
		position = (p.size - size) * 0.5
	visible = true
	scale = Vector2(0.86, 0.86)
	pivot_offset = size * 0.5
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _process(delta: float) -> void:
	if _show_timer > 0.0:
		_show_timer -= delta
		modulate.a = clampf(_show_timer * 1.5, 0.0, 1.0)
		if _show_timer <= 0.0:
			visible = false

func _draw_mini_icon(center: Vector2, gid: int, col: Color) -> void:
	match gid:
		0:
			draw_arc(center + Vector2(0, 1), 6.5, PI, TAU, 10, col, 1.6)
			draw_line(center + Vector2(0, -5), center + Vector2(0, 6), col, 1.5)
		1:
			draw_circle(center + Vector2(1, 0), 5.0, col)
		2:
			draw_arc(center, 5.0, PI * 0.5, PI * 1.5, 10, col, 1.8)
		3:
			draw_circle(center + Vector2(-2, -3), 2.5, col)
			draw_rect(Rect2(center.x - 4, center.y, 5, 5), col, false, 1.4)
		4:
			draw_arc(center, 5.5, 0.0, TAU, 12, col, 1.6)
		_:
			draw_rect(Rect2(center.x - 4.5, center.y - 2.5, 9, 6), col, false, 1.5)

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var c: Vector2 = size * 0.5
	var outer_r: float = minf(c.x, c.y) - 6.0
	var inner_r: float = outer_r * 0.40

	draw_circle(c, outer_r, Color(0.05, 0.08, 0.15, 0.92))
	draw_arc(c, outer_r, 0.0, TAU, 48, accent_color, 2.5)
	draw_circle(c, inner_r, Color(0.09, 0.13, 0.22, 0.96))
	draw_arc(c, inner_r, 0.0, TAU, 36, accent_color, 1.8)

	for i: int in range(6):
		var a0: float = (TAU / 6.0) * float(i) - PI * 0.5
		var a1: float = a0 + (TAU / 6.0)
		var mid: float = (a0 + a1) * 0.5
		draw_line(c + Vector2(cos(a0), sin(a0)) * inner_r, c + Vector2(cos(a0), sin(a0)) * outer_r, Color(1, 1, 1, 0.18), 1.5)
		var slice_pt: Vector2 = c + Vector2(cos(mid), sin(mid)) * ((inner_r + outer_r) * 0.52)
		if i == selected_idx:
			draw_arc(c, (inner_r + outer_r) * 0.5, a0 + 0.05, a1 - 0.05, 14, Color(1.0, 0.62, 0.11, 0.35), (outer_r - inner_r) - 6.0)
			draw_arc(c, outer_r, a0 + 0.04, a1 - 0.04, 14, Color("#FF9F1C"), 4.0)
		var tcol: Color = Color("#FF9F1C") if i == selected_idx else Color(0.82, 0.88, 0.96, 0.85)
		_draw_mini_icon(slice_pt + Vector2(0, -6), i, tcol)
		if font != null:
			draw_string(font, slice_pt - Vector2(22, -11), SHORT_LABELS[i], HORIZONTAL_ALIGNMENT_CENTER, 46, 8, tcol)

	if font != null:
		draw_string(font, c - Vector2(28, -4), SHORT_LABELS[selected_idx], HORIZONTAL_ALIGNMENT_CENTER, 56, 10, accent_color)
