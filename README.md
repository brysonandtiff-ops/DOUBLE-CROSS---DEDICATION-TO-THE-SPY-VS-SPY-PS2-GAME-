# DOUBLE CROSS

An original comedy espionage adventure inspired by the nostalgic feeling of Spy vs. Spy on PS2.

> **Status:** Playable **V15 — Grand Spycraft Edition (*Operation: Prism Heist*)** in `godot/` (5 playable visual playgrounds, ACES + neon bloom + depth fog, Story Campaign, 2P vertical/horizontal split-screen & 1P vs AI, Godot 4.x Mobile renderer). Working title, character names, and final `.glb` art remain pending joint creator approval. Everything is kept 100% original (no black-and-white Spy vs. Spy characters).

## Hotel Havoc • On Batteries

The potted lamp from the poster now has a [switch](godot/README.md#switch-the-lamp-off). The other spy can flick it once during a bluff. Look for the lowered glasses, gold case, springy high knees and the lamp’s side-eye. This is a playable feature branch. Physical controller and phone checks are outstanding.

## Hotel Havoc • Act Natural

Play the [lamp bluff](godot/README.md#act-natural) from the sibling poster. In Chapter 1, one spy can distract the guard while the other grabs the briefcase. The lobby has a new brass chandelier, windows, piano and balcony approach. Both spies get new costumes and faces. This is a first playable art pass. The earlier V15 screenshots below predate these changes.

## Hotel Havoc • The Birthday Incident

Either spy can send room service after the other in local co-op or versus. Deny it, double down or claim you're twins. [Controls and scripted checks](godot/README.md#the-birthday-incident) cover both split layouts. The V15 proof sheet below predates this change.

## Visual Proof & Verification
![DOUBLE CROSS V15 Visual Proof Sheet](docs/proof/v15_visual_proof_sheet.png)

Full verification receipts, all 6 raw 1280×720 OpenGL3 screenshots, and telemetry JSON reports live in [docs/proof/V15_PROOF_REPORT.md](docs/proof/V15_PROOF_REPORT.md).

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
├── docs/
│   ├── art_direction/
│   │   ├── ART_SPEC.md
│   │   └── CREATIVE_VOTES.md
│   ├── proof/                      # V15 real OpenGL3 screenshots, proof sheet & JSON receipts
│   └── technical/
│       └── SPLIT_SCREEN_BUDGET.md
└── godot/                          # Godot 4.x playable 5-chapter game (V15)
    ├── project.godot
    ├── addons/                     # S.I.R.E. x HORIZON Inspector & Recorder
    ├── data/
    ├── scenes/
    ├── scripts/                    # actors, ai, core, main, story, tools, ui, world
    ├── shaders/                    # All 5/5 canonical HORIZON shaders active in-scene
    └── tests/
```

See [docs/art_direction/ART_SPEC.md](docs/art_direction/ART_SPEC.md) for the art direction handoff and [godot/README.md](godot/README.md) for V15 controls & features.