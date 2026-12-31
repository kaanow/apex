# Apex

A gory side-scrolling action game about apex predators. You are a white tiger. Cross four areas, kill what else hunts there, wear what falls off, and take down Old Ruin, the grizzly.

Open the folder in Godot 4.8 and press Play.

| | Touch | Keyboard and mouse | Controller |
|---|---|---|---|
| Move and aim | Left thumb | WASD or arrows | Left stick or d-pad |
| Jump | Jump | Space | A |
| Claw | Claw | J or left click | X |
| Pounce, once learned | Pounce | L, Shift or right click | B, RB or RT |
| Heal | Hold heal | Hold H | Hold Y, LB or LT |
| Body parts | Body | I or Tab | View |
| Pause | Pause | Esc or P | Menu |

F11 or Alt+Enter switches fullscreen on a computer. On a Mac use Ctrl+Cmd+F, because macOS keeps F11 for Show Desktop. The menu lists every move under How to play.

## Builds

`tools/build.sh` makes zips for Windows, macOS, Linux and web in `build/`. It needs Godot 4.8 and its export templates.

The macOS app is not notarised, so the first launch is blocked. Try to open it once, then choose Open Anyway in System Settings, Privacy & Security. Windows may show a SmartScreen warning: choose More info, then Run anyway.
