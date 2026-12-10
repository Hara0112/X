# Astral Legends: Luneth scaffold (Godot 4.3+)

Project skeleton plus a first code pass for **Luneth, the Astral Wind Dancer**.
Open this folder in Godot 4.3+, press F5. Luneth and the training dummy have **no art yet**,
so nothing is drawn; watch the Output panel for hit logs. This code has not been run in the
engine yet, so expect to fix small errors on first launch.

## Keyboard test controls
WASD/arrows move, J attack, Space dash, U/I/O/P skills 1-4, L Wind Dance.

## Layout
- `luneth/scripts/`: controller (state machine, dash, hit scans), combat (4-stage normals), skills (data-driven timelines), combo system, flow system, wind mark, mastery, animation mapper.
- `luneth/data/`: all balance numbers (adjustable). Frames are 60 FPS; distances assume a 640x360 viewport.
- `luneth/animations|effects|weapons|audio/`: empty asset folders awaiting real art and sound.
- `luneth/ui/`: touch HUD goes here (Phase 7).
- `game/`: training dummy and hurtbox for testing.

## Animation naming (for the AnimatedSprite2D SpriteFrames)
`<action>_<dir>` with dir in e, se, s, sw, w, nw, n, ne. Wind Dance variants: `wd_<action>_<dir>`.
Actions: idle, walk, run, dash, hit, death, victory, wind_dance_start, attack_1..attack_4,
gale_rend, gale_rend_followup, tempest_waltz, astral_mirage, celestial_requiem.

## Status
See `docs/PROGRESS.md`.
