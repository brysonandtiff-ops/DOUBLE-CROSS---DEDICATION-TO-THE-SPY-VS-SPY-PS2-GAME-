# DOUBLE CROSS — V15: Grand Spycraft Edition

> **Prototype Status:** Full **5-Chapter Story Campaign (*Operation: Prism Heist*)** with ACES tonemapping, neon bloom, atmospheric depth fog, 5 distinct visual playgrounds with unique interactive set-pieces, Spy Espresso Bar, orbiting 3D objective waypoint arrows, Spy Dash, Sneak-Reclaim, adaptive spy-jazz music, Dossier Codex, and real OpenGL3 visual & telemetry proof in [`docs/proof/`](../docs/proof/).

## Switch the lamp off

After the Hotel Havoc briefing, press 2 for co-op or 3 for versus. Each spy gets one lamp bluff. As soon as the other spy turns into a lamp, watch for the switch button on your side. You have from 0.8 to 2.4 seconds into the bluff to tap Z for Cyan or O for Magenta. The same move works with D-pad Down on your own controller or the on-screen button. The shade goes dark for 0.32 seconds. The punchline costs no points and leaves your own bluff available. Both players keep control.

The new close-up uses the original camera rig. Move to return to a wider view. The new player models, expressions and body animation carry across chapters. The lamp routine stays in the hotel. The script in tests/run_pull_switch.gd covers both roles with simulated controls.

## Act Natural

Import project.godot in Godot 4.8 and press F5. Finish the briefing with Next or Skip. Press 2 for local co-op or 3 for versus. Press 1 for solo. In Hotel Havoc, each spy can try this once per round.

1. On the floor, tap Z for Cyan or O for Magenta. On an assigned controller press D-pad Down. You can also click your own ‘Be a lamp’ button.
2. Stay still for three seconds. The other spy can keep moving. If the guard falls for it, you have four seconds to make a move.
3. Move too early and the guard investigates your starting spot. The temporary disguise ends either way. A tie costs neither player a turn. Room service or hiding in a wardrobe interrupts the attempt and refunds it.

Use R for a rematch. For regression checks in an isolated user profile, run `godot --headless --fixed-fps 60 --script res://tests/run_act_natural.gd` after import. The input checks use simulated controllers.

## The Birthday Incident

Start Chapter 1 in local versus (default) or co-op (2). Each spy gets one call per round. G is Cyan, P is Magenta. On an assigned controller, press D-pad Up. On touch, tap your spy's prompt. Only the player with a prompt can respond. Keep moving during the exchange.

1. Accuse your sibling of having a birthday. Room service sends a cake and alerts security at their last position.
2. The other player has 4.8 seconds to deny it.
3. The caller can say “They're just shy.” Staff produce a microphone.
4. Claim “We're twins.” The caller gets a cake too. In versus the new alarm points to the caller unless hidden. In co-op the guard stops for 3.5 seconds to sing. There is no score bonus.
5. Ignore a prompt to let it expire. A simultaneous call costs neither spy a turn. Wardrobes protect hidden spies. Family Court names the last caller at the end of the round. Use R for a rematch or accept the result in a two-player match.

This is an in-round event. It uses the existing save format and leaves prank state out of saves. P1 and P2 retain their separate keyboard controls. A single pad normally joins P2 alongside the keyboard. Solo routes a lone pad to P1. When one of two pads disconnects, the remaining controller keeps its slot. If both disconnect, check assignments on rejoin.

### Verification

Run in an isolated user profile. The tests write test saves. Import the project first in Godot 4.8, then run these from this directory.

```sh
godot --headless --import
godot --headless --script res://tests/run_upgrade_verification.gd
godot --headless --script res://tests/run_prank_input.gd
godot --headless --fixed-fps 60 --script res://tests/run_birthday_incident.gd
godot --headless -- --horizon-test --quit-after-horizon-test
```

The original S.I.R.E. walkthrough needs a graphical session for its four screenshots. Scripted pad events exercise code paths only. Verify two physical controllers, restart, hot-plug, touch targets and prompt legibility on hardware before acceptance. The following V15 proof is historical.

## Key Upgrades in V15
- **Post-FX Polish & Visual Craft:** Enabled **ACES tonemapping**, tasteful **neon bloom glow**, and stage-matched **atmospheric depth fog**; added 3D overhead **Venue Marquee Signs** and rotating **Atrium Medallions** on every chapter.
- **5 Playable Visual Playgrounds & Stage-Unique Set-Pieces** (switch anytime with `]`):
  1. **CH 01 — Hotel Havoc:** Fluted Art Deco pillars, neon skyline, swaying palms, **Grand Neon Piano lure**, brass chandelier & **Neon Escape Chopper**.
  2. **CH 02 — Clockwork Underlab:** Hazard-striped lab, Cryo-Vats, Reactor Core, Tesla warning rings, **Cryo-Vent Launch Pad** & **Escape Drill-Pod**.
  3. **CH 03 — Neon Orient Express:** Rail-car arches, 12 scrolling parallax night spires, **Emergency Brake Lever jolt** & **Rooftop Aero-Hook**.
  4. **CH 04 — Funhouse Mirage:** Rotating neon Ferris Wheel, rotating central **Neon Carousel Ring**, zero-damage **Carnival Bumpers (+25 Style)** & **Spy Hot-Air Balloon**.
  5. **CH 05 — Aegis Sky-Vault HQ:** Obsidian/gold cyber grid, rotating Holographic Spy Globe, **Orbital Floor Laser Sweep**, **Golden Overlord Mk.II (320 HP)** & **Delta-Wing Stealth Extraction Jet**.
- **Spy Espresso Bar, Waypoint Arrows & HUD:** Heal **`+35 HP`** & trigger **`4.5s +35%` speed boost** at the Espresso Bar; orbiting 3D **Objective Waypoint Arrows** point to the next Safe, Briefcase, or Extraction Pad; live **`[X/;] DASH`** & **`⚡ BOOST`** HUD pills + radar **Dossier**/**Espresso** markers; `[Enter]` advances straight to the next Story Campaign chapter on Victory.
- **Real Proof Included:** See [`docs/proof/V15_PROOF_REPORT.md`](../docs/proof/V15_PROOF_REPORT.md) and [`docs/proof/v15_visual_proof_sheet.png`](../docs/proof/v15_visual_proof_sheet.png).
