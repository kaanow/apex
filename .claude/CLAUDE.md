# Apex

**Standing reminder for every Claude session:** when you make an architectural decision, change behaviour or leave work in progress, update this file in the same session. Keep it short and factual. This file, not user-level memory, is the source of truth for the project.

## What it is
A gory side-scrolling action game in the style of Hollow Knight, where every creature is an apex predator. Godot 4.8, GDScript, GL Compatibility renderer. The owner plays on an Android phone, so touch in both orientations matters. It also ships for Windows, macOS and Linux, and is meant for itch.io eventually. Do not upload it anywhere without being asked.

## GitHub
The owner chose the `kaanow` account for this repo (usual default is voxelisKW). Do not ask again.

No pull requests: the owner asked for changes to be pushed straight to `main` (2026-12-29). Run the relevant `tools/check.sh` tests before pushing, because nothing else checks them.

## Layout
- `game.gd` world, camera, combat, finishers, loot, saving, menus, HUD, body screen. `mode` is title, play, pause, body, kill, help, dead or won. `Help` lists every move for the device in use, so update it when a control changes.
- `level.gd` four areas, one function each (`_cavern`, `_mire`, `_ridge`, `_throne`), carved from a 142 x 40 tile grid. Also the only physics: `slide()` moves a box against tiles. No Godot physics bodies.
- `player.gd`, `enemy.gd` movement and behaviour. `beast.gd` draws every animal in code from `SPEC`, including torn-off pieces (`only`), stumps (`_stump`), worn parts (`graft`) and their stitched joins (`_seam`).
- `parts.gd` 14 body parts: slot, source animal, effect text, drop chance. Effects live in `player.gd` and `game.gd`, checked with `player.has(id)`.
- `fx.gd` blood, arcs, gibs. `sfx.gd` sounds and music loops synthesised in code. `pad.gd` touch, keyboard, mouse and controller input. `dev` is the last one used and picks the prompts. Mouse events with `DEVICE_ID_EMULATION` are fingers and are skipped.
- There are no image or audio files. Fonts are Google Fonts under the Open Font License.

## Rules of the game
- 5 lives plus one hidden heart per area. Hits fill blood; 33 blood heals 1. Big animals stagger at 0 health and can be finished.
- Areas: Bone Cavern (learn the pounce, needed for the spike pit), Drowned Mire (swimming, sharks), White Ridge (ice, icicles, polar bear guardian), Carrion Throne (Old Ruin, final boss). You can walk back.
- Animals take `Enemy.TURN` seconds to face a player who gets behind them, and cannot attack until they have.
- One part per slot (head, claws, legs, back, tail). Each kill rolls a chance to drop a part you do not own; each miss adds 15%.
- Dens heal, save and bring the hunted back. Guardians and elites (`"elite"` in spawns) stay dead, by tag `area:spawn index`, so do not reorder spawns or hearts without bumping the save version.
- Saves are JSON at `user://apex.json`, plus a copy in the browser's localStorage through `window.apexStore`, defined in the export preset's head_include. Saved at dens, new areas, pickups, guardians and quitting. A new hunt erases parts.

## Checks
`tools/check.sh "reach1 reach2 reach3 reach4 parts saving input turns boss3 boss4"` runs in parallel, then `"shots1 shots2 shots3 shots4 looks"` for pictures in `out/` (needs Xvfb). `reach` explores an area with the real movement code, without enemies. `boss` is a simple bot with typical parts; it wins about half its fights.
Builds: `tools/build.sh` makes a zip each for Windows (x86_64), macOS (universal), Linux (x86_64) and web in `build/`, which is not committed. macOS is only ad-hoc signed, not notarised, and Windows is unsigned. `icon.png` comes from `tools/check.sh icon`. For the web build, then run `node tools/webtest.js <url> <picture prefix> <width> <height>` with Playwright. It checks touch, and that a hunt survives a reload.
