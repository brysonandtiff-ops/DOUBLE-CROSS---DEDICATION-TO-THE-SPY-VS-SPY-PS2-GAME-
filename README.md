# DOUBLE CROSS

An original comedy espionage adventure inspired by the nostalgic feeling of Spy vs. Spy on PS2.

> **Status:** Playable **V14 — Operation: Prism Heist** in `godot/` (5 playable visual playgrounds, Story Campaign, 2P vertical/horizontal split-screen & 1P vs AI, Godot 4.x Mobile renderer). Working title, character names, and final `.glb` art remain pending joint creator approval. Everything is kept 100% original (no black-and-white Spy vs. Spy characters).

## The 5 Playable Story Chapters
1. **CH 01: Hotel Havoc** — Grand Neon Art Deco Hotel (`Neon Escape Chopper`)
2. **CH 02: Clockwork Underlab** — Subterranean Villain Lab (`Escape Drill-Pod`)
3. **CH 03: Neon Orient Express** — Speeding Luxury Spy Train (`Rooftop Aero-Hook`)
4. **CH 04: Funhouse Mirage** — Ridiculous Neon Spy Carnival (`Spy Hot-Air Balloon`)
5. **CH 05: Aegis Sky-Vault HQ** — Secret Orbital Spy Headquarters (`Stealth Extraction Jet`)

## Repository Structure
```text
├── COPYRIGHT.md
├── README.md
├── docs/
│   ├── art_direction/
│   │   ├── ART_SPEC.md
│   │   └── CREATIVE_VOTES.md
│   └── technical/
│       └── SPLIT_SCREEN_BUDGET.md
└── godot/                          # Godot 4.x playable 5-chapter slice (V14)
    ├── project.godot
    ├── addons/                     # S.I.R.E. x HORIZON Inspector & Recorder
    ├── data/
    ├── scenes/
    ├── scripts/                    # actors, ai, core, main, story, ui, world
    ├── shaders/                    # All 5/5 canonical HORIZON shaders active in-scene
    └── tests/
```

See [docs/art_direction/ART_SPEC.md](docs/art_direction/ART_SPEC.md) for the visual direction handoff and [godot/README.md](godot/README.md) for V14 details.