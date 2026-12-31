extends Control
class_name HeistSlotsWidget
## Visual 5-badge Heist Dossier strip replacing plain ASCII bracket text.

var has_case: bool = false
var collected_codes: Array[String] = []
var coop_shared_mode: bool = false
var boss_blocks_extract: bool = false
var _pulse_t: float = 0.0

const SLOT_DEFS := [
	{"code": "CASE", "label": "CASE", "col": "#FF9F1C"},
	{"code": "M", "label": "FILM", "col": "#2CE6FF"},
	{"code": "K", "label": "CARD", "col": "#FFD080"},
	{"code": "D", "label": "RING", "col": "#FF2FA6"},
	{"code": "C", "label": "CODE", "col": "#2BFF88"},
]

func update_slots(items: Array[String], carrying_case: bool) -> void:
	collected_codes = items.duplicate()
	has_case = carrying_case
	queue_redraw()

func _process(delta: float) -> void:
	_pulse_t += delta
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var x := 0.0
	var slot_w := 50.0
	var slot_h := size.y
	var gap := 5.0

	for def in SLOT_DEFS:
		var code: String = def["code"]
		var active := has_case if code == "CASE" else collected_codes.has(code)
		var col := Color(def["col"])
		var r := Rect2(x, 0, slot_w, slot_h)

		var bg := Color(col.r, col.g, col.b, 0.24) if active else Color(0.06, 0.09, 0.14, 0.85)
		var border := col if active else Color(0.30, 0.36, 0.48, 0.55)
		draw_rect(r, bg, true)
		draw_rect(r, border, false, 2.0 if active else 1.0)

		# Mini vector icon on left of badge
		var ic := Vector2(x + 10, slot_h * 0.5)
		if code == "CASE":
			draw_rect(Rect2(ic.x - 5, ic.y - 3, 10, 7), border, active)
			draw_line(Vector2(ic.x - 2, ic.y - 5), Vector2(ic.x + 2, ic.y - 5), border, 1.5)
		elif code == "M":
			draw_circle(ic, 4.5, border if active else border.darkened(0.1))
			draw_circle(ic, 1.6, Color("#0A0E17"))
		elif code == "K":
			draw_rect(Rect2(ic.x - 5, ic.y - 3.5, 10, 7), border, false, 1.5)
			draw_line(Vector2(ic.x - 3, ic.y), Vector2(ic.x + 3, ic.y), border, 1.5)
		elif code == "D":
			draw_arc(ic, 4.2, 0.0, TAU, 14, border, 1.8)
		else:
			draw_rect(Rect2(ic.x - 4, ic.y - 1, 8, 6), border, active)
			draw_arc(Vector2(ic.x, ic.y - 1), 2.8, PI, TAU, 10, border, 1.4)

		if font:
			var txt: String = def["label"]
			var tcol := Color("#FFFFFF") if active else Color(0.58, 0.65, 0.76, 0.75)
			draw_string(font, Vector2(x + 19, slot_h * 0.5 + 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)
		x += slot_w + gap

	# Pulsing status pill once all 5 heist items are secured!
	if has_case and collected_codes.size() >= 4:
		var glow := 0.65 + 0.35 * absf(sin(_pulse_t * 8.0))
		var pr := Rect2(x + 2, 0, 88, slot_h)
		if boss_blocks_extract:
			draw_rect(pr, Color(0.95, 0.35, 0.12, 0.32 * glow + 0.2), true)
			draw_rect(pr, Color("#FF5E1A"), false, 2.0)
			if font:
				draw_string(font, Vector2(x + 11, slot_h * 0.5 + 4), "⚔ BOSS!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#FFD080"))
		else:
			draw_rect(pr, Color(0.10, 0.85, 0.45, 0.32 * glow + 0.2), true)
			draw_rect(pr, Color("#2BFF88"), false, 2.0)
			if font:
				draw_string(font, Vector2(x + 9, slot_h * 0.5 + 4), "★ EXTRACT!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#2BFF88"))
