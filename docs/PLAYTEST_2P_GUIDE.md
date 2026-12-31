# DOUBLE CROSS V16 — 30-Minute 2-Player Story Playtest Guide

Grab your sister, pick your spy coats, and run through the full 5-chapter **"Operation: Prism Heist"** campaign (~5–6 minutes per chapter = **25–30 minutes total**)!

---

## 1. Quick Launch

### Option A — 1-Command Launcher (Linux / macOS)
```bash
./play_2p_story.sh
```

### Option B — Godot 4.3 Editor (Windows / macOS / Linux)
1. Open **Godot 4.3** (`4.3-stable`).
2. Import `godot/project.godot`.
3. Press **F5** (Play). It opens straight into the **V16 2-Player Story Hub**!

### Recommended Setup for Your First 30-Min Trial
- **Mode:** `MODE: 2P STORY CO-OP (30-MIN)` *(default!)* — zero friendly fire, shared intel checklist, healing **Co-Op High-Fives**, and 60-damage boss punches! *(Switch to `2P STORY RIVALRY` anytime for classic sibling sabotage!)*
- **Time:** `5 MIN` per chapter *(default — gives plenty of time for all 3 acts and secret dossiers without feeling rushed).*
- **Split:** `VERTICAL` (side-by-side) or `HORIZONTAL` (top-and-bottom — press **`Tab`** anytime mid-game to flip!).
- **Recommended Loadout:**
  - **P1 Vex (Cyan):** `Umbrella` or `Magnet Case` (pulls dropped intel from across the room!)
  - **P2 Zara (Magenta):** `Boxing Glove` (60 dmg punch vs. bosses in Co-Op!) or `Bounce Suit` (high jump!)

---

## 2. Controls Cheat Sheet

### Shared Keyboard (Zero Controllers Required)

| Action | **P1 — Vex (Cyan)** | **P2 — Zara (Magenta)** |
| :--- | :---: | :---: |
| Move | `W A S D` | `Arrow Keys` |
| Jump | `Space` | `Enter` |
| Dash (i-frames!) | `X` | `;` (Semicolon) |
| Sneak / Defuse / Reclaim | `Left Shift` | `Right Ctrl` or `'` (Apostrophe) |
| Interact / Hide / Exit | `F` | `.` (Period) |
| Use Gadget | `E` | `/` (Slash) |
| Cycle Gadget Wheel | `C` | `M` |
| Cycle Disguise Outfit | `Q` | `,` (Comma) |
| Plant Trap (hurts guards/boss!) | `T` | `B` |

### Gamepad Controls (1 Hybrid or 2 Controllers)

| Action | Xbox / Standard Pad |
| :--- | :---: |
| Move | Left Stick |
| Jump / Advance Story | `A` |
| Use Gadget | `X` |
| Plant Trap | `B` |
| Interact / Hide | `Y` |
| Cycle Disguise | `LB` |
| Dash (i-frames!) | `RB` |
| Sneak | `LT` / `L3` |
| Gadget Wheel | `RS` / `R3` |
| Pause | `Start / Menu` |

> **Tip:** Plug in 1 or 2 controllers on the Main Menu and click **`SWAP P1/P2 INPUTS`** to swap who gets the gamepad vs. keyboard!

### Safety & Handy Hotkeys
- **`Esc`** (or Pad `Start`): Pause Menu (`Resume`, `Restart Chapter`, `Main Menu`)
- **`R` / `1` / `2` / `3`**: Protected during active play — only work on Pause / Victory so shared-keyboard hands never accidentally reset your heist!
- **`H`**: Toggle full Controls Guide drawer
- **`N`**: Toggle spy-jazz walking bassline music
- **`Tab`**: Cycle Vertical Split / Horizontal Split / 1P view
- **`F4`**: Return to Main Menu

---

## 3. How Every Chapter Plays (3-Act Loop)

1. **ACT 1 — The Heist (~2–3 min):** Work together to grab the glowing amber **Master Briefcase (`[CASE]`)** and loot all **4 Safes** (`FILM`, `CARD`, `RING`, `CODE`). Follow your character's orbiting **3D Objective Arrow**!
   - *Tip:* Bump into each other for a **Co-Op High-Five** (`+20 HP`, speed boost, `+50 PTS` each, confetti!).
   - *Tip:* Duck inside a **Wardrobe** (`F` / `.`) to hide from CCTV/guards and gently regenerate `+3.5 HP/s`!
   - *Tip:* Hit the **Spy Espresso Bar** (`+35 HP` + turbo speed boost!).
2. **ACT 2 — Boss Showdown (~1–2 min):** The instant all 5 items are secured, **General Clockwork** slams into lockdown! Blast him using the glowing **Floor Overload Pads** (`-80 HP`), drop the **Chandelier**, plant **Traps** (`T`/`B`), or punch him with **Boxing Gloves** (`-60 HP` in Co-Op!). At 50% HP he hits **Phase 2 Overdrive** — jump/dash his shockwaves!
3. **ACT 3 — Mezzanine Escape (~30 s):** Boss scrapped! Sprint up to the **Mezzanine Extraction Pad** (green arrow) to launch the chapter outro cutscene and move straight into the next venue! *(Safety net: if the timer hits `0:25` with all intel collected, the escape vehicle lands automatically so you never get softlocked.)*

---

## 4. The 5 Chapters (~30-Min Trial Map)

| Chapter | Venue | Unique Interactive Toy | Secret Lore Dossier Spot |
| :--- | :--- | :--- | :--- |
| **CH 01** | **Hotel Havoc** | **Grand Neon Piano** — lure guard away! | Mezzanine center-west (`-1.2, 3.3, -6.2`) |
| **CH 02** | **Clockwork Underlab** | **Cryo-Vent Launch Pad** — rocket to mezzanine! | Mezzanine east (`3.8, 3.3, -6.4`) |
| **CH 03** | **Neon Orient Express** | **Emergency Brake Lever** — dramatic jolt! | Mezzanine far-west (`-7.6, 3.3, -6.0`) |
| **CH 04** | **Funhouse Mirage** | **Carnival Bumpers & Carousel** — `+25` bounces! | Mezzanine east (`6.2, 3.3, -6.1`) |
| **CH 05** | **Aegis Sky-Vault HQ** | **Orbital Laser Sweep** + **Golden Mk.II Boss** | Mezzanine center (`0.0, 3.3, -6.5`) |

At the end of **CH 05**, you'll unlock the **30-Minute Campaign Complete!** scoreboard with total team score, stars (`/15`), playtime, bosses defeated, Co-Op High-Fives, secret dossiers (`/5`), and sibling superlatives!

---

## 5. Quick Playtest Checklist (For Feedback Afterward)
- [ ] Were P1 & P2 controls comfortable on your keyboard / controllers?
- [ ] Did the story intros, mid-match radio banter, and outro cutscenes feel funny & easy to advance without accidental skips?
- [ ] Was the 3-Act pacing (`Loot → Boss → Escape`) clear from the top Objective Bar and 3D arrows?
- [ ] Did the Act 2 Boss difficulty feel fun and fair (especially Mk.II in CH 05)?
- [ ] Which chapter, gadget, or set-piece got the biggest laugh?
- [ ] Any HUD overlap, stuck spy, or sound volume tweak you want next?
