extends Control
class_name SpyPortraitWidget
## Board 08 Panel 6 live spy portrait card: draws low-poly Cyan Agent or Magenta Rival bust
## with live expression states (Sneaky, Panic hat-pop, Dizzy stars), stealth cloak tint & hit flash.

var player_id: int = 1
var accent_color: Color = Color("#2CE6FF")
var expression_id: int = 0 # 0=NEUTRAL, 1=SNEAKY, 2=PANIC, 3=SMUG, 6=DIZZY
var is_cloaked: bool = false
var _hit_flash: float = 0.0
var _time: float = 0.0

func trigger_hit_flash() -> void:
	_hit_flash = 1.0

func _process(delta: float) -> void:
	_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 3.2)
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var bg := Color(0.07, 0.10, 0.16, 0.94).lerp(Color(0.85, 0.15, 0.25, 0.95), _hit_flash * 0.65)
	draw_rect(rect, bg, true)
	draw_rect(rect, accent_color if not is_cloaked else Color("#2BFF88"), false, 2.0)

	var cx := size.x * 0.5
	var cy := size.y * 0.56

	# Inverted-triangle spy coat collar
	var coat_col := Color("#1D2A40") if player_id == 1 else Color("#341838")
	var collar := PackedVector2Array([
		Vector2(cx - 22, size.y - 3),
		Vector2(cx - 14, cy + 4),
		Vector2(cx + 14, cy + 4),
		Vector2(cx + 22, size.y - 3),
	])
	draw_colored_polygon(collar, coat_col)
	draw_polyline(PackedVector2Array([Vector2(cx - 14, cy + 4), Vector2(cx, cy + 16), Vector2(cx + 14, cy + 4)]), accent_color, 1.8)

	# Chiseled low-poly head + pointy nose
	var skin := Color("#F2C29B") if not is_cloaked else Color(0.35, 0.85, 0.65, 0.75)
	draw_rect(Rect2(cx - 10, cy - 14, 20, 22), skin, true)
	var nose_tip := Vector2(cx + (9 if player_id == 1 else -9), cy - 2)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 6), nose_tip, Vector2(cx, cy + 2)]), skin.darkened(0.08))

	# Hat / Spiky Hair (pops upward during PANIC=2 or DIZZY=6!)
	var hat_pop := -6.0 if (expression_id == 2 or expression_id == 6) else 0.0
	if player_id == 1:
		# Tiny Cyan-trimmed Fedora
		draw_rect(Rect2(cx - 14, cy - 17 + hat_pop, 28, 3), coat_col, true)
		draw_rect(Rect2(cx - 9, cy - 25 + hat_pop, 18, 8), coat_col, true)
		draw_line(Vector2(cx - 9, cy - 18 + hat_pop), Vector2(cx + 9, cy - 18 + hat_pop), accent_color, 2.0)
	else:
		# Wild Low-Poly Spiky Hair
		var hair := PackedVector2Array([
			Vector2(cx - 12, cy - 13 + hat_pop),
			Vector2(cx - 16, cy - 26 + hat_pop),
			Vector2(cx - 4, cy - 19 + hat_pop),
			Vector2(cx + 2, cy - 28 + hat_pop),
			Vector2(cx + 8, cy - 19 + hat_pop),
			Vector2(cx + 16, cy - 24 + hat_pop),
			Vector2(cx + 11, cy - 13 + hat_pop),
		])
		draw_colored_polygon(hair, Color("#4D2B22"))

	# Glowing Cyber Shades (P1) or Round Goggles (P2)
	var eye_h := 3.0 if expression_id == 1 else (7.0 if expression_id == 2 else 5.0)
	if player_id == 1:
		draw_rect(Rect2(cx - 11, cy - 9, 22, eye_h), accent_color, true)
	else:
		draw_circle(Vector2(cx - 5.5, cy - 7), eye_h * 0.85, accent_color)
		draw_circle(Vector2(cx + 5.5, cy - 7), eye_h * 0.85, accent_color)

	# Spinning Dizzy Stars overlay when stunned!
	if expression_id == 6:
		for i in range(3):
			var a := _time * 5.5 + float(i) * TAU / 3.0
			var sp := Vector2(cx + cos(a) * 16.0, cy - 22.0 + sin(a) * 4.0)
			draw_circle(sp, 2.6, Color("#FF9F1C"))

	# Player Tag Corner Chip
	var font := ThemeDB.fallback_font
	var ptag := "P1" if player_id == 1 else "P2"
	draw_rect(Rect2(2, 2, 20, 13), accent_color, true)
	if font:
		draw_string(font, Vector2(4, 12), ptag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#0A0E17"))
