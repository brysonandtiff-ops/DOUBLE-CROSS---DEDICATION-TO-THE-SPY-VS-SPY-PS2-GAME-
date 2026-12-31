extends RefCounted
class_name StoryCampaignData
## DOUBLE CROSS V16 — "Operation: Prism Heist" 5-Chapter 2-Player Story Campaign,
## Cast Bios, Dynamic Spy Radio Banter, and Persistent Progress Save/Load.

const CAMPAIGN_SAVE_PATH: String = "user://double_cross_campaign.json"

const CAST_BIOS: Array[Dictionary] = [
	{
		"id": "cyan",
		"name": "AGENT CYAN — \"VEX\"",
		"role": "Precision Gadgeteer (P1)",
		"accent": "#2CE6FF",
		"bio": "A razor-sharp yet comically overconfident rooftop infiltrator in a neon-trimmed trench coat and tilted fedora. Claims his stilt legs are 'tactical aerodynamics.'",
	},
	{
		"id": "magenta",
		"name": "MAGENTA RIVAL — \"ZARA\"",
		"role": "Chaos Specialist (P2 / AI)",
		"accent": "#FF2FA6",
		"bio": "Vex's grinning partner-in-chaos with jagged hair, dual neon goggles, and an unhealthy fondness for holographic banana peels. Always one step ahead—or healing inside a wardrobe.",
	},
	{
		"id": "qbyte",
		"name": "HANDLER Q-BYTE",
		"role": "Agency Dispatch (Radio)",
		"accent": "#FFD080",
		"bio": "Exhausted operations director watching the heist through suspiciously glitchy satellites. Wishes both agents would stop dropping chandeliers on the furniture.",
	},
	{
		"id": "clockwork",
		"name": "GENERAL CLOCKWORK",
		"role": "Brass Mech-Overlord (Boss)",
		"accent": "#FF5E1A",
		"bio": "A pompous brass automaton who hijacked five luxury espionage venues to auction off the Prism Intel. Weak to overload shock pads, chandeliers, traps, and well-timed boxing gloves.",
	},
]

const CHAPTERS: Array[Dictionary] = [
	{
		"id": 0,
		"code": "CH 01",
		"title": "HOTEL HAVOC",
		"venue": "Grand Neon Art Deco Hotel",
		"extraction_name": "Neon Escape Chopper",
		"summary": "Split up across the golden gala lobby! Snatch the Master Briefcase + 4 safes together, defeat General Clockwork during the Act 2 lockdown, and escape on the rooftop Neon Escape Chopper.",
		"chapter_tip": "TIP: Play the Grand Neon Piano [F/.] to lure the guard away from a safe—or bump into each other for a Co-Op High-Five (+20 HP)!",
		"boss_banter": "Two tall freeloaders in MY lobby?! Try dancing around my brass laser beams!",
		"boss_name": "GENERAL CLOCKWORK",
		"boss_hp": 240.0,
		"default_mood": 1, # GOLDEN_GALA
		"palette": {
			"floor_a": "#1A2233",
			"floor_b": "#223048",
			"wall": "#1A2233",
			"trim_a": "#2CE6FF",
			"trim_b": "#FF2FA6",
			"carpet": "#16384C",
			"accent": "#B68B4C",
		},
		"intro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Welcome to the Grand Neon Hotel, Vex and Zara! Tonight you're sharing one job: grab the [CASE] and all 4 safes."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Easy! I'll check the west wing safes while you snag the glowing briefcase. And try not to drop the chandelier—actually, do drop it."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "No promises! If you get zapped, high-five me for +20 HP and a speed boost. Race you to the piano lure!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Chopper's clear! Nice teamwork—only two velvet armchairs were launched into orbit."},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Fools! My subterranean Underlab reactor is already warming up. Try not to melt your stilt legs!"},
		],
		"lore_id": "lore_hotel_guestbook",
		"lore_title": "Signed Gala Guestbook",
		"lore_body": "Every VIP suite was booked under the alias 'Baron Tick-Tock.' The chandelier winch was suspiciously labeled 'DO NOT PRESS — FUNNY.'",
		"dossier_pos": Vector3(-1.2, 3.3, -6.2),
	},
	{
		"id": 1,
		"code": "CH 02",
		"title": "CLOCKWORK UNDERLAB",
		"venue": "Subterranean Villain Lab",
		"extraction_name": "Escape Drill-Pod",
		"summary": "Descend beneath the hotel into Clockwork's plasma core lab! Dodge pulsing Tesla coils, sneak past the mezzanine hover-drone, scrap the Core Guard, and escape via Drill-Pod.",
		"chapter_tip": "TIP: Step onto the Cryo-Vent Launch Pad to rocket straight up to the mezzanine—and Dash [X/;] through Tesla rings!",
		"boss_banter": "Plasma shields online! Hit my floor Overload Pads before I toast your fancy coats!",
		"boss_name": "CLOCKWORK CORE GUARD",
		"boss_hp": 260.0,
		"default_mood": 0, # DAYLIGHT_STEALTH
		"palette": {
			"floor_a": "#18242E",
			"floor_b": "#203340",
			"wall": "#141E28",
			"trim_a": "#00E5FF",
			"trim_b": "#FF9F1C",
			"carpet": "#1F3B4D",
			"accent": "#6E8599",
		},
		"intro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "You're inside the Underlab! A hovering security drone now patrols the upper mezzanine—use wardrobes to hide & heal."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Dibbs on testing the giant Cryo-Vent fan! I bet it launches us straight onto that balcony."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Hold [X] or [;] to Dash through sparks with invincibility frames. Let's crack this lab!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Drill-Pod away! Clockwork's manifest shows a midnight shipment speeding out on the Neon Orient Express."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "All aboard! I hope the dining car has tiny tuxedos and double espressos."},
		],
		"lore_id": "lore_underlab_blueprint",
		"lore_title": "Cracked Reactor Schematic",
		"lore_body": "Clockwork's entire subterranean lab runs on oversized wind-up springs and questionable neon espresso.",
		"dossier_pos": Vector3(3.8, 3.3, -6.4),
	},
	{
		"id": 2,
		"code": "CH 03",
		"title": "NEON ORIENT EXPRESS",
		"venue": "Speeding Luxury Spy Train",
		"extraction_name": "Rooftop Aero-Hook",
		"summary": "Race down a speeding night train while neon city spires blur past the windows! Pull the Emergency Brake, clear the velvet vault cars, beat Conductor Clockwork, and latch the Aero-Hook.",
		"chapter_tip": "TIP: Pull the Emergency Brake Lever [F/.] for a dramatic camera-shaking train jolt! Watch the secret dossier on the far-west mezzanine.",
		"boss_banter": "Tickets please! Oh, you don't have any? Then meet the express sweep-laser!",
		"boss_name": "CONDUCTOR CLOCKWORK",
		"boss_hp": 275.0,
		"default_mood": 1, # GOLDEN_GALA
		"palette": {
			"floor_a": "#261A1D",
			"floor_b": "#332227",
			"wall": "#1E1417",
			"trim_a": "#FFD080",
			"trim_b": "#FF2FA6",
			"carpet": "#591A2E",
			"accent": "#C9964B",
		},
		"intro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Moving target! You've boarded the Neon Orient Express at 220 km/h. Try not to lose your hats out the windows."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Ooh, there's a big shiny Emergency Brake Lever! One of us distracts the drone while the other pulls it?"},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "On three! Also, if I grab the espresso first, it's purely for 'tactical team morale.'"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Clean Aero-Hook grab! The manifest points to an abandoned amusement park glowing like a disco ball."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "A carnival?! Dibs on the bumper shortcuts AND the launch codes!"},
		],
		"lore_id": "lore_express_ticket",
		"lore_title": "Golden Punch-Ticket #007",
		"lore_body": "Stamped 'ONE WAY — MIDNIGHT CARNIVAL.' The conductor scribbled: 'Beware tall spies wearing potted plants.'",
		"dossier_pos": Vector3(-7.6, 3.3, -6.0),
	},
	{
		"id": 3,
		"code": "CH 04",
		"title": "FUNHOUSE MIRAGE",
		"venue": "Ridiculous Neon Spy Carnival",
		"extraction_name": "Spy Hot-Air Balloon",
		"summary": "Bounce across neon carnival bumpers beneath a spinning Ferris wheel! Coordinate safe hacks, outsmart Ringmaster Clockwork's overdrive shockwaves, and float out on the Spy Hot-Air Balloon.",
		"chapter_tip": "TIP: Bump into the Carnival Bumpers for +25 Style bounces and slick air shortcuts over traps!",
		"boss_banter": "Step right up, twin toothpicks! Let's see how high you bounce when my shockwaves drop!",
		"boss_name": "RINGMASTER CLOCKWORK",
		"boss_hp": 290.0,
		"default_mood": 0, # DAYLIGHT_STEALTH
		"palette": {
			"floor_a": "#231936",
			"floor_b": "#2F224A",
			"wall": "#1B122B",
			"trim_a": "#2CE6FF",
			"trim_b": "#FFE066",
			"carpet": "#3D1E5A",
			"accent": "#FF2FA6",
		},
		"intro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Welcome to Funhouse Mirage! Hit the glowing bumpers for high-flying shortcuts—zero damage, maximum style."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Two spies, one giant spinning carousel, zero chill. Don't forget we can punch Ringmaster Clockwork with Boxing Gloves too!"},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "And in Co-Op our gloves hit bosses for 60 damage without bopping each other. Team science!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Balloon is airborne! You have every clue needed to storm Aegis Sky-Vault HQ for the grand finale."},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Enough games! Come face my golden Mk.II Overlord chassis at the top of the sky!"},
		],
		"lore_id": "lore_carnival_poster",
		"lore_title": "Rigged Ring-Toss Receipt",
		"lore_body": "General Clockwork spent 400 arcade tokens trying to win a plush fedora and then rage-built a giant brass mech.",
		"dossier_pos": Vector3(6.2, 3.3, -6.1),
	},
	{
		"id": 4,
		"code": "CH 05",
		"title": "AEGIS SKY-VAULT HQ",
		"venue": "Secret Orbital Spy Headquarters",
		"extraction_name": "Stealth Extraction Jet",
		"summary": "The grand finale! Beneath the giant holographic globe, jump the Orbital Laser Sweep, snag all Prism Intel, topple golden General Clockwork Mk.II, and blast off in the Stealth Extraction Jet.",
		"chapter_tip": "TIP: Jump [Space/Enter] or Dash [X/;] over the rotating Orbital Laser Sweep! Tag-team both Overload Pads to crush Mk.II fast!",
		"boss_banter": "Behold my golden Mk.II crown! Neither Cyan nor Magenta escapes my orbital sky-vault!",
		"boss_name": "GENERAL CLOCKWORK MK.II",
		"boss_hp": 320.0,
		"default_mood": 2, # BLACKOUT_ALERT
		"palette": {
			"floor_a": "#0E131D",
			"floor_b": "#172030",
			"wall": "#0B0F17",
			"trim_a": "#FFD080",
			"trim_b": "#2CE6FF",
			"carpet": "#14263D",
			"accent": "#F5C542",
		},
		"intro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "This is it—Aegis Sky-Vault HQ! One last vault, one final boss, and one shiny Stealth Jet waiting on the mezzanine."},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Welcome to your dramatic conclusion, double agents! My Mk.II crown is forged from 100% pure smugness!"},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Ready, Zara? Last one to the Stealth Jet buys real espresso after this mission!"},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Deal! Let's turn Baron Tick-Tock into a giant toaster!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "OPERATION PRISM HEIST COMPLETE! You saved the agency—and somehow set a new record for chandelier insurance claims."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Not bad for a duo in matching neon trench coats. Same time next Tuesday, Zara?"},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Only if I get to pilot the Stealth Jet back! Check out your 30-Minute Campaign Scoreboard!"},
		],
		"lore_id": "lore_prism_manifesto",
		"lore_title": "Final Prism Dossier",
		"lore_body": "Top Secret: Both Cyan and Magenta tied for 'Agent of the Decade'—purely because nobody could decide who caused more hilarious chaos.",
		"dossier_pos": Vector3(0.0, 3.3, -6.5),
	},
]

const BANTER: Dictionary = {
	"safe_loot": [
		{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Nice crack! Share the load—grab all 4 safes + the [CASE] to start the showdown!"},
		{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Too smooth! They'll never suspect my tiny tuxedo."},
	],
	"safe_rig": [
		{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "A little surprise gift inside that safe. Open carefully!"},
	],
	"safe_defuse": [
		{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Clean defuse! +100 bonus for steady hands and sneaky knees."},
	],
	"trap_reclaim": [
		{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Yoink! Disarmed and recycled. Eco-friendly espionage!"},
	],
	"dossier_found": [
		{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Secret Dossier secured! New lore unlocked in your Main Menu Codex!"},
	],
	"boss_spawn": [
		{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "INTRUDERS! Hit my overload pads if you dare—assuming you survive my lasers!"},
	],
	"boss_phase2": [
		{"speaker": "GENERAL CLOCKWORK", "accent": "#FF1E42", "text": "OVERDRIVE ENGAGED! Jump those shockwaves, toothpick-legs!"},
	],
	"boss_down": [
		{"speaker": "Q-BYTE", "accent": "#2BFF88", "text": "Boss scrapped! Everybody sprint to the Mezzanine Extraction Pad!"},
	],
	"high_five": [
		{"speaker": "Q-BYTE", "accent": "#2BFF88", "text": "Sync bonus! Even satellite HQ approves of that stilt-legged High-Five!"},
		{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Teamwork! +20 HP and turbo espresso vibes!"},
	],
	"chopper_ready": [
		{"speaker": "Q-BYTE", "accent": "#2BFF88", "text": "Extraction vehicle has landed on the Mezzanine Pad! GO GO GO!"},
	],
	"blackout": [
		{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Lights out! Cameras and vault lasers offline for 10 seconds!"},
	],
	"dash_dodge": [
		{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Whoosh! Neon afterimage engaged!"},
	],
}

static func get_chapter(stage_id: int) -> Dictionary:
	return CHAPTERS[clampi(stage_id, 0, CHAPTERS.size() - 1)]

static func pick_banter(event_key: String) -> Dictionary:
	var list: Array = BANTER.get(event_key, [])
	if list.is_empty():
		return {}
	return list[randi() % list.size()]

static func default_progress() -> Dictionary:
	return {
		"unlocked_stage": 0,
		"cleared_stages": {},
		"unlocked_lore": [],
	}

static func load_progress() -> Dictionary:
	if not CAMPAIGN_SAVE_PATH.begins_with("user://") or not FileAccess.file_exists(CAMPAIGN_SAVE_PATH):
		return default_progress()
	var f: FileAccess = FileAccess.open(CAMPAIGN_SAVE_PATH, FileAccess.READ)
	if f == null:
		return default_progress()
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return default_progress()
	var d: Dictionary = parsed
	if not d.has("cleared_stages"):
		d["cleared_stages"] = {}
	if not d.has("unlocked_lore"):
		d["unlocked_lore"] = []
	if not d.has("unlocked_stage"):
		d["unlocked_stage"] = 0
	return d

static func save_progress(data: Dictionary) -> bool:
	if not CAMPAIGN_SAVE_PATH.begins_with("user://"):
		return false
	var f: FileAccess = FileAccess.open(CAMPAIGN_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

static func record_chapter_clear(stage_id: int, score: int, stars: int) -> Dictionary:
	var data: Dictionary = load_progress()
	var key: String = str(clampi(stage_id, 0, CHAPTERS.size() - 1))
	var cleared: Dictionary = data.get("cleared_stages", {})
	var prev: Dictionary = cleared.get(key, {"best_score": 0, "stars": 0})
	cleared[key] = {
		"best_score": maxi(int(prev.get("best_score", 0)), score),
		"stars": maxi(int(prev.get("stars", 0)), clampi(stars, 1, 3)),
	}
	data["cleared_stages"] = cleared
	data["unlocked_stage"] = maxi(int(data.get("unlocked_stage", 0)), mini(CHAPTERS.size() - 1, stage_id + 1))
	save_progress(data)
	return data

static func unlock_lore(lore_id: String) -> Dictionary:
	var data: Dictionary = load_progress()
	var lore_arr: Array = data.get("unlocked_lore", [])
	if lore_id != "" and not lore_arr.has(lore_id):
		lore_arr.append(lore_id)
		data["unlocked_lore"] = lore_arr
		save_progress(data)
	return data
