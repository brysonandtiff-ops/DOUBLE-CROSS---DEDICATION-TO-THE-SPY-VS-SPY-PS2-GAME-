extends Control
class_name GadgetDockWidget
## Board 08 Panel 6 + Board 07 Panel 5 bottom-left dock:
## Circular vector Gadget Icon with live radial cooldown sweep, Outfit chip & STEALTH: HIDDEN badge!

var player_id: int = 1
var accent_color: Color = Color("#2CE6FF")
var gadget_id: int = 0
var gadget_name: String = "Holo Umbrella Shield"
var cooldown_ratio: float = 0.0
var shield_active: bool = false
var outfit_name: String = "Spy Coat"
var stealth_hidden: bool = false
var _time: float = 0.0

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw_gadget_icon(center: Vector2, gid: int, col: Color) -> void:
	match gid:
		0: # Holo Umbrella
			draw_arc(center + Vector2(0, 2), 11.0, PI, TAU, 16, col, 2.2)
			draw_line(center + Vector2(-11, 2), center + Vector2(11, 2), col, 1.5)
			draw_line(center + Vector2(0, -9), center + Vector2(0, 10), col, 2.0)
		1: # Boxing Glove
			draw_circle(center + Vector2(2, 0), 8.5, col)
			draw_rect(Rect2(center.x - 11, center.y - 4, 6, 8), col, true)
		2: # Magnetic Briefcase
			draw_arc(center, 8.5, PI * 0.5, PI * 1.5, 14, col, 2.6)
			draw_line(center + Vector2(0, -8.5), center + Vector2(8, -8.5), col, 2.6)
			draw_line(center + Vector2(0, 8.5), center + Vector2(8, 8.5), col, 2.6)
		3: # Holo Clone
			draw_circle(center + Vector2(-3, -5), 3.8, col)
			draw_rect(Rect2(center.x - 7, center.y, 8, 9), col, false, 1.8)
			draw_circle(center + Vector2(5, -4), 3.2, Color(col.r, col.g, col.b, 0.55))
		4: # Bounce Suit
			draw_circle(center, 10.0, Color(col.r, col.g, col.b, 0.35))
			draw_arc(center, 10.0, 0.0, TAU, 20, col, 2.2)
		_: # RC Decoy Bot
			draw_rect(Rect2(center.x - 7, center.y - 4, 14, 11), col, false, 2.0)
			draw_line(center + Vector2(0, -4), center + Vector2(0, -10), col, 1.8)
			draw_circle(center + Vector2(0, -10), 2.2, Color("#FF9F1C"))

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var c := Vector2(26, size.y * 0.5)
	var r := 21.0

	# Circular Gadget Slot + Radial Cooldown Arc
	draw_circle(c, r, Color(0.06, 0.09, 0.16, 0.92))
	var ring_col := Color("#2BFF88") if shield_active else accent_color
	draw_arc(c, r, 0.0, TAU, 32, Color(ring_col.r, ring_col.g, ring_col.b, 0.35), 2.0)
	if cooldown_ratio > 0.01:
		var ready_frac := 1.0 - cooldown_ratio
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * ready_frac, 28, Color("#FF9F1C"), 3.2)
	else:
		draw_arc(c, r, 0.0, TAU, 32, ring_col, 2.6)

	_draw_gadget_icon(c, gadget_id, ring_col if cooldown_ratio <= 0.01 else Color(0.6, 0.65, 0.75, 0.65))

	# Compact Dock Info Pill next to Gadget Circle
	var card_r := Rect2(54, 4, 290, size.y - 8)
	draw_rect(card_r, Color(0.06, 0.09, 0.16, 0.86), true)
	draw_rect(card_r, Color(accent_color.r, accent_color.g, accent_color.b, 0.55), false, 1.5)

	if font:
		var g_key := "[E]" if player_id == 1 else "[/]"
		var t_key := "[T]" if player_id == 1 else "[B]"
		var o_key := "[Q]" if player_id == 1 else "[,]"
		var cd_txt := (" (%.1fs)" % (cooldown_ratio * 3.0)) if cooldown_ratio > 0.01 else " READY"
		draw_string(font, Vector2(62, 21), "%s %s%s" % [g_key, gadget_name, cd_txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#FFFFFF"))
		draw_string(font, Vector2(62, 37), "%s %s   •   %s Plant Trap" % [o_key, outfit_name, t_key], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.84, 0.96, 0.9))

	# Board 07 Panel 5 glowing "STEALTH: 100% (HIDDEN)" callout badge when cloaked/wardrobe!
	if stealth_hidden:
		var pulse := 0.7 + 0.3 * absf(sin(_time * 7.0))
		var sr := Rect2(352, 8, 152, size.y - 16)
		draw_rect(sr, Color(0.05, 0.25, 0.20, 0.92), true)
		draw_rect(sr, Color(0.17, 1.0, 0.55, pulse), false, 2.0)
		if font:
			draw_string(font, Vector2(361, 29), "◉ STEALTH: HIDDEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#2BFF88"))
