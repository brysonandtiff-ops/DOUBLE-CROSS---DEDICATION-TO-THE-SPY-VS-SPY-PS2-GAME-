extends Node
class_name ScreenshotTestRunner
## Automated in-engine Godot 4.x screenshot & smoke-test suite.
## Press [F12] for an instant PNG capture, or [F9] (or pass --screenshots) to auto-capture
## all 4 Slice 1 test states into user://screenshots/.

var _running_suite: bool = false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if ("--v15-proof-capture" in args) or ("--v16-proof-capture" in args):
		var out_dir: String = ProjectSettings.globalize_path("user://v15_proof")
		for a: String in args:
			if a.begins_with("--proof-out="):
				out_dir = a.substr("--proof-out=".length())
		var cap: V15ProofCapture = V15ProofCapture.new()
		get_parent().add_child.call_deferred(cap)
		cap.run_capture.call_deferred(get_parent(), out_dir)
		return
	if "--screenshots" in args:
		call_deferred("run_full_suite")

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("capture_screenshot"):
		save_frame("manual_%d.png" % Time.get_ticks_msec())
	if Input.is_action_just_pressed("run_screenshot_suite") and not _running_suite:
		run_full_suite()

func save_frame(filename: String) -> String:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out_path := "user://screenshots/" + filename
	img.save_png(out_path)
	print("[SCREENSHOT SAVED] ", ProjectSettings.globalize_path(out_path))
	return out_path

func run_full_suite() -> void:
	_running_suite = true
	var root := get_parent()
	var split := root.get_node_or_null("SplitScreenManager")
	var match_mgr := root.get_node_or_null("MatchManager")
	var cyan := root.get_node_or_null("Actors/CyanAgent")
	var magenta := root.get_node_or_null("Actors/MagentaRival")
	var p1_hud := root.get_node_or_null("SplitScreenManager/SplitHUDLayer/P1HUD")
	if p1_hud == null:
		p1_hud = root.get_node_or_null("SplitScreenManager/SplitContainer/P1Container/P1HUD")

	# Shot 1: 2P Vertical Split-Screen Start
	if split and split.has_method("apply_layout"):
		split.apply_layout(0)
	await get_tree().create_timer(0.35).timeout
	await save_frame("01_vertical_split_hud.png")

	# Shot 2: 2P Horizontal Split-Screen + Lamp Stealth Cloak
	if cyan and cyan.get("disguise_system"):
		cyan.disguise_system.set_disguise(3)
	if split and split.has_method("apply_layout"):
		split.apply_layout(1)
	await get_tree().create_timer(0.35).timeout
	await save_frame("02_horizontal_split_stealth.png")

	# Shot 3: Radial Gadget Wheel + Full 5-Slot Heist Dossier + Escape Chopper
	if split and split.has_method("apply_layout"):
		split.apply_layout(0)
	if cyan:
		cyan.set_carrying_master_case(true)
		for code in ["M", "K", "D", "C"]:
			cyan.give_intel_item(code)
	if p1_hud and p1_hud.get("gadget_wheel"):
		p1_hud.gadget_wheel.flash_wheel(1)
	await get_tree().create_timer(0.45).timeout
	await save_frame("03_gadget_wheel_and_chopper_ready.png")

	# Shot 4: General Clockwork Mech-Boss Lockdown Climax
	if match_mgr:
		match_mgr.emit_signal("final_minute_climax")
	if magenta and magenta.has_method("apply_trap_stun"):
		magenta.apply_trap_stun(1.4, Vector3(0, 6, 0), 20.0)
	await get_tree().create_timer(0.45).timeout
	await save_frame("04_boss_lockdown_climax.png")

	_running_suite = false
	if "--quit-after-screenshots" in OS.get_cmdline_user_args():
		get_tree().quit()
