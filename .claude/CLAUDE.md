# Apex

**Standing reminder for every Claude session:** when you make an architectural decision, change behaviour or leave work in progress, update this file in the same session. Keep it short and factual. This file, not user-level memory, is the source of truth for the project.

## What it is
A gory side-scrolling action game in the style of Hollow Knight, where every creature is an apex predator. Godot 4.8, GDScript, GL Compatibility renderer. The owner plays on an Android phone, so touch in both orientations matters.

## GitHub
The owner chose the `kaanow` account for this repo (usual default is voxelisKW). Do not ask again.

## Layout
- `game.gd` world, camera, combat, finishers, loot, HUD, body screen. `mode` is title, play, body, kill, dead or won.
- `level.gd` map carved from a tile grid in `_init`, and the only physics: `slide()` moves a box against tiles. No Godot physics bodies.
- `player.gd`, `enemy.gd` movement and behaviour. `beast.gd` draws every animal in code from `SPEC`, including torn-off pieces (`only`) and worn parts (`graft`).
- `parts.gd` body parts: slot, source animal, effect text, drop chance. Effects live in `player.gd` and `game.gd`, checked with `player.has(id)`.
- `fx.gd` blood, arcs, gibs. `sfx.gd` sounds synthesised at start-up. `pad.gd` touch and keyboard input.
- There are no image or audio files. Fonts are Google Fonts under the Open Font License.

## Rules of the game
- 5 lives. Hits fill blood; 33 blood heals 1. Big animals stagger at 0 health and can be finished.
- The pounce, from the shrine, is needed to cross the spike pit. Eagle Wings may also be able to cross it; that is allowed.
- One part per slot (head, claws, legs, back, tail). Each kill rolls a chance to drop a part you do not own; each miss adds 15%. Parts survive death and a new hunt, but not closing the page: nothing is saved to disk yet.

## Checks
`tools/check.sh "reach parts boss shots looks"` runs in parallel. `reach` explores the map with the real movement code, without enemies. `parts` asserts every part's effect. `boss` is a simple bot, about 5 wins in 20 at best. `shots` and `looks` write pictures to `out/` and need Xvfb.
Web build: `godot --headless --path . --export-release Web build/web/index.html` (no threads), then `node tools/webtest.js <url> <picture prefix> <width> <height>` with Playwright.
