# DOUBLE CROSS

An original comedy espionage adventure inspired by the nostalgic feeling of Spy vs. Spy on PS2.

> **Status:** Playable **Slice 1: Hotel Havoc (V13 Upgrade Everywhere Pass)** in `godot/` (Godot 4.x Mobile renderer, 2-player vertical/horizontal split-screen & 1P vs AI). Working title, character names, and final `.glb` art remain pending joint creator approval. Everything is kept 100% original (no black-and-white Spy vs. Spy characters).

## Current Visual & Gameplay Direction
- **Primary Style:** Neon Cyber Spies × Modern PS2 Evolution (stylized 3D low-poly faceted `ArrayMesh` geometry, ~1,800 triangles target per playable spy)
- **Color Split:** Electric Cyan (Agent Cyan / P1) vs. Hot Magenta (Magenta Rival / P2) for instant split-screen readability
- **Characters:** Expressive cartoon humans with broad top-heavy coats perched on long toothpick-skinny stilt legs, oversized pointy noses, expressive 3D mouths, and 4 slapstick disguises (Spy Coat, Tiny Tux & Stache, Overloaded Bellhop, Lamp Stealth)
- **Engine Target:** Godot 4.x (Mobile renderer friendly, 2-player horizontal & vertical split-screen + Pair A/B controller hot-plug via `HorizonTogetherMatrix`)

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
└── godot/                          # Godot 4.x playable vertical slice (V13)
    ├── project.godot
    ├── addons/                     # S.I.R.E. x HORIZON Inspector & Recorder
    ├── data/
    ├── scenes/
    ├── scripts/
    ├── shaders/
    └── tests/
```

See [docs/art_direction/ART_SPEC.md](docs/art_direction/ART_SPEC.md) for the visual direction handoff and [godot/README.md](godot/README.md) for the V13 Upgrade Everywhere Pass details.