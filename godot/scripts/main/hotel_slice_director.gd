extends Node3D

@onready var match_manager: MatchManager = $MatchManager
@onready var light_controller: LightingMoodController = $LightingMoodController
@onready var juice: JuiceManager = $JuiceManager
@onready var env_builder: HotelEnvironmentBuilder = $HotelGeometry
@onready var split_manager: SplitScreenManager = $SplitScreenManager
@onready var overlay_ui: MatchOverlayUI = $MatchOverlayUI
@onready var cyan_spy: SpyController = $Actors/CyanAgent
@onready var magenta_spy: SpyController = $Actors/MagentaRival
@onready var guard: RobotGuardAI = $Actors/RobotGuard
@onready var boss: GeneralClockworkBoss = $Actors/GeneralClockwork
@onready var master_case: IntelObjective = $Objectives/MasterBriefcase
var p1_hud: HUDSplitScreen
var p2_hud: HUDSplitScreen

var story_comm: StoryCommUI
var mezz_drone: RobotGuardAI
var _pre_blackout_mood: LightingMoodController.Mood = LightingMoodController.Mood.GOLDEN_GALA
var _active_chapter: Dictionary = {}
var _boss_defeated_this_round: bool = false

func _is_automated_boot() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var args: PackedStringArray = OS.get_cmdline_user_args()
	return ("--sire-record" in args) or ("--horizon-test" in args) or ("--v15-proof-capture" in args) or ("--v16-proof-capture" in args) or ("--screenshots" in args) or ("--skip-menu" in args)

func _ready() -> void:
	if not _is_automated_boot() and not GameSession.launched_from_menu:
		GameSession.call_deferred("open_menu")
		return

	p1_hud = split_manager.get_p1_hud() as HUDSplitScreen
	p2_hud = split_manager.get_p2_hud() as HUDSplitScreen

	if GameSession.input_swap_requested:
		GameSession.input_swap_requested = false
		var tm: Node = get_node_or_null("HorizonTogetherMatrix")
		if tm != null and tm.has_method("swap_input_slots"):
			tm.call("swap_input_slots")

	story_comm = StoryCommUI.new()
	story_comm.name = "StoryCommUI"
	add_child(story_comm)

	_spawn_mezzanine_hover_drone()

	split_manager.p1_target = cyan_spy
	split_manager.p2_target = magenta_spy

	p1_hud.radar.owner_spy = cyan_spy
	p1_hud.radar.rival_spy = magenta_spy
	p1_hud.radar.intel_node = master_case
	p1_hud.radar.guard_node = guard
	p1_hud.radar.boss_node = boss
	p1_hud.touch_overlay.bind_spy(cyan_spy, Color("#2CE6FF"))

	p2_hud.radar.owner_spy = magenta_spy
	p2_hud.radar.rival_spy = cyan_spy
	p2_hud.radar.intel_node = master_case
	p2_hud.radar.guard_node = guard
	p2_hud.radar.boss_node = boss
	p2_hud.touch_overlay.bind_spy(magenta_spy, Color("#FF2FA6"))

	cyan_spy.gadget_system.set_gadget_by_id(GameSession.p1_start_gadget)
	magenta_spy.gadget_system.set_gadget_by_id(GameSession.p2_start_gadget)
	cyan_spy.disguise_system.set_disguise(GameSession.p1_start_disguise as DisguiseSystem.DisguiseKind)
	magenta_spy.disguise_system.set_disguise(GameSession.p2_start_disguise as DisguiseSystem.DisguiseKind)
	p1_hud.set_gadget(cyan_spy.gadget_system.get_equipped_name())
	p2_hud.set_gadget(magenta_spy.gadget_system.get_equipped_name())

	cyan_spy.health_changed.connect(func(_id: int, hp: float) -> void: p1_hud.set_health(hp))
	magenta_spy.health_changed.connect(func(_id: int, hp: float) -> void: p2_hud.set_health(hp))
	cyan_spy.spy_dashed.connect(func(_id: int, pos: Vector3) -> void:
		juice.play_sfx("dash")
		juice.spawn_popup(pos, "WHOOSH!", Color("#2CE6FF"))
		_say_banter("dash_dodge")
	)
	magenta_spy.spy_dashed.connect(func(_id: int, pos: Vector3) -> void:
		juice.play_sfx("dash")
		juice.spawn_popup(pos, "WHOOSH!", Color("#FF2FA6"))
	)
	cyan_spy.inventory_changed.connect(func(_id: int, items: Array[String], has_c: bool) -> void:
		p1_hud.set_inventory(items, has_c)
		_check_chopper_summon()
	)
	magenta_spy.inventory_changed.connect(func(_id: int, items: Array[String], has_c: bool) -> void:
		p2_hud.set_inventory(items, has_c)
		_check_chopper_summon()
	)

	cyan_spy.intel_dropped.connect(_spawn_dropped_intel)
	magenta_spy.intel_dropped.connect(_spawn_dropped_intel)
	cyan_spy.master_case_dropped.connect(func(_id: int, pos: Vector3) -> void:
		master_case.drop_at(pos)
		juice.spawn_popup(pos, "MASTER BRIEFCASE DROPPED!", Color("#FF9F1C"))
		_check_chopper_summon()
	)
	magenta_spy.master_case_dropped.connect(func(_id: int, pos: Vector3) -> void:
		master_case.drop_at(pos)
		juice.spawn_popup(pos, "MASTER BRIEFCASE DROPPED!", Color("#FF9F1C"))
		_check_chopper_summon()
	)

	master_case.master_case_picked_up.connect(func(pid: int, pos: Vector3) -> void:
		match_manager.add_score(pid, 150)
		juice.play_sfx("intel")
		juice.spawn_shockwave(pos, Color("#FF9F1C"), 2.8)
		juice.spawn_confetti(pos, Color("#FF9F1C"))
		juice.spawn_popup(pos, "GOT MASTER BRIEFCASE!", Color("#FF9F1C"))
		_check_chopper_summon()
	)

	cyan_spy.trap_hit.connect(func(_id: int, pos: Vector3) -> void:
		match_manager.record_stat(1, "hits_taken")
		p1_hud.show_trap_alert("! BOING ! TRAP HIT!")
		split_manager.add_camera_shake(1, 0.42)
		juice.play_sfx("boing")
		juice.trigger_hitstop(0.035)
		juice.spawn_popup(pos, "! BOING !", Color("#2CE6FF"))
		juice.spawn_confetti(pos, Color("#2CE6FF"))
	)
	magenta_spy.trap_hit.connect(func(_id: int, pos: Vector3) -> void:
		match_manager.record_stat(2, "hits_taken")
		p2_hud.show_trap_alert("! BOING ! TRAP HIT!")
		split_manager.add_camera_shake(2, 0.42)
		juice.play_sfx("boing")
		juice.trigger_hitstop(0.035)
		juice.spawn_popup(pos, "! WHOOPS !", Color("#FF2FA6"))
		juice.spawn_confetti(pos, Color("#FF2FA6"))
	)

	if cyan_spy.interact_area.has_signal("rival_bumped"):
		cyan_spy.interact_area.connect("rival_bumped", func(_a: Node3D, v: Node3D) -> void:
			juice.play_sfx("bounce")
			juice.spawn_shockwave(v.global_position, Color("#2CE6FF"), 2.2)
		)
	if cyan_spy.interact_area.has_signal("coop_high_five"):
		cyan_spy.interact_area.connect("coop_high_five", func(_a: Node3D, _b: Node3D, mid_pos: Vector3) -> void:
			GameSession.campaign_high_fives += 1
			match_manager.add_score(1, 50)
			match_manager.add_score(2, 50)
			juice.play_sfx("intel")
			juice.spawn_shockwave(mid_pos, Color("#2BFF88"), 3.0)
			juice.spawn_confetti(mid_pos, Color("#FFD080"))
			juice.spawn_popup(mid_pos + Vector3(0.0, 0.8, 0.0), "CO-OP HIGH-FIVE! +20 HP!", Color("#2BFF88"))
			p1_hud.show_trap_alert("HIGH-FIVE! +20 HP & BOOST!")
			p2_hud.show_trap_alert("HIGH-FIVE! +20 HP & BOOST!")
			_say_banter("high_five")
		)
	if magenta_spy.interact_area.has_signal("rival_bumped"):
		magenta_spy.interact_area.connect("rival_bumped", func(_a: Node3D, v: Node3D) -> void:
			juice.play_sfx("bounce")
			juice.spawn_shockwave(v.global_position, Color("#FF2FA6"), 2.2)
		)

	cyan_spy.trap_placer.trap_planted.connect(func(_id: int, lbl: String, pos: Vector3) -> void:
		match_manager.record_stat(1, "rigged")
		juice.play_sfx("snap")
		juice.spawn_popup(pos, "ARMED: " + lbl, Color("#2CE6FF"))
	)
	magenta_spy.trap_placer.trap_planted.connect(func(_id: int, lbl: String, pos: Vector3) -> void:
		match_manager.record_stat(2, "rigged")
		juice.play_sfx("snap")
		juice.spawn_popup(pos, "ARMED: " + lbl, Color("#FF2FA6"))
	)

	cyan_spy.disguise_system.disguise_changed.connect(func(_k: int, lbl: String) -> void:
		p1_hud.set_disguise(lbl)
		juice.spawn_popup(cyan_spy.global_position, lbl.to_upper(), Color("#2CE6FF"))
	)
	magenta_spy.disguise_system.disguise_changed.connect(func(_k: int, lbl: String) -> void:
		p2_hud.set_disguise(lbl)
		juice.spawn_popup(magenta_spy.global_position, lbl.to_upper(), Color("#FF2FA6"))
	)

	cyan_spy.gadget_system.gadget_activated.connect(func(k: int, g: String, _u: Node3D) -> void:
		p1_hud.set_gadget(g)
		juice.play_sfx("punch" if k == 1 else ("magnet" if k == 2 else ("bounce" if k == 4 else "passage")))
		juice.spawn_popup(cyan_spy.global_position, g.to_upper(), Color("#2CE6FF"))
	)
	cyan_spy.gadget_system.gadget_cycled.connect(func(idx: int, g: String) -> void: p1_hud.set_gadget(g, idx))
	magenta_spy.gadget_system.gadget_activated.connect(func(k: int, g: String, _u: Node3D) -> void:
		p2_hud.set_gadget(g)
		juice.play_sfx("punch" if k == 1 else ("magnet" if k == 2 else ("bounce" if k == 4 else "passage")))
		juice.spawn_popup(magenta_spy.global_position, g.to_upper(), Color("#FF2FA6"))
	)
	magenta_spy.gadget_system.gadget_cycled.connect(func(idx: int, g: String) -> void: p2_hud.set_gadget(g, idx))

	for node: Node in $HeistFixtures.get_children():
		if node is SearchableSafe:
			var safe: SearchableSafe = node as SearchableSafe
			safe.safe_looted.connect(func(spy: Node3D, _code: String, title: String, pos: Vector3) -> void:
				var pid: int = int(spy.get("player_id")) if spy.get("player_id") != null else 1
				match_manager.record_stat(pid, "safes")
				match_manager.add_score(pid, 200)
				juice.play_sfx("intel")
				juice.spawn_shockwave(pos, Color("#2BFF88"), 2.4)
				juice.spawn_confetti(pos, Color("#2BFF88"))
				juice.spawn_popup(pos, "FOUND " + title + "!", Color("#2BFF88"))
				_say_banter("safe_loot")
			)
			safe.safe_rigged.connect(func(pid: int, pos: Vector3) -> void:
				match_manager.record_stat(pid, "rigged")
				juice.play_sfx("snap")
				var col: Color = Color("#2CE6FF") if pid == 1 else Color("#FF2FA6")
				juice.spawn_popup(pos, "SAFE BOOBY-TRAPPED!", col)
				_say_banter("safe_rig")
			)
			safe.safe_defused.connect(func(defuser: Node3D, pos: Vector3) -> void:
				var pid: int = int(defuser.get("player_id")) if defuser.get("player_id") != null else 1
				match_manager.record_stat(pid, "defused")
				match_manager.add_score(pid, 100)
				juice.play_sfx("defuse")
				juice.spawn_shockwave(pos, Color("#2CE6FF"), 2.0)
				juice.spawn_confetti(pos, Color("#2CE6FF"))
				juice.spawn_popup(pos, "TRAP DEFUSED +100!", Color("#2BFF88"))
				_say_banter("safe_defuse")
			)
			safe.safe_booby_triggered.connect(func(_victim: Node3D, planter_id: int, pos: Vector3) -> void:
				match_manager.add_score(planter_id, 150)
				juice.play_sfx("crash")
				juice.spawn_shockwave(pos, Color("#FF2FA6"), 3.0)
				juice.spawn_confetti(pos, Color("#FF2FA6"))
				juice.spawn_popup(pos, "KABOOM! RIGGED SAFE!", Color("#FF2FA6"))
			)
		elif node is HideWardrobe:
			var w: HideWardrobe = node as HideWardrobe
			w.spy_hid.connect(func(_s: Node3D, pos: Vector3) -> void:
				juice.play_sfx("passage")
				juice.spawn_popup(pos, "PEEKING IN WARDROBE...", Color("#2CE6FF"))
			)
			w.spy_exited.connect(func(_s: Node3D, pos: Vector3) -> void:
				juice.play_sfx("snap")
				juice.spawn_popup(pos, "POPPED OUT!", Color("#FF9F1C"))
			)
		elif node is CCTVTurret:
			var cam: CCTVTurret = node as CCTVTurret
			cam.camera_spotted_spy.connect(func(spy: Node3D, pos: Vector3) -> void:
				guard.summon_to_alarm(pos)
				if mezz_drone != null and mezz_drone.visible:
					mezz_drone.summon_to_alarm(pos)
				juice.play_sfx("alert")
				juice.spawn_popup(pos, "CCTV ALARM! GUARD SUMMONED!", Color("#FF2FA6"))
				if spy == cyan_spy:
					p1_hud.show_trap_alert("CCTV ALARM! HIDE OR DISGUISE!")
				else:
					p2_hud.show_trap_alert("CCTV ALARM! HIDE OR DISGUISE!")
			)

	env_builder.laundry_chute_used.connect(func(_spy: Node3D, exit_pos: Vector3) -> void:
		juice.play_sfx("boing")
		juice.spawn_confetti(exit_pos, Color("#FF2FA6"))
		juice.spawn_popup(exit_pos, "LAUNDRY CHUTE QUICK-CHANGE!", Color("#FF2FA6"))
	)
	env_builder.bumper_bounced.connect(func(spy: Node3D, pos: Vector3) -> void:
		var pid: int = int(spy.get("player_id")) if spy.get("player_id") != null else 1
		match_manager.add_score(pid, 25)
		juice.play_sfx("bumper")
		juice.spawn_shockwave(pos, Color("#FFE066"), 2.8)
		juice.spawn_popup(pos, "CARNIVAL BOING +25!", Color("#FFE066"))
	)
	env_builder.espresso_collected.connect(func(_spy: Node3D, pos: Vector3) -> void:
		juice.play_sfx("intel")
		juice.spawn_shockwave(pos, Color("#2BFF88"), 2.6)
		juice.spawn_popup(pos, "ESPRESSO +35 HP & BOOST!", Color("#2BFF88"))
	)
	env_builder.piano_played.connect(func(_spy: Node3D, pos: Vector3) -> void:
		guard.summon_to_alarm(pos)
		juice.play_sfx("dossier")
		juice.spawn_popup(pos, "JAZZ LURE! GUARD DISTRACTED!", Color("#2CE6FF"))
	)
	env_builder.vent_boosted.connect(func(_spy: Node3D, pos: Vector3) -> void:
		juice.play_sfx("bounce")
		juice.spawn_shockwave(pos, Color("#00E5FF"), 2.4)
		juice.spawn_popup(pos, "CRYO-VENT BOOST!", Color("#00E5FF"))
	)
	env_builder.train_brake_pulled.connect(func(_actor: Node3D, pos: Vector3) -> void:
		split_manager.add_camera_shake(1, 0.5)
		split_manager.add_camera_shake(2, 0.5)
		juice.play_sfx("crash")
		juice.spawn_popup(pos, "EMERGENCY BRAKE JOLT!", Color("#FF3B30"))
	)
	env_builder.dossier_collected.connect(func(spy: Node3D, lore_id: String, lore_title: String, pos: Vector3) -> void:
		var pid: int = int(spy.get("player_id")) if spy.get("player_id") != null else 1
		GameSession.campaign_dossiers_found += 1
		StoryCampaignData.unlock_lore(lore_id)
		match_manager.add_score(pid, 250)
		juice.play_sfx("dossier")
		juice.spawn_shockwave(pos, Color("#FFD080"), 3.2)
		juice.spawn_confetti(pos, Color("#FFD080"))
		juice.spawn_popup(pos, "LORE: " + lore_title.to_upper() + " +250!", Color("#FFD080"))
		_say_banter("dossier_found", true)
	)
	env_builder.boss_pad_triggered.connect(func(spy: Node3D, pos: Vector3) -> void:
		if boss.active_boss:
			var pid: int = int(spy.get("player_id")) if spy.get("player_id") != null else 1
			boss.take_overload_hit(80.0)
			match_manager.add_score(pid, 200)
			juice.play_sfx("hack")
			juice.spawn_shockwave(boss.global_position, Color("#2CE6FF"), 4.0)
			juice.spawn_confetti(pos, Color("#2CE6FF"))
			juice.spawn_popup(boss.global_position, "MECH OVERLOAD -80!", Color("#FF9F1C"))
	)
	env_builder.vault_hacked.connect(func(_actor: Node3D, pos: Vector3) -> void:
		juice.play_sfx("hack")
		juice.spawn_shockwave(pos, Color("#2CE6FF"), 2.4)
		juice.spawn_confetti(pos, Color("#2CE6FF"))
		juice.spawn_popup(pos, "VIP VAULT UNLOCKED (8s)!", Color("#2CE6FF"))
	)
	env_builder.blackout_triggered.connect(func(active: bool, pos: Vector3) -> void:
		if active:
			_pre_blackout_mood = light_controller.current_mood
			light_controller.apply_mood(LightingMoodController.Mood.BLACKOUT_ALERT)
			juice.play_sfx("blackout")
			juice.spawn_popup(pos, "10s HOTEL BLACKOUT! CCTV OFF!", Color("#FF9F1C"))
			p1_hud.show_trap_alert("BLACKOUT! CAMERAS & LASERS OFF!")
			p2_hud.show_trap_alert("BLACKOUT! CAMERAS & LASERS OFF!")
			_say_banter("blackout")
		else:
			light_controller.apply_mood(_pre_blackout_mood)
	)
	env_builder.extraction_entered.connect(func(spy: Node3D, pos: Vector3) -> void:
		var pid: int = int(spy.get("player_id")) if spy.get("player_id") != null else 1
		var ext_name: String = String(_active_chapter.get("extraction_name", "ESCAPE CHOPPER")).to_upper()
		if match_manager.match_mode == MatchManager.MatchMode.LOCAL_COOP:
			var union_items: Dictionary = {}
			for c: String in cyan_spy.carried_intel:
				union_items[c] = true
			for m: String in magenta_spy.carried_intel:
				union_items[m] = true
			var team_has_case: bool = cyan_spy.carrying_master_case or magenta_spy.carrying_master_case
			if team_has_case and union_items.size() >= 4:
				cyan_spy.state = SpyController.State.VICTORY
				magenta_spy.state = SpyController.State.VICTORY
				juice.spawn_confetti(pos, Color("#2BFF88"))
				match_manager.finish_match("CO-OP %s ESCAPE!" % ext_name)
			else:
				juice.spawn_popup(pos, "NEED [CASE] + ALL 4 TEAM INTEL!", Color("#FF9F1C"))
		else:
			if spy.has_method("is_ready_for_extraction") and bool(spy.call("is_ready_for_extraction")):
				if spy is SpyController:
					(spy as SpyController).state = SpyController.State.VICTORY
				juice.spawn_confetti(pos, Color("#2BFF88"))
				var who: String = "CYAN" if pid == 1 else "MAGENTA"
				match_manager.finish_match("%s ESCAPED VIA %s!" % [who, ext_name])
			else:
				juice.spawn_popup(pos, "NEED [CASE] + ALL 4 INTEL!", Color("#FF9F1C"))
	)
	env_builder.chandelier_dropped.connect(func(_actor: Node3D, impact: Vector3) -> void:
		juice.play_sfx("crash")
		juice.spawn_shockwave(impact, Color("#FF9F1C"), 4.2)
		split_manager.add_camera_shake(1, 0.55)
		split_manager.add_camera_shake(2, 0.55)
		juice.spawn_confetti(impact, Color("#FF9F1C"))
		juice.spawn_popup(impact, "CHANDELIER CRASH!", Color("#FF9F1C"))
	)
	env_builder.cart_launched.connect(func(_actor: Node3D, pos: Vector3) -> void:
		juice.play_sfx("passage")
		juice.spawn_popup(pos, "ROOM SERVICE INCOMING!", Color("#FF9F1C"))
	)
	env_builder.teleporter_used.connect(func(_spy: Node3D, glitched: bool, dest: Vector3) -> void:
		if glitched:
			juice.play_sfx("glitch")
			juice.spawn_confetti(dest, Color("#FF2FA6"))
			juice.spawn_popup(dest, "TELEPORT MALFUNCTION!", Color("#FF2FA6"))
		else:
			juice.play_sfx("passage")
			juice.spawn_shockwave(dest, Color("#2CE6FF"), 2.0)
			juice.spawn_popup(dest, "ZAP! TELEPORTED!", Color("#2CE6FF"))
	)

	match_manager.final_minute_climax.connect(func() -> void:
		boss.set_boss_enabled(true)
		juice.set_music_intensity(true)
		overlay_ui.update_boss_bar(true, boss.hp, boss.max_hp, 1)
		light_controller.apply_mood(LightingMoodController.Mood.LOCKDOWN_CRIMSON)
		split_manager.lockdown_fov_boost = 4.0
		juice.play_sfx("siren")
		split_manager.add_camera_shake(1, 0.45)
		split_manager.add_camera_shake(2, 0.45)
		var bname: String = boss.boss_display_name
		p1_hud.show_trap_alert("LOCKDOWN! %s DEPLOYED!" % bname)
		p2_hud.show_trap_alert("LOCKDOWN! %s DEPLOYED!" % bname)
		juice.spawn_popup(boss.global_position, "%s LOCKDOWN!" % bname, Color("#FF9F1C"))
		_say_banter("boss_spawn", true)
	)
	boss.boss_hp_changed.connect(func(cur: float, mx: float) -> void:
		overlay_ui.update_boss_bar(boss.active_boss, cur, mx, boss.current_phase)
	)
	boss.boss_phase_changed.connect(func(phase: int) -> void:
		if phase >= 2:
			overlay_ui.update_boss_bar(true, boss.hp, boss.max_hp, 2)
			juice.play_sfx("phase2")
			split_manager.add_camera_shake(1, 0.55)
			split_manager.add_camera_shake(2, 0.55)
			p1_hud.show_trap_alert("PHASE 2 OVERDRIVE! JUMP SHOCKWAVES!")
			p2_hud.show_trap_alert("PHASE 2 OVERDRIVE! JUMP SHOCKWAVES!")
			juice.spawn_popup(boss.global_position, "OVERDRIVE PHASE 2!", Color("#FF1E42"))
			_say_banter("boss_phase2", true)
	)
	boss.boss_defeated.connect(func(pos: Vector3) -> void:
		_boss_defeated_this_round = true
		GameSession.campaign_bosses_defeated += 1
		overlay_ui.update_boss_bar(false, 0.0, boss.max_hp, 1)
		juice.set_music_intensity(false)
		split_manager.lockdown_fov_boost = 0.0
		light_controller.apply_mood(LightingMoodController.Mood.GOLDEN_GALA)
		juice.play_sfx("crash")
		juice.spawn_shockwave(pos, Color("#2BFF88"), 5.0)
		juice.spawn_confetti(pos, Color("#2BFF88"))
		juice.spawn_popup(pos, "%s SCRAPPED +400!" % boss.boss_display_name, Color("#2BFF88"))
		match_manager.add_score(1, 400)
		match_manager.add_score(2, 400)
		_say_banter("boss_down", true)
		_check_chopper_summon()
	)

	for node: Node in $TrapsAndProps.get_children():
		if node.has_signal("prop_interacted"):
			node.connect("prop_interacted", func(_k: int, _actor: Node3D, pos: Vector3) -> void:
				juice.play_sfx("snap")
				juice.spawn_confetti(pos, Color("#B68B4C"))
				juice.spawn_popup(pos, "SMASH!", Color("#FF9F1C"))
			)
		if node.has_signal("trap_reclaimed"):
			node.connect("trap_reclaimed", func(reclaimer: Node3D, pos: Vector3) -> void:
				var pid: int = int(reclaimer.get("player_id")) if reclaimer.get("player_id") != null else 1
				match_manager.record_stat(pid, "defused")
				match_manager.add_score(pid, 75)
				juice.play_sfx("reclaim")
				juice.spawn_popup(pos, "TRAP RECLAIMED +75!", Color("#2BFF88"))
				_say_banter("trap_reclaim")
			)
	for node: Node in $HotelGeometry.get_children():
		if node.has_signal("passage_used"):
			node.connect("passage_used", func(_t: int, spy: Node3D) -> void:
				juice.play_sfx("passage")
				juice.spawn_popup(spy.global_position, "SECRET PASSAGE!", Color("#FF9F1C"))
			)

	guard.guard_alerted.connect(func(_g: Node3D, spy: Node3D) -> void:
		juice.play_sfx("alert")
		juice.spawn_popup(guard.global_position, "! INTRUDER !", Color("#FF9F1C"))
		if spy == cyan_spy:
			p1_hud.show_trap_alert("GUARD SPOTTED YOU!")
		else:
			p2_hud.show_trap_alert("GUARD SPOTTED YOU!")
	)

	light_controller.mood_applied.connect(func(m_name: String) -> void: overlay_ui.set_mood_label(m_name))

	overlay_ui.resume_requested.connect(func() -> void:
		if match_manager.state == MatchManager.MatchState.PAUSED:
			match_manager.toggle_pause()
	)
	overlay_ui.rematch_requested.connect(func() -> void:
		match_manager.start_match(match_manager.match_mode)
	)
	overlay_ui.next_chapter_requested.connect(func() -> void:
		if not advance_to_next_chapter():
			match_manager.start_match(match_manager.match_mode)
	)
	overlay_ui.replay_campaign_requested.connect(func() -> void:
		GameSession.reset_campaign_run()
		GameSession.story_campaign_active = true
		load_stage(0, true)
		match_manager.start_match(match_manager.match_mode)
	)
	overlay_ui.menu_requested.connect(func() -> void:
		GameSession.open_menu()
	)

	match_manager.mode_changed.connect(func(mode: int) -> void:
		_reset_heist_round()
		overlay_ui.show_pause(false)
		var is_coop: bool = (mode == MatchManager.MatchMode.LOCAL_COOP)
		p1_hud.set_coop_display_name(is_coop)
		p2_hud.set_coop_display_name(is_coop)
		if mode == MatchManager.MatchMode.SINGLE_PLAYER:
			magenta_spy.ai_controlled = true
			split_manager.apply_layout(SplitScreenManager.LayoutMode.SINGLE_PLAYER)
			overlay_ui.set_mode_label("1P STORY" if GameSession.story_campaign_active else "1P VS AI")
		elif is_coop:
			magenta_spy.ai_controlled = false
			split_manager.apply_layout(clampi(GameSession.preferred_split_layout, 0, 1) as SplitScreenManager.LayoutMode)
			overlay_ui.set_mode_label("2P STORY CO-OP" if GameSession.story_campaign_active else "2P CO-OP")
		else:
			magenta_spy.ai_controlled = false
			split_manager.apply_layout(clampi(GameSession.preferred_split_layout, 0, 1) as SplitScreenManager.LayoutMode)
			overlay_ui.set_mode_label("2P STORY RIVALRY" if GameSession.story_campaign_active else "2P VERSUS")
	)

	match_manager.state_changed.connect(func(st: int) -> void:
		if st == MatchManager.MatchState.PAUSED:
			overlay_ui.show_pause(true)
		elif st == MatchManager.MatchState.PLAYING:
			overlay_ui.show_pause(false)
	)
	match_manager.match_ended.connect(_on_match_ended)
	match_manager.combo_streak_changed.connect(func(pid: int, mult: int) -> void:
		var hud_ref: HUDSplitScreen = p1_hud if pid == 1 else p2_hud
		hud_ref.set_streak(mult)
		if mult >= 2:
			var spy_ref: SpyController = cyan_spy if pid == 1 else magenta_spy
			var c_col: Color = Color("#2CE6FF") if pid == 1 else Color("#FF2FA6")
			hud_ref.show_trap_alert("HEIST STREAK x%d! (+%d BONUS)" % [mult, (mult - 1) * 25])
			juice.spawn_popup(spy_ref.global_position + Vector3(0.0, 1.2, 0.0), "STREAK x%d!" % mult, c_col)
	)
	match_manager.score_updated.connect(func(pid: int, sc: int) -> void:
		if pid == 1:
			p1_hud.set_score(sc)
		else:
			p2_hud.set_score(sc)
	)
	match_manager.timer_tick.connect(func(sec: float) -> void:
		p1_hud.set_timer(sec)
		p2_hud.set_timer(sec)
	)

	# Launch initial selected chapter (0..4)
	call_deferred("load_stage", GameSession.selected_stage, true)

func _spawn_mezzanine_hover_drone() -> void:
	mezz_drone = RobotGuardAI.new()
	mezz_drone.name = "MezzanineHoverDrone"
	mezz_drone.patrol_speed = 3.1
	mezz_drone.chase_speed = 4.9
	mezz_drone.position = Vector3(-3.5, 2.9, -6.2)
	var wp_a: Marker3D = Marker3D.new()
	wp_a.position = Vector3(-6.8, 2.9, -6.2)
	$HotelGeometry.add_child(wp_a)
	var wp_b: Marker3D = Marker3D.new()
	wp_b.position = Vector3(5.6, 2.9, -6.2)
	$HotelGeometry.add_child(wp_b)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.25
	cs.shape = cap
	mezz_drone.add_child(cs)
	$Actors.add_child(mezz_drone)
	mezz_drone.waypoints = [mezz_drone.get_path_to(wp_a), mezz_drone.get_path_to(wp_b)]
	mezz_drone.visible = false
	mezz_drone.set_physics_process(false)

func _get_team_union_items() -> Array[String]:
	var seen: Dictionary = {}
	var out: Array[String] = []
	for c: String in cyan_spy.carried_intel:
		if not seen.has(c):
			seen[c] = true
			out.append(c)
	for m: String in magenta_spy.carried_intel:
		if not seen.has(m):
			seen[m] = true
			out.append(m)
	return out

func _is_team_intel_complete() -> bool:
	if match_manager.match_mode == MatchManager.MatchMode.LOCAL_COOP:
		var has_c: bool = cyan_spy.carrying_master_case or magenta_spy.carrying_master_case
		return has_c and _get_team_union_items().size() >= 4
	return cyan_spy.is_ready_for_extraction() or magenta_spy.is_ready_for_extraction()

func load_stage(stage_id: int, play_intro: bool = false) -> void:
	GameSession.selected_stage = clampi(stage_id, 0, StoryCampaignData.CHAPTERS.size() - 1)
	_active_chapter = StoryCampaignData.get_chapter(GameSession.selected_stage)
	env_builder.build_stage(GameSession.selected_stage)
	boss.configure_for_stage(
		GameSession.selected_stage,
		String(_active_chapter["boss_name"]),
		float(_active_chapter["boss_hp"])
	)
	overlay_ui.set_stage_label("%s: %s" % [String(_active_chapter["code"]), String(_active_chapter["title"])])
	overlay_ui.set_boss_name(String(_active_chapter["boss_name"]))
	var mood_idx: int = int(_active_chapter.get("default_mood", 1))
	light_controller.apply_mood(mood_idx as LightingMoodController.Mood, true)
	if mezz_drone != null:
		var use_drone: bool = GameSession.selected_stage >= 1
		mezz_drone.visible = use_drone
		mezz_drone.set_physics_process(use_drone)
		if use_drone:
			mezz_drone.reset_guard(Vector3(-3.5, 2.9, -6.2))
	_reset_heist_round()
	if play_intro and story_comm != null:
		story_comm.show_sequence(
			"%s — %s" % [String(_active_chapter["code"]), String(_active_chapter["title"])],
			_active_chapter.get("intro_beats", []),
			Callable(),
			GameSession.selected_stage
		)
	elif story_comm != null:
		story_comm.close_sequence()

func _build_campaign_finale_summary() -> String:
	var mins: int = int(GameSession.campaign_elapsed_sec) / 60
	var secs: int = int(GameSession.campaign_elapsed_sec) % 60
	var total_team: int = GameSession.campaign_total_p1 + GameSession.campaign_total_p2
	var mvp: String = "P1 VEX (CYAN)" if GameSession.campaign_safes_p1 > GameSession.campaign_safes_p2 else ("P2 ZARA (MAGENTA)" if GameSession.campaign_safes_p2 > GameSession.campaign_safes_p1 else "PERFECT TIE!")
	var goof: String = "P1 VEX" if GameSession.campaign_hits_p1 > GameSession.campaign_hits_p2 else ("P2 ZARA" if GameSession.campaign_hits_p2 > GameSession.campaign_hits_p1 else "BOTH EQUAL")
	return (
		"TEAM SCORE: %04d PTS  (Vex %04d  +  Zara %04d)   •   STARS: %d / 15\n" % [total_team, GameSession.campaign_total_p1, GameSession.campaign_total_p2, GameSession.campaign_stars_total]
		+ "PLAYTIME: %02d:%02d   •   BOSSES: %d   •   HIGH-FIVES: %d   •   DOSSIERS: %d / 5\n" % [mins, secs, GameSession.campaign_bosses_defeated, GameSession.campaign_high_fives, GameSession.campaign_dossiers_found]
		+ "SUPERLATIVES — Safe-Cracker MVP: %s   |   Stunt Magnet: %s" % [mvp, goof]
	)

func _on_match_ended(headline: String, sc: Dictionary, awards: String) -> void:
	juice.play_sfx("victory")
	juice.set_music_intensity(false)
	var p1_sc: int = int(sc.get(1, 0))
	var p2_sc: int = int(sc.get(2, 0))
	var top_score: int = (p1_sc + p2_sc) if match_manager.match_mode == MatchManager.MatchMode.LOCAL_COOP else maxi(p1_sc, p2_sc)
	var stars: int = 3 if top_score >= 1200 else (2 if top_score >= 650 else 1)
	StoryCampaignData.record_chapter_clear(GameSession.selected_stage, top_score, stars)
	GameSession.record_chapter_session_stats(
		p1_sc,
		p2_sc,
		stars,
		match_manager.stats.get(1, {}),
		match_manager.stats.get(2, {}),
		match_manager.elapsed_round_sec
	)
	var is_final: bool = GameSession.story_campaign_active and GameSession.selected_stage >= StoryCampaignData.CHAPTERS.size() - 1
	var finale_txt: String = _build_campaign_finale_summary() if is_final else ""
	var next_lbl: String = ""
	if GameSession.selected_stage + 1 < StoryCampaignData.CHAPTERS.size():
		var next_ch: Dictionary = StoryCampaignData.get_chapter(GameSession.selected_stage + 1)
		next_lbl = String(next_ch.get("title", ""))

	var show_card_cb: Callable = func() -> void:
		overlay_ui.show_victory(headline, sc, awards, stars, GameSession.story_campaign_active, is_final, finale_txt, next_lbl)

	if story_comm != null and GameSession.story_campaign_active and not _is_automated_boot():
		story_comm.show_sequence(
			"%s COMPLETE!" % String(_active_chapter.get("code", "CH 01")),
			_active_chapter.get("outro_beats", []),
			show_card_cb,
			GameSession.selected_stage
		)
	else:
		show_card_cb.call()

func _say_banter(event_key: String, force: bool = false) -> void:
	if story_comm == null:
		return
	var b: Dictionary = StoryCampaignData.pick_banter(event_key)
	if b.is_empty():
		return
	story_comm.show_banter(String(b["speaker"]), Color(String(b["accent"])), String(b["text"]), force)

func _check_chopper_summon() -> void:
	var intel_done: bool = _is_team_intel_complete()
	var ready: bool = intel_done
	if GameSession.story_campaign_active and not _is_automated_boot() and intel_done:
		if not boss.active_boss and not _boss_defeated_this_round:
			match_manager.trigger_climax()
			var b_taunt: String = String(_active_chapter.get("boss_banter", ""))
			if b_taunt != "" and story_comm != null:
				story_comm.show_banter(String(_active_chapter.get("boss_name", "BOSS")), Color("#FF5E1A"), b_taunt, true)
		ready = _boss_defeated_this_round or match_manager.time_remaining <= 25.0
	env_builder.set_escape_chopper_ready(ready)
	if ready:
		var ext_name: String = String(_active_chapter.get("extraction_name", "ESCAPE CHOPPER")).to_upper()
		juice.play_sfx("intel")
		p1_hud.show_trap_alert("%s LANDED ON MEZZANINE!" % ext_name)
		p2_hud.show_trap_alert("%s LANDED ON MEZZANINE!" % ext_name)
		_say_banter("chopper_ready", true)

func _spawn_dropped_intel(_pid: int, code: String, pos: Vector3) -> void:
	var drop_script: GDScript = load("res://scripts/world/dropped_intel_pickup.gd") as GDScript
	var drop: Area3D = Area3D.new()
	drop.set_script(drop_script)
	drop.set("item_code", code)
	$Objectives.add_child(drop)
	drop.global_position = pos
	drop.connect("dropped_intel_recovered", func(_spy: Node3D, rec_code: String, rpos: Vector3) -> void:
		juice.play_sfx("intel")
		juice.spawn_popup(rpos, "SNATCHED [" + rec_code + "] INTEL!", Color("#2BFF88"))
	)
	juice.spawn_popup(pos, "DROPPED [" + code + "] INTEL!", Color("#FF9F1C"))

func _reset_heist_round() -> void:
	_boss_defeated_this_round = false
	boss.set_boss_enabled(false)
	juice.set_music_intensity(false)
	overlay_ui.update_boss_bar(false, 0.0, boss.max_hp, 1)
	split_manager.lockdown_fov_boost = 0.0
	var mood_idx: int = int(_active_chapter.get("default_mood", 1)) if not _active_chapter.is_empty() else 1
	light_controller.apply_mood(mood_idx as LightingMoodController.Mood, true)
	env_builder.reset_environment()
	guard.reset_guard(Vector3(0.0, 0.1, 1.5))
	cyan_spy.reset_spy(Vector3(-4.8, 0.1, 5.8))
	magenta_spy.reset_spy(Vector3(4.8, 0.1, 5.8))
	master_case.reset_to_pedestal()
	p1_hud.set_health(100.0)
	p2_hud.set_health(100.0)
	p1_hud.set_streak(1)
	p2_hud.set_streak(1)
	for child: Node in $Objectives.get_children():
		if child != master_case:
			child.queue_free()
	for node: Node in $HeistFixtures.get_children():
		if node is SearchableSafe:
			(node as SearchableSafe).reset_safe()
		elif node is HideWardrobe:
			(node as HideWardrobe).eject_occupant(false)
	for prop: Node in $TrapsAndProps.get_children():
		if prop.has_method("reset_prop"):
			prop.call("reset_prop")

func advance_to_next_chapter() -> bool:
	if GameSession.next_campaign_stage():
		overlay_ui.center_card.visible = false
		match_manager.start_match(match_manager.match_mode)
		load_stage(GameSession.selected_stage, true)
		return true
	return false

func _update_spy_objective_arrow(spy: SpyController) -> void:
	if spy == null or spy.visual_builder == null:
		return
	if boss.active_boss:
		var pad_l: Vector3 = Vector3(-5.5, 0.1, 1.5)
		var pad_r: Vector3 = Vector3(5.5, 0.1, 1.5)
		var target_pad: Vector3 = pad_l if spy.global_position.distance_squared_to(pad_l) <= spy.global_position.distance_squared_to(pad_r) else pad_r
		spy.visual_builder.point_objective_arrow(target_pad, Color("#FF5E1A"))
		return
	var is_coop: bool = (match_manager.match_mode == MatchManager.MatchMode.LOCAL_COOP)
	var extract_ready: bool = _boss_defeated_this_round if (GameSession.story_campaign_active and not _is_automated_boot() and _is_team_intel_complete()) else ( _is_team_intel_complete() if is_coop else spy.is_ready_for_extraction() )
	if extract_ready and _is_team_intel_complete():
		spy.visual_builder.point_objective_arrow(Vector3(-5.8, 2.82, -6.4), Color("#2BFF88"))
		return
	var need_case: bool = (not (cyan_spy.carrying_master_case or magenta_spy.carrying_master_case)) if is_coop else (not spy.carrying_master_case)
	if need_case and master_case != null and master_case.visible:
		spy.visual_builder.point_objective_arrow(master_case.global_position, Color("#FF9F1C"))
		return
	var best_pos: Vector3 = Vector3.ZERO
	var best_d: float = 99999.0
	for s: Node in get_tree().get_nodes_in_group("searchable_safes"):
		var sn: Node3D = s as Node3D
		if sn != null and bool(sn.get("has_intel")):
			var d: float = spy.global_position.distance_squared_to(sn.global_position)
			if d < best_d:
				best_d = d
				best_pos = sn.global_position
	if best_d < 99999.0:
		spy.visual_builder.point_objective_arrow(best_pos, Color("#FFD080"))
	else:
		spy.visual_builder.point_objective_arrow(Vector3(-5.8, 2.82, -6.4), Color("#2BFF88"))

func _update_objective_and_shared_hud() -> void:
	var is_coop: bool = (match_manager.match_mode == MatchManager.MatchMode.LOCAL_COOP)
	var team_items: Array[String] = _get_team_union_items()
	var team_case: bool = cyan_spy.carrying_master_case or magenta_spy.carrying_master_case
	var boss_blocking: bool = GameSession.story_campaign_active and not _is_automated_boot() and boss.active_boss
	if is_coop:
		p1_hud.set_shared_slots_state(team_items, team_case, true, boss_blocking)
		p2_hud.set_shared_slots_state(team_items, team_case, true, boss_blocking)
	else:
		p1_hud.set_shared_slots_state(cyan_spy.carried_intel, cyan_spy.carrying_master_case, false, boss_blocking)
		p2_hud.set_shared_slots_state(magenta_spy.carried_intel, magenta_spy.carrying_master_case, false, boss_blocking)

	var ext_name: String = String(_active_chapter.get("extraction_name", "ESCAPE CHOPPER")).to_upper()
	if boss.active_boss:
		overlay_ui.set_objective_banner("ACT 2: DEFEAT %s! Hit Overload Pads or Punch with [E / /]!" % boss.boss_display_name, Color("#FF5E1A"))
	elif _is_team_intel_complete() and (_boss_defeated_this_round or not GameSession.story_campaign_active or _is_automated_boot() or match_manager.time_remaining <= 25.0):
		overlay_ui.set_objective_banner("ACT 3: ALL INTEL SECURED! Sprint to the %s on the Mezzanine!" % ext_name, Color("#2BFF88"))
	else:
		var safes_left: int = maxi(0, 4 - team_items.size()) if is_coop else maxi(0, 4 - cyan_spy.carried_intel.size())
		var case_txt: String = "Grab [CASE] + " if (not team_case if is_coop else not cyan_spy.carrying_master_case) else ""
		overlay_ui.set_objective_banner("ACT 1: %sLoot %d Safes (%d/4)" % [case_txt, safes_left, (team_items.size() if is_coop else cyan_spy.carried_intel.size())], Color("#FFD080"))

	# Anti-softlock emergency extraction rescue at <= 25s if intel complete during story mode
	if GameSession.story_campaign_active and not _is_automated_boot() and _is_team_intel_complete() and match_manager.time_remaining <= 25.0:
		env_builder.set_escape_chopper_ready(true)

	# Auto-sync keyboard vs gamepad hints from HorizonTogetherMatrix
	var tm: HorizonTogetherMatrix = get_node_or_null("HorizonTogetherMatrix") as HorizonTogetherMatrix
	if tm != null:
		p1_hud.set_control_hint_mode(tm.slot_1_device.begins_with("XBOX_PAD"))
		p2_hud.set_control_hint_mode(tm.slot_2_device.begins_with("XBOX_PAD"))

func _exit_tree() -> void:
	LowPolyMeshKit.clear_caches()

func _process(_delta: float) -> void:
	if match_manager != null and match_manager.state == MatchManager.MatchState.VICTORY and GameSession.story_campaign_active:
		if overlay_ui.can_accept_victory_shortcut() and Input.is_action_just_pressed("ui_accept"):
			advance_to_next_chapter()
			return
	if InputMap.has_action("toggle_music") and Input.is_action_just_pressed("toggle_music"):
		var on: bool = juice.toggle_music()
		p1_hud.show_trap_alert("MUSIC: ON" if on else "MUSIC: OFF")
	if InputMap.has_action("next_stage") and Input.is_action_just_pressed("next_stage"):
		var next_s: int = (GameSession.selected_stage + 1) % StoryCampaignData.CHAPTERS.size()
		load_stage(next_s, false)
		p1_hud.show_trap_alert("STAGE: %s" % String(_active_chapter["title"]))
	_update_spy_objective_arrow(cyan_spy)
	_update_spy_objective_arrow(magenta_spy)
	_update_objective_and_shared_hud()
	p1_hud.sync_live_spy_state(cyan_spy)
	p2_hud.sync_live_spy_state(magenta_spy)

const SLICE_SAVE_PATH: String = "user://double_cross_slice1_save.json"

func horizon_probe_move() -> bool:
	if cyan_spy == null:
		return false
	var start_x: float = cyan_spy.global_position.x
	cyan_spy.global_position.x += 0.25
	var moved: bool = not is_equal_approx(cyan_spy.global_position.x, start_x)
	cyan_spy.global_position.x = start_x
	return moved

func horizon_probe_interact() -> bool:
	return master_case != null and env_builder != null

func use_primary_mechanic() -> bool:
	if cyan_spy == null or cyan_spy.gadget_system == null:
		return false
	cyan_spy.gadget_system.cycle_gadget()
	return true

func horizon_probe_objective() -> bool:
	return match_manager != null and p1_hud != null and p2_hud != null

func horizon_probe_restart() -> bool:
	_reset_heist_round()
	return cyan_spy != null and is_equal_approx(cyan_spy.health, 100.0)

func save_game() -> bool:
	if not SLICE_SAVE_PATH.begins_with("user://"):
		return false
	var state: Dictionary = {
		"stage_id": GameSession.selected_stage,
		"mode": int(match_manager.match_mode) if match_manager != null else 0,
		"time_remaining": match_manager.time_remaining if match_manager != null else 180.0,
		"p1_score": int(match_manager.scores.get(1, 0)) if match_manager != null else 0,
		"p2_score": int(match_manager.scores.get(2, 0)) if match_manager != null else 0,
		"p1_hp": cyan_spy.health if cyan_spy != null else 100.0,
		"p2_hp": magenta_spy.health if magenta_spy != null else 100.0,
		"p1_intel": cyan_spy.carried_intel if cyan_spy != null else [],
		"p2_intel": magenta_spy.carried_intel if magenta_spy != null else [],
		"p1_case": cyan_spy.carrying_master_case if cyan_spy != null else false,
		"p2_case": magenta_spy.carrying_master_case if magenta_spy != null else false,
	}
	var raw_str: String = JSON.stringify(state)
	var safe_chars: PackedStringArray = PackedStringArray()
	for i: int in range(raw_str.length()):
		var c: int = raw_str.unicode_at(i)
		if c >= 32 or c == 9 or c == 10:
			safe_chars.append(char(c))
	var f: FileAccess = FileAccess.open(SLICE_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("".join(safe_chars))
	f.close()
	return true

func restore_progress() -> bool:
	if not SLICE_SAVE_PATH.begins_with("user://") or not FileAccess.file_exists(SLICE_SAVE_PATH):
		return false
	var f: FileAccess = FileAccess.open(SLICE_SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var content: String = f.get_as_text()
	f.close()
	if content.length() > 65536:
		return false
	var parsed: Variant = JSON.parse_string(content)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	if data.has("stage_id"):
		GameSession.selected_stage = clampi(int(data["stage_id"]), 0, StoryCampaignData.CHAPTERS.size() - 1)
	if match_manager != null:
		match_manager.match_mode = clampi(int(data.get("mode", 0)), 0, 2) as MatchManager.MatchMode
		match_manager.time_remaining = clampf(float(data.get("time_remaining", 180.0)), 0.0, 600.0)
		match_manager.scores[1] = maxi(0, int(data.get("p1_score", 0)))
		match_manager.scores[2] = maxi(0, int(data.get("p2_score", 0)))
		p1_hud.set_score(int(match_manager.scores[1]))
		p2_hud.set_score(int(match_manager.scores[2]))
		p1_hud.set_timer(match_manager.time_remaining)
		p2_hud.set_timer(match_manager.time_remaining)
	if cyan_spy != null:
		cyan_spy.health = clampf(float(data.get("p1_hp", 100.0)), 0.0, 100.0)
		cyan_spy.carried_intel.clear()
		for item: Variant in data.get("p1_intel", []):
			cyan_spy.carried_intel.append(String(item))
		cyan_spy.set_carrying_master_case(bool(data.get("p1_case", false)))
		p1_hud.set_health(cyan_spy.health)
	if magenta_spy != null:
		magenta_spy.health = clampf(float(data.get("p2_hp", 100.0)), 0.0, 100.0)
		magenta_spy.carried_intel.clear()
		for item: Variant in data.get("p2_intel", []):
			magenta_spy.carried_intel.append(String(item))
		magenta_spy.set_carrying_master_case(bool(data.get("p2_case", false)))
		p2_hud.set_health(magenta_spy.health)
	if master_case != null:
		master_case.visible = not (cyan_spy.carrying_master_case or magenta_spy.carrying_master_case)
	_check_chopper_summon()
	return true
