extends Control
class_name TouchControlsOverlay

var target_spy: SpyController

func bind_spy(spy: SpyController, accent: Color) -> void:
	target_spy = spy
	for child: Node in get_children():
		child.queue_free()

	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 10.0
	row.offset_right = -10.0
	row.offset_top = -54.0
	row.offset_bottom = -10.0
	row.add_theme_constant_override("separation", 5)
	add_child(row)

	_make_hold_btn(row, "◀", Vector2(-1, 0), accent)
	_make_hold_btn(row, "▲", Vector2(0, -1), accent)
	_make_hold_btn(row, "▼", Vector2(0, 1), accent)
	_make_hold_btn(row, "▶", Vector2(1, 0), accent)
	_make_toggle_btn(row, "SNK", Color("#2BFF88"))
	_make_tap_btn(row, "JMP", accent, func() -> void:
		if target_spy != null:
			target_spy.trigger_jump_action()
	)
	_make_tap_btn(row, "DSH", Color("#FFD080"), func() -> void:
		if target_spy != null:
			target_spy.trigger_dash_action()
	)
	_make_tap_btn(row, "TRP", Color("#FF9F1C"), func() -> void:
		if target_spy != null:
			target_spy.trap_placer.plant_trap(target_spy)
	)
	_make_tap_btn(row, "USE", accent, func() -> void:
		if target_spy != null:
			target_spy._try_interact()
	)
	_make_tap_btn(row, "GDG", accent, func() -> void:
		if target_spy != null:
			target_spy.gadget_system.activate(target_spy)
	)
	_make_tap_btn(row, "WHL", accent, func() -> void:
		if target_spy != null:
			target_spy.gadget_system.cycle_gadget()
	)
	_make_tap_btn(row, "FIT", accent, func() -> void:
		if target_spy != null:
			target_spy.disguise_system.cycle_disguise()
	)

func _style_btn(btn: Button, col: Color) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.18, 0.84)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	btn.custom_minimum_size = Vector2(44, 40)

func _make_toggle_btn(parent: Node, txt: String, col: Color) -> void:
	var b: Button = Button.new()
	b.text = txt
	b.toggle_mode = true
	_style_btn(b, col)
	b.toggled.connect(func(on: bool) -> void:
		if target_spy != null:
			target_spy.touch_sneak_override = on
	)
	parent.add_child(b)

func _make_hold_btn(parent: Node, txt: String, dir: Vector2, col: Color) -> void:
	var b: Button = Button.new()
	b.text = txt
	_style_btn(b, col)
	b.button_down.connect(func() -> void:
		if target_spy != null:
			target_spy.touch_move_override = dir
	)
	b.button_up.connect(func() -> void:
		if target_spy != null:
			target_spy.touch_move_override = Vector2.ZERO
	)
	parent.add_child(b)

func _make_tap_btn(parent: Node, txt: String, col: Color, cb: Callable) -> void:
	var b: Button = Button.new()
	b.text = txt
	_style_btn(b, col)
	b.pressed.connect(cb)
	parent.add_child(b)
