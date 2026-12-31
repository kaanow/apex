# Apex

**Standing reminder for every Claude session:** when you make an architectural decision, change behaviour or leave work in progress, update this file in the same session. Keep it short and factual. This file, not user-level memory, is the source of truth for the project.

## What it is
A gory side-scrolling action game in the style of Hollow Knight, where every creature is an apex predator. Godot 4.8, GDScript, GL Compatibility renderer. The owner plays on an Android phone, so touch in both orientations matters. It also ships for Windows, macOS and Linux, and is meant for itch.io eventually. Do not upload it anywhere without being asked.

## GitHub
The owner chose the `kaanow` account for this repo (usual default is voxelisKW). Do not ask again.

No pull requests: the owner asked for changes to be pushed straight to `main` (2026-12-29). Run the relevant `tools/check.sh` tests before pushing, because nothing else checks them.

## Layout
- `game.gd` world, camera, combat, finishers, loot, saving, menus, HUD, body screen. `mode` is title, pass (screen between eras), play, pause, body, heir (choosing the heirloom), kill, help, dead or won. `Help` lists every move for the device in use, so update it when a control changes.
- `level.gd` sixteen areas, one function each, carved from a 142 x 40 tile grid. Also the only physics: `slide()` moves a box against tiles. No Godot physics bodies.
- `player.gd`, `enemy.gd` movement and behaviour. `beast.gd` draws every animal in code from `SPEC`, including torn-off pieces (`only`), stumps (`_stump`), worn parts (`graft`) and their stitched joins (`_seam`).
- `swamp.gd` draws the Coal Swamp animals, their parts on other bodies, and the amphibian's head. `eras.gd` does the same for the Dinosaurs, the Ice Age and the Martians.
- `parts.gd` 54 body parts, at least two for every slot in every era (owner's request, 2026-12-31): era, slot, source animal, effect text, drop chance. Effects live in `player.gd` and `game.gd`, checked with `player.has(id)`.
- `fx.gd` blood, arcs, gibs. `sfx.gd` sounds and music loops synthesised in code. `pad.gd` touch, keyboard, mouse and controller input. `dev` is the last one used and picks the prompts. Mouse events with `DEVICE_ID_EMULATION` are fingers and are skipped.
- There are no image or audio files. Fonts are Google Fonts under the Open Font License.

## Eras
- `Level.ERAS` holds the order: Coal Swamp (areas 4-6), Tyrant Days (7-9), Long Winter (10-12), modern (0-3), War of the Worlds (13-15). Area numbers are in saves and tags, so never renumber; append new areas to `NAMES`, `PALS` and the list in `load_area`, plus the per-area arrays in `Weather` and `Sfx.music`. Use `Level.era_id(idx)` for anything that depends on the era.
- The aliens are H. G. Wells's (owner's request, 2026-12-31: pop-culture aliens that are out of copyright). Martians, handling-machines (`handler`), flying-machine (`flyer`), fighting-machine (`tripod`) from The War of the Worlds, 1898; `selenite` from The First Men in the Moon, 1901. Draw only from the books' text, never from a film, album or later artwork, which may be protected.
- Moves, one per era: slam, pounce (`dash`), roar (up and pounce: holds small prey, breaks ice tile 6, drops icicles), `deflect` (a claw in the moment something strikes), `twice` (second pounce in the air). The modern shrine gives the pounce to a hunt that skipped the dinosaurs (saves from before 0.7), otherwise `deflect`. So the last era must not need the slam or the roar.
- Hazards: `sky` (meteors), `chase` (fire front after the tyrant dies, `game.burn`), tar (tile 7, `tarry`), `lifts` (columns of light), `"glass"` spawns (earlier animals the Martians kept; they drop nothing).
- Heirlooms and hearts pile up, so the world pushes back per heirloom (owner found the late game too easy, 2026-12-31): ordinary animals and the modern guardians get 20% more health and 7% more speed for each (`game.bring`, `game.pace`), later guardians 10% and 2%. `game.force` is what a blow costs: ordinary animals hit for 2 from three heirlooms, guardians for 2 after three eras and 3 from four heirlooms. Small prey also strikes twice more often. Slow claws add their slowness. When adding parts, run `--boss16 --strong0` to `--strong3` and the same with `--pack`. Killing the tripod is the ending; Old Ruin no longer is.
- The rex is the one animal that attacks backwards: its tail, with its own warning.
- One predator spirit, a new body each era (`ERAS[].body`): amphibian `amph`, `raptor`, `sabre`, `tiger`, then `apex`. Moves and hearts carry over. Parts do not, except one heirloom chosen at the end of an era (`player.heirs`, `game.ascend`). Heirlooms are always on (owner's request, 2026-12-31): `player.has` counts them, `player.worn` never holds them, they cannot be taken off or chosen again, and a worn part of the same slot adds to them (`player.count`), so write new effects as sums, not either/or, and word them that way in `parts.gd` ("+2 damage", never "hits for 3"). A plain number is only for a separate strike, such as a tail's. No walking back between eras.
- The Coal Swamp teaches the slam (`player.slam`, `game.slam`): it breaks rotten wood (tile 5, which `tile()` reports as rock) and flips pedes, whose plates stop claws except from behind. Slam shares the pounce button: alone until the pounce is learned, then with down.
- Beginner lessons (run, jump, claw, heal, wall jump, hidden hearts) belong in Steaming Shallows, the first area, not in the modern ones.
- Areas: Steaming Shallows (slam), Drowned Forest (gulpers, fire vents), Burning Peat (the Pale Queen, a giant scorpion). Insects bleed green.
- There is one hunt on the menu (owner's request, 2026-12-31); a new one asks before replacing it. `other` inside the save still holds an earlier hunt, out of sight: do not erase it. Save version is still 1; new keys are optional when loading.

## Rules of the game
- 5 lives plus one hidden heart per area. Hits fill blood; 33 blood heals 1. Big animals stagger at 0 health and can be finished.
- Areas: Bone Cavern (shrine just before the spike pit), Drowned Mire (swimming, sharks), White Ridge (ice, icicles, polar bear guardian), Carrion Throne (Old Ruin, final boss). You can walk back.
- Animals take `Enemy.TURN` seconds to face a player who gets behind them, and cannot attack until they have.
- One worn part per slot (head, claws, legs, back, tail), on top of the heirlooms. `Beast.graft` maps a slot to a list of ids, worn part last, built by `player.dress()`: call that after changing `worn` or `heirs`. Each kill rolls a chance to drop a part you do not own; each miss adds 15%.
- Dens heal, save and bring the hunted back, all of them; any within `ROOM` of the player wait in `due` until there is space. Guardians and elites (`"elite"` in spawns) stay dead, by tag `area:spawn index`, so do not reorder spawns or hearts without bumping the save version.
- Saves are JSON at `user://apex.json`, plus a copy in the browser's localStorage through `window.apexStore`, defined in the export preset's head_include. Saved at dens, new areas, pickups, guardians and quitting. A new hunt erases parts.

- Every leg takes its step from `Beast.gait()`: lifted feet swing forward, planted ones move back. `tools/check.sh gait` checks it; run it under Xvfb for pictures.

The title screen shows `config/version`. Raise it in `project.godot` and `export_presets.cfg` with every release, because that is how the owner tells versions apart.

## Speed
The first five-era version ran at 32 to 58 fps on an M2 MacBook in fullscreen, so watch the cost of a frame. `Level` draws bare rock itself and everything else in `Part` sections, which Godot skips off screen. `Beast` only redraws near the view, and torn pieces stop once they lie still. `tools/check.sh "perf0 perf1 perf2 perf3"` prints draw calls and triangles per area; add `--bare` after `--perfN` by hand for script time alone.

## Checks
Test numbers are area number plus 1. `tools/check.sh "reach1 ... reach16 parts saving input turns swamp late extras boss3 boss4 boss7 boss10 boss13 boss16"` runs in parallel, then `"shots1 ... shots16 looks eras later"` for pictures in `out/` (needs Xvfb). `reach` explores an area with the real movement code, without enemies. `boss` is a simple bot with typical parts and heirlooms (`--bossN --bare` by hand for none); it wins about half its fights (the tripod about a quarter).
Builds: `tools/build.sh` makes a zip each for Windows (x86_64), macOS (universal), Linux (x86_64) and web in `build/`, which is not committed. macOS is only ad-hoc signed, not notarised, and Windows is unsigned. `icon.png` comes from `tools/check.sh icon`. For the web build, then run `node tools/webtest.js <url> <picture prefix> <width> <height>` with Playwright. It checks touch, and that a hunt survives a reload.
