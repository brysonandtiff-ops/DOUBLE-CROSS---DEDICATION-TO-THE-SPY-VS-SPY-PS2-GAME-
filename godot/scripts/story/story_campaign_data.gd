extends RefCounted
class_name StoryCampaignData
## DOUBLE CROSS V14 — "Operation: Prism Heist" 5-Chapter Story Campaign,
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
		"bio": "Vex's grinning mirror rival with jagged hair, dual neon goggles, and an unhealthy fondness for holographic banana peels. Always one step ahead—or behind a wardrobe.",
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
		"bio": "A pompous brass automaton who hijacked five luxury espionage venues to auction off the Prism Intel. Weak to overload shock pads, chandeliers, and well-timed boxing gloves.",
	},
]

const CHAPTERS: Array[Dictionary] = [
	{
		"id": 0,
		"code": "CH 01",
		"title": "HOTEL HAVOC",
		"venue": "Grand Neon Art Deco Hotel",
		"extraction_name": "Neon Escape Chopper",
		"summary": "Infiltrate the golden gala lobby, snatch the Master Briefcase + 4 Intel items, survive General Clockwork's lockdown, and board the rooftop Neon Escape Chopper.",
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
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Welcome to the Grand Neon Hotel! Grab the [CASE] and all 4 safes before General Clockwork locks down the gala."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Easy. Stylish fedora, silent stilt legs, zero drama."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Cute speech, Vex. I already rigged the coffee table. Race you to the chopper!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Chopper's clear! Bad news: the decoded microfilm points straight under the hotel foundation..."},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Fools! My Underlab reactor is already warming up. Try not to melt your coats!"},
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
		"summary": "Descend beneath the hotel into Clockwork's buzzing plasma core lab. Dodge periodic Tesla overload rings, evade the mezzanine hover-drone, and escape via Drill-Pod.",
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
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "You're inside the Underlab! Watch those Tesla coils—they pulse warning rings across the lab floor."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Good thing my new Bounce Suit is rubberized! Well, mostly rubberized."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Try pressing [X] to dash right through the sparks. Keep up, Zara!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Drill-Pod away! Clockwork's manifest shows a shipment leaving tonight on the Neon Orient Express."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "All aboard! I hope the dining car has tiny tuxedos."},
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
		"summary": "Race across a speeding night train while neon city spires rocket past the windows! Loot the velvet vault cars, sabotage your rival, and latch onto the Aero-Hook.",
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
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Moving target! You've boarded the Neon Orient Express at 220 km/h. Don't lose your hats out the windows."},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Tickets, please! Actually, forget the tickets—where's the Master Briefcase?"},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Next stop: TOTAL LOCKDOWN! Mind the gap between my sweeping lasers!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Clean Aero-Hook grab! The trail leads to an abandoned amusement park glowing like a disco ball."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "A carnival?! Dibs on the cotton candy AND the launch codes!"},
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
		"summary": "Bounce off giant neon carnival bumpers beneath a spinning Ferris wheel! Outsmart the hovering drone, snatch the Intel, and float away in the Spy Hot-Air Balloon.",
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
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Welcome to Funhouse Mirage! Hit the glowing bumpers for high-flying shortcuts—zero damage, maximum dignity loss."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Dignity was never in the budget, Q-Byte! Watch me bounce right over that guard!"},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Is that Ferris wheel running on spy intel? Because I'm keeping the trophy."},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Balloon is airborne! You have every clue needed to locate Aegis Sky-Vault HQ."},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Enough games! Come face my Mk.II Overlord chassis at the top of the sky!"},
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
		"summary": "The grand finale! Beneath the giant holographic spy globe, confront General Clockwork Mk.II in full Overlord armor, secure the Prism Dossier, and blast off in the Stealth Jet.",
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
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "This is it—Aegis Sky-Vault HQ! The entire Prism network hangs beneath that holographic globe."},
			{"speaker": "GENERAL CLOCKWORK", "accent": "#FF5E1A", "text": "Behold my golden Mk.II crown! Neither Cyan nor Magenta leaves my sky-vault!"},
			{"speaker": "AGENT CYAN", "accent": "#2CE6FF", "text": "Truce for the finale, Zara? Just kidding—last one to the Stealth Jet buys espresso!"},
		],
		"outro_beats": [
			{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Operation Prism Heist COMPLETE! You actually saved the agency—and only broke three priceless chandeliers."},
			{"speaker": "MAGENTA RIVAL", "accent": "#FF2FA6", "text": "Rematch on the moon next Tuesday, Vex?"},
		],
		"lore_id": "lore_prism_manifesto",
		"lore_title": "Final Prism Dossier",
		"lore_body": "Top Secret: Both Cyan and Magenta tied for 'Agent of the Decade'—purely because nobody could decide who caused more hilarious chaos.",
		"dossier_pos": Vector3(0.0, 3.3, -6.5),
	},
]

const BANTER: Dictionary = {
	"safe_loot": [
		{"speaker": "Q-BYTE", "accent": "#FFD080", "text": "Nice crack! Now stash that intel in the [CASE] before your rival sees!"},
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
