# DOUBLE CROSS

An original comedy espionage adventure inspired by the nostalgic feeling of Spy vs. Spy on PS2.

> **Status:** Playable **V16 — 2-Player Story Playtest Edition (*Operation: Prism Heist*, 30-Min Trial)** in `godot/` (5 playable chapters, true zero-friendly-fire **2P Story Co-Op** with healing High-Fives, 3-Act `Loot → Boss → Escape` mission flow, live Objective Bar, adaptive control strips, 1-command launcher `./play_2p_story.sh`, Godot 4.3 Mobile renderer). Working title, character names, and final `.glb` art remain pending joint creator approval. Everything is kept 100% original (no black-and-white Spy vs. Spy characters).

## Quick Start (30-Min 2-Player Trial)
Run `./play_2p_story.sh` (or open `godot/project.godot` in Godot 4.3 and press **F5**). See the printable [docs/PLAYTEST_2P_GUIDE.md](docs/PLAYTEST_2P_GUIDE.md) for controls, Co-Op tips, and the 5-chapter trial map!

## Visual Proof & Verification
![DOUBLE CROSS V16 Visual Proof Sheet](docs/proof/v16_visual_proof_sheet.png)

Full verification receipts, all 6 raw 1280×720 OpenGL3 screenshots, and telemetry JSON reports live in [docs/proof/V16_PROOF_REPORT.md](docs/proof/V16_PROOF_REPORT.md).

## The 5 Playable Story Chapters
1. **CH 01: Hotel Havoc** — Art Deco Hotel, Grand Neon Piano lure & *Neon Escape Chopper*
2. **CH 02: Clockwork Underlab** — Reactor Lab, Cryo-Vent Launch Pad, Tesla Coils & *Escape Drill-Pod*
3. **CH 03: Neon Orient Express** — Speeding Spy Train, Emergency Brake Lever, Parallax Spires & *Rooftop Aero-Hook*
4. **CH 04: Funhouse Mirage** — Neon Carnival, Ferris Wheel, Carousel, Bounce Bumpers & *Spy Hot-Air Balloon*
5. **CH 05: Aegis Sky-Vault HQ** — Orbital HQ, Holographic Spy Globe, Orbital Laser Sweep, *Mk.II Overlord* & *Stealth Extraction Jet*

## Repository Structure
```text
├── COPYRIGHT.md
├── README.md
├── play_2p_story.sh                # 1-command launcher for the 2P Story Hub
├── docs/
│   ├── PLAYTEST_2P_GUIDE.md        # Printable 30-min 2-player playtest cheat-sheet
│   ├── art_direction/
│   │   ├── ART_SPEC.md
│   │   └── CREATIVE_VOTES.md
│   ├── proof/                      # V16 real OpenGL3 screenshots, proof sheet & JSON receipts
│   └── technical/
│       └── SPLIT_SCREEN_BUDGET.md
└── godot/                          # Godot 4.3 playable 5-chapter game (V16)
    ├── project.godot
    ├── addons/                     # S.I.R.E. x HORIZON Inspector & Recorder
    ├── data/
    ├── scenes/
    ├── scripts/                    # actors, ai, core, main, story, tools, ui, world
    ├── shaders/                    # All 5/5 canonical HORIZON shaders active in-scene
    └── tests/
```

See [docs/art_direction/ART_SPEC.md](docs/art_direction/ART_SPEC.md) for the art direction handoff and [godot/README.md](godot/README.md) for V16 controls & features.