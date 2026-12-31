# DOUBLE CROSS — V16: 2-Player Story Playtest Edition (30-Min Trial) Proof Report

![DOUBLE CROSS V16 Visual Proof Sheet](v16_visual_proof_sheet.png)

## Executive Summary

All **4 live OpenGL3 verification suites** passed under `xvfb-run` (`1280x720x24`, Godot `4.3-stable (official)`, Mesa `llvmpipe (LLVM 20.1.2, 256 bits)`, `--audio-driver Dummy`). Every visual playground renders cleanly with zero `PrimitiveMesh` nodes, all **5/5 canonical HORIZON shaders** active (6 total active shaders including `neon_trim.gdshader`), **`28/28` automated checks passing**, **`9/9` HORIZON playable slice checks passing**, **`15/15` S.I.R.E. walkthrough steps passing**, and **`0` orphan nodes leaked**.

See [`../PLAYTEST_2P_GUIDE.md`](../PLAYTEST_2P_GUIDE.md) for the printable 30-minute playtest cheat-sheet and run `../../play_2p_story.sh` to launch straight into the **2P Story Hub**.

---

## V16 Key 2-Player Story Playtest Upgrades

- **2-Player Story Co-Op Default (`30-Min Trial`):** Launches directly into the **2P Story Hub** (`MODE: 2P STORY CO-OP (30-MIN)`, `5 MIN` chapters = ~25–30 min total across 5 venues) with live gamepad detection and a **`SWAP P1/P2 INPUTS`** button. Automated/test launches (`--skip-menu`, `--sire-record`, `--horizon-test`, `--v16-proof-capture`, headless) bypass the menu redirect cleanly.
- **Zero Friendly Fire + Co-Op High-Fives:** In `LOCAL_COOP`, bumping your teammate triggers a **`coop_high_five`** (`+20 HP`, `2.5s` speed boost, `+50 PTS` each, emerald/gold confetti!). Boxing Gloves skip teammates (and deal **60 damage** to bosses!), Magnetic Briefcase never steals from your partner, player-planted traps ignore owner/teammate while hitting guards & bosses, and safes ignore teammate booby traps.
- **Wardrobe Recovery & Enriched Duo Script:** Hiding in a wardrobe gently regenerates **`+3.5 HP/s`**. All 5 chapters include fresh **Vex (P1 Cyan) & Zara (P2 Magenta)** intro/outro dialogue, `chapter_tip`, `boss_banter`, `high_five`, and `boss_down` radio lines.
- **3-Act Mission Loop & Grand Finale:** Securing `[CASE] + 4 Safes` triggers the chapter's **Act 2 Boss Showdown** with a live Objective Bar and boss taunt; defeating the boss (or reaching the `0:25` safety rescue) lands the **Act 3 Mezzanine Extraction Vehicle**. Chapters play outro cutscenes cleanly before the **Next Chapter** card, culminating in the **CH 05 30-Minute Campaign Complete!** scoreboard tracking total score, stars (`/15`), playtime, bosses defeated, high-fives, dossiers (`/5`), and sibling superlatives.
- **Shared-Keyboard Safety & Cutscene Guard:** Added `'` (Apostrophe) as an ergonomic alternate P2 Sneak key and Gamepad 1 `Start` pause; `R`/`1`/`2`/`3` are restricted to Pause/Victory screens so hands never accidentally reset mid-heist; `StoryCommUI` adds a `0.45s` input guard so holding Jump never skips dialogue.
- **Split-Screen HUD Layer Fix (Verified at Full 1280×720):** Reparented `P1HUD` and `P2HUD` onto a dedicated `SplitHUDLayer` (`layer = 1`) above `SplitScreenManager` (`layer = 0`) and synced rects every frame, fixing `RadarWidget`, `GadgetDock`, centered `RadialGadgetWheel`, `_hint_pill`, `_prompt_pill`, and `_streak_pill` positioning across Vertical Split, Horizontal Split, and 1P view. Separated `TopHeaderPill`, `ObjectivePill`, `BossCard`, and bottom radio banter pill with zero overlap.
- **Test Harness Fix:** Switched `GameSession` in `trap_base.gd` to dynamic `/root/GameSession` lookup so `--script` verification tests compile `TrapBase` cleanly before autoload registration.

---

## Live OpenGL3 Evidence Summary

### 1. Automated Verification Suite ([`v16_verification_report.json`](v16_verification_report.json))

| Metric | Value |
| :--- | :--- |
| Schema | `double_cross.v16_verification_report` |
| Godot Version | `4.3-stable (official)` |
| Video Adapter | `llvmpipe (LLVM 20.1.2, 256 bits)` |
| Result | **28 PASSED / 0 FAILED** |
| `total_nodes` | `675` |
| `mesh_instances` / `array_or_glb_meshes` | `274` |
| `primitive_meshes` | **`0`** |
| `collision_shapes` | `69` |
| `custom_shaders` | `70` |
| `canonical_shaders_on_disk` | `5` |

#### Per-Stage Mesh & Shader Matrix

| Stage | Chapter | `array_meshes` | `primitive_meshes` | `shader_materials` | `active_horizon_shaders` |
| :---: | :--- | :---: | :---: | :---: | :---: |
| 0 | CH 01: Hotel Havoc | 259 | 0 | 61 | 6 |
| 1 | CH 02: Clockwork Underlab | 237 | 0 | 54 | 6 |
| 2 | CH 03: Neon Orient Express | 262 | 0 | 49 | 6 |
| 3 | CH 04: Funhouse Mirage | 233 | 0 | 49 | 6 |
| 4 | CH 05: Aegis Sky-Vault HQ | 234 | 0 | 50 | 6 |

### 2. HORIZON Runtime Inspector ([`horizon_inspector_report.json`](horizon_inspector_report.json))

| Metric | Value |
| :--- | :--- |
| Schema | `sire.horizon.runtime_inspector_report.v1` |
| Standard | `SIRE-STD-V1` |
| Active Tier | `FOLD_SAFE` |
| Playable Slice Gate | **9 / 9 PASS** (`START_GAME`, `ENTER_LEVEL`, `MOVE`, `INTERACT`, `USE_PRIMARY_MECHANIC`, `COMPLETE_OBJECTIVE`, `SAVE`, `RESTART`, `RESTORE_PROGRESS`) |
| `total_nodes` | `612` |
| `mesh_instances` / `array_or_glb_meshes` | `259` |
| `primitive_meshes` | **`0`** |
| `collision_shapes` | `68` |
| `custom_shaders` | `61` |
| `canonical_shaders_on_disk` | `5` |
| `video_mem_mb` | `19.64` |
| `together_mode_detected` | `true` |

### 3. S.I.R.E. Automated Walkthrough Receipt ([`sire_evidence_receipt.json`](sire_evidence_receipt.json))

| Metric | Value |
| :--- | :--- |
| Schema | `SIRE_WALKTHROUGH_RECEIPT_V1` |
| Game Name | `DOUBLE CROSS — V16: 2-Player Story Playtest Edition` |
| Walkthrough Execution | **PASS (15 / 15 steps)** |
| Orphan Node Hygiene | **PASS (`orphan_nodes = 0`)** |
| Elapsed Time | `11.75 s` |
| `max_draw_calls` | `2144` |
| `max_primitives` | `45562` |
| `peak_vram_mib` | `35.5` |
| `peak_static_mem_mib` | `48.3` |
| Samples | `27` |
| Hardware GPU / Fold / Xbox Gates | `NOT RUN` (software renderer: `llvmpipe (LLVM 20.1.2, 256 bits)`) |

> **Note:** Frame rates under CPU `llvmpipe` software rendering (`median_fps = 4`) reflect headless software rasterization only and are not indicative of hardware GPU performance.

---

## Captured 1280×720 OpenGL3 Screenshots

| # | Scene | File |
| :---: | :--- | :--- |
| 01 | Main Menu — 2P Story Hub & Controller Setup Bar | [`screenshots/01_main_menu_story_hub.png`](screenshots/01_main_menu_story_hub.png) |
| 02 | CH 01 — Hotel Havoc (2P Story Co-Op + Centered Radial Wheel + Docks + Hints) | [`screenshots/02_ch01_hotel_havoc_splitscreen.png`](screenshots/02_ch01_hotel_havoc_splitscreen.png) |
| 03 | CH 02 — Clockwork Underlab (Dash + Espresso Boost + Radars) | [`screenshots/03_ch02_clockwork_underlab.png`](screenshots/03_ch02_clockwork_underlab.png) |
| 04 | CH 03 — Neon Orient Express (Horizontal Split + High-Five Boost) | [`screenshots/04_ch03_neon_orient_express.png`](screenshots/04_ch03_neon_orient_express.png) |
| 05 | CH 04 — Funhouse Mirage (Carousel + Bumpers + Single Player View) | [`screenshots/05_ch04_funhouse_mirage.png`](screenshots/05_ch04_funhouse_mirage.png) |
| 06 | CH 05 — Aegis Sky-Vault HQ (Act 2 Boss Overdrive + Shared Team Intel + Extract!) | [`screenshots/06_ch05_aegis_hq_boss_overlord.png`](screenshots/06_ch05_aegis_hq_boss_overlord.png) |

## Machine-Readable Receipts

- [`v16_verification_report.json`](v16_verification_report.json)
- [`horizon_inspector_report.json`](horizon_inspector_report.json)
- [`sire_evidence_receipt.json`](sire_evidence_receipt.json)
- [`v16_visual_proof_sheet.png`](v16_visual_proof_sheet.png)
