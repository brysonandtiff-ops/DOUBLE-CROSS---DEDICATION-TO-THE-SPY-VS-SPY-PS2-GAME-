# DOUBLE CROSS — V15: Grand Spycraft Edition Proof Report

![DOUBLE CROSS V15 Visual Proof Sheet](v15_visual_proof_sheet.png)

## Executive Summary

All **4 live OpenGL3 verification suites** passed under `xvfb-run` (`1280x720x24`, Godot `4.3-stable (official)`, Mesa `llvmpipe (LLVM 20.1.2, 256 bits)`, `--audio-driver Dummy`). Every visual playground renders cleanly with zero `PrimitiveMesh` nodes, all **5/5 canonical HORIZON shaders** active (6 total active shaders including `neon_trim.gdshader`), `22/22` automated verification checks passing, `9/9` playable slice checks passing, `15/15` S.I.R.E. walkthrough steps passing, and `0` orphan nodes leaked.

---

## V15 Key Upgrades

- **Post-FX & Atmospheric Contrast:** ACES tonemapping (`tonemap_mode = 2`), selective bloom (`glow_enabled = true`, `glow_intensity = 0.6`, `glow_bloom = 0.14`, `glow_hdr_threshold = 1.0`), and depth fog (`fog_enabled = true`) across all moods, with deepened `DAYLIGHT_STEALTH` and `GOLDEN_GALA` background/ambient presets for crisp neon readability.
- **5 Visual Playgrounds Upgraded:** 3D overhead `StageMarqueeSign` and `AtriumMedallion` landmarks on every stage, plus **5 stage-unique interactive set-pieces**:
  - **CH 01 — Hotel Havoc:** `GrandNeonPiano` (`piano_played` lure)
  - **CH 02 — Clockwork Underlab:** `CryoVentPad` (`vent_boosted`, vertical launch `velocity.y = 14.2`)
  - **CH 03 — Neon Orient Express:** `EmergencyBrakeLever` (`train_brake_pulled`, jolts non-sneaking rival)
  - **CH 04 — Funhouse Mirage:** Rotating `NeonCarouselRing` + `CarnivalBumper` (`+25` style bonus)
  - **CH 05 — Aegis Sky-Vault HQ:** Rotating `OrbitalLaserSweep` jumpable/dashable laser bar
- **Spy Espresso Bar & Recovery Loop:** `SpyEspressoBar` (`+35 HP` heal and `4.5s` `1.35x` speed boost, `16s` respawn).
- **3D Orbiting Objective Waypoint Arrow:** Added to `SpyVisualBuilder`, dynamically aiming toward the next safe, Master Case, or extraction vehicle.
- **Upgraded Rival AI:** Fleeing Spy Dash, low-HP (`<55`) Espresso Bar detours, and Secret Lore Dossier seeking.
- **HUD, Radar & Story Flow:** Live `[X/;] DASH` readiness and `BOOST` pills, radar Secret Dossier gold diamond and Espresso Bar emerald `+` markers, `advance_to_next_chapter()` progression, clean dismissal of intro briefing cards on silent stage transitions, and `V15` branding across menu, help drawer, and runtime HUD.
- **Stability & Memory Hygiene:** Fixed missing `objective_arrow` / `_obj_arrow_mat` declarations in `spy_visual_builder.gd`, guarded `get_surface_count()` in `horizon_dev_inspector.gd`, added `LowPolyMeshKit.clear_caches()` on `_exit_tree()`, and added `--v15-proof-capture` recognition in `StoryCommUI._is_automated_run()`.

---

## Live OpenGL3 Evidence Summary

### 1. Automated Verification Suite ([`v15_verification_report.json`](v15_verification_report.json))

| Metric | Value |
| :--- | :--- |
| Schema | `double_cross.v15_verification_report` |
| Godot Version | `4.3-stable (official)` |
| Video Adapter | `llvmpipe (LLVM 20.1.2, 256 bits)` |
| Result | **22 PASSED / 0 FAILED** |
| `total_nodes` | `653` |
| `mesh_instances` / `array_or_glb_meshes` | `271` |
| `primitive_meshes` | **`0`** |
| `collision_shapes` | `69` |
| `custom_shaders` | `69` |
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
| `total_nodes` | `600` |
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
| Walkthrough Execution | **PASS (15 / 15 steps)** |
| Orphan Node Hygiene | **PASS (`orphan_nodes = 0`)** |
| Elapsed Time | `11.55 s` |
| `max_draw_calls` | `2080` |
| `max_primitives` | `40446` |
| `peak_vram_mib` | `33.5` |
| `peak_static_mem_mib` | `47.5` |
| Samples | `27` |
| Hardware GPU / Fold / Xbox Gates | `NOT RUN` (software renderer: `llvmpipe (LLVM 20.1.2, 256 bits)`) |

> **Note:** Frame rates under CPU `llvmpipe` software rendering (`median_fps = 5`) reflect headless software rasterization only and are not indicative of hardware GPU performance.

---

## Captured 1280×720 OpenGL3 Screenshots

| # | Scene | File |
| :---: | :--- | :--- |
| 01 | Main Menu — Story Campaign Hub | [`screenshots/01_main_menu_story_hub.png`](screenshots/01_main_menu_story_hub.png) |
| 02 | CH 01 — Hotel Havoc (2P Vertical Split + Radial Gadget Wheel) | [`screenshots/02_ch01_hotel_havoc_splitscreen.png`](screenshots/02_ch01_hotel_havoc_splitscreen.png) |
| 03 | CH 02 — Clockwork Underlab (Dash + Espresso Boost) | [`screenshots/03_ch02_clockwork_underlab.png`](screenshots/03_ch02_clockwork_underlab.png) |
| 04 | CH 03 — Neon Orient Express (Horizontal Split + Parallax Spires) | [`screenshots/04_ch03_neon_orient_express.png`](screenshots/04_ch03_neon_orient_express.png) |
| 05 | CH 04 — Funhouse Mirage (Carousel + Carnival Bumpers) | [`screenshots/05_ch04_funhouse_mirage.png`](screenshots/05_ch04_funhouse_mirage.png) |
| 06 | CH 05 — Aegis Sky-Vault HQ (Mk.II Boss Overlord Phase 2) | [`screenshots/06_ch05_aegis_hq_boss_overlord.png`](screenshots/06_ch05_aegis_hq_boss_overlord.png) |

## Machine-Readable Receipts

- [`v15_verification_report.json`](v15_verification_report.json)
- [`horizon_inspector_report.json`](horizon_inspector_report.json)
- [`sire_evidence_receipt.json`](sire_evidence_receipt.json)
- [`v15_visual_proof_sheet.png`](v15_visual_proof_sheet.png)
