extends Node
class_name V15ProofCapture
## Captures 6 real 1280x720 rendered OpenGL3 PNG proof screenshots covering the Main Menu,
## all 5 Visual Playgrounds, Disguises, Gadget Wheel, Dash, Radio Banter & Ch 5 Overlord Boss!

var _out_dir: String = ""

func run_capture(director: Node, out_dir: String) -> void:
	_out_dir = out_dir
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var split: SplitScreenManager = director.get_node_or_null("SplitScreenManager") as SplitScreenManager
	var cyan: SpyController = director.get_node_or_null("Actors/CyanAgent") as SpyController
	var magenta: SpyController = director.get_node_or_null("Actors/MagentaRival") as SpyController
	var boss: GeneralClockworkBoss = director.get_node_or_null("Actors/GeneralClockwork") as GeneralClockworkBoss
	var match_mgr: MatchManager = director.get_node_or_null("MatchManager") as MatchManager
	var overlay: MatchOverlayUI = director.get_node_or_null("MatchOverlayUI") as MatchOverlayUI
	var p1_hud: HUDSplitScreen = split.get_p1_hud() as HUDSplitScreen if split != null else null
	var story_comm: StoryCommUI = director.get_node_or_null("StoryCommUI") as StoryCommUI
	var env_b: HotelEnvironmentBuilder = director.get_node_or_null("HotelGeometry") as HotelEnvironmentBuilder

	# 1. Main Menu Story Hub
	if story_comm != null:
		story_comm.close_sequence()
	var menu_packed: PackedScene = load("res://scenes/ui/main_menu.tscn") as PackedScene
	var menu_layer: CanvasLayer = CanvasLayer.new()
	menu_layer.layer = 50
	var menu_node: Control = menu_packed.instantiate() as Control
	menu_layer.add_child(menu_node)
	director.add_child(menu_layer)
	await _wait_frames(5)
	await _save_png("01_main_menu_story_hub.png")
	menu_layer.queue_free()
	await _wait_frames(3)

	# 2. CH 01: Hotel Havoc (2P Story Co-Op Vertical Split + Centered Radial Wheel + Shared Objective Bar)
	if match_mgr != null:
		match_mgr.start_match(MatchManager.MatchMode.LOCAL_COOP)
	director.call("load_stage", 0, false)
	if story_comm != null:
		story_comm.close_sequence()
	if split != null:
		split.apply_layout(SplitScreenManager.LayoutMode.SPLIT_VERTICAL)
	if cyan != null:
		cyan.global_position = Vector3(-4.2, 0.1, 4.6)
		cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.TINY_TUX)
		cyan.set_carrying_master_case(true)
	if magenta != null:
		magenta.global_position = Vector3(4.2, 0.1, 4.6)
		magenta.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.OVERLOADED_BELLHOP)
	if p1_hud != null and p1_hud.gadget_wheel != null:
		p1_hud.gadget_wheel.flash_wheel(1)
	if story_comm != null:
		story_comm.show_banter("Q-BYTE", Color("#FFD080"), "2P Story Co-Op! Grab [CASE] + 4 safes together — zero friendly fire!", true)
	await _wait_frames(10)
	await _save_png("02_ch01_hotel_havoc_splitscreen.png")

	# 3. CH 02: Clockwork Underlab (Reactor Core + Tesla + Hover-Drone + Dash + Espresso Boost)
	director.call("load_stage", 1, false)
	if split != null:
		split.apply_layout(SplitScreenManager.LayoutMode.SPLIT_VERTICAL)
	if cyan != null:
		cyan.global_position = Vector3(-3.5, 0.1, 3.8)
		cyan.speed_boost_timer = 4.0
		cyan.trigger_dash_action(Vector3(1.0, 0.0, -0.3))
	if magenta != null:
		magenta.global_position = Vector3(4.2, 0.1, 3.8)
		magenta.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.LAMP_STEALTH)
	await _wait_frames(10)
	await _save_png("03_ch02_clockwork_underlab.png")

	# 4. CH 03: Neon Orient Express (2P Co-Op Horizontal Split + Parallax Spires + High-Five Boost)
	director.call("load_stage", 2, false)
	if split != null:
		split.apply_layout(SplitScreenManager.LayoutMode.SPLIT_HORIZONTAL)
	if cyan != null:
		cyan.global_position = Vector3(-2.5, 0.1, 4.2)
		cyan.heal_spy(20.0, 2.5)
	if magenta != null:
		magenta.global_position = Vector3(2.8, 0.1, 4.2)
		magenta.heal_spy(20.0, 2.5)
	if story_comm != null:
		story_comm.show_banter("MAGENTA RIVAL", Color("#FF2FA6"), "Co-Op High-Five! +20 HP & turbo espresso speed!", true)
	await _wait_frames(10)
	await _save_png("04_ch03_neon_orient_express.png")

	# 5. CH 04: Funhouse Mirage (Ferris Wheel + Carousel + Bumpers)
	director.call("load_stage", 3, false)
	if split != null:
		split.apply_layout(SplitScreenManager.LayoutMode.SINGLE_PLAYER)
	if cyan != null:
		cyan.global_position = Vector3(-2.0, 0.1, 4.8)
		cyan.disguise_system.set_disguise(DisguiseSystem.DisguiseKind.NONE)
	if story_comm != null:
		story_comm.show_banter("MAGENTA RIVAL", Color("#FF2FA6"), "Bounce off the Carnival Bumpers for +25 Style!", true)
	await _wait_frames(10)
	await _save_png("05_ch04_funhouse_mirage.png")

	# 6. CH 05: Aegis Sky-Vault HQ (Act 2 Boss Showdown — Mk.II Golden Overlord + Shared Intel!)
	director.call("load_stage", 4, false)
	if split != null:
		split.apply_layout(SplitScreenManager.LayoutMode.SPLIT_VERTICAL)
	if cyan != null:
		cyan.global_position = Vector3(-4.5, 0.1, 5.2)
		cyan.set_carrying_master_case(true)
		cyan.give_intel_item("M")
		cyan.give_intel_item("K")
	if magenta != null:
		magenta.global_position = Vector3(4.5, 0.1, 5.2)
		magenta.give_intel_item("D")
		magenta.give_intel_item("C")
	if env_b != null:
		env_b.set_escape_chopper_ready(true)
	if match_mgr != null:
		match_mgr.trigger_climax()
	if boss != null:
		boss.take_overload_hit(180.0) # Show Phase 2 Overdrive!
	if overlay != null:
		overlay.update_boss_bar(true, boss.hp, boss.max_hp, 2)
	await _wait_frames(12)
	await _save_png("06_ch05_aegis_hq_boss_overlord.png")

	print("[V16 PROOF CAPTURE] Completed all 6 screenshots -> ", _out_dir)
	get_tree().quit(0)

func _wait_frames(count: int) -> void:
	for _i: int in range(count):
		await RenderingServer.frame_post_draw

func _save_png(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = _out_dir.path_join(filename)
	var err: Error = img.save_png(path)
	print("[V16 SHOT] ", filename, " -> ", "OK" if err == OK else "ERR=%d" % err, " (", img.get_width(), "x", img.get_height(), ")")
