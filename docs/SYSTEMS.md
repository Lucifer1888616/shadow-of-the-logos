# Systems

| Path | What it does |
| --- | --- |
| `src/core/game.gd` | Settings, input map and rebinding, progress, three save slots |
| `src/core/main.gd` | Low-resolution viewport, level lifecycle, all menus |
| `src/core/sfx.gd` | Sound pool and looping music |
| `src/render/ps1.gdshader` | Vertex snapping, affine warping, vertex light, fog, screen-door alpha |
| `src/render/post.gdshader` | Ordered dithering to 15-bit colour |
| `src/render/meshkit.gd` | Boxes and tapered prisms |
| `src/player/player.gd` | Movement states, filament, combat |
| `src/player/camera_rig.gd` | Orbit camera, wall avoidance, lock-on |
| `src/actors/` | Figures and animation, enemy AI, Iron Jackal, projectiles |
| `src/world/level.gd` | `block()` geometry merged per texture and region, baked light and shadows |
| `src/world/city.gd`, `undercroft.gd` | The three levels |
| `src/missions/missions.gd` | Mission data |
| `src/missions/mission_runner.gd` | Carries out objectives, checkpoints, trial, arena |

## Movement

States: ground, air, swing, wall, ceiling, zip, act (attacks), dodge, hurt, dead.
Swinging is a rope constraint: beyond the rope length the outward speed is removed.
**Physical** swinging needs real geometry to hold. **Assisted** (default) uses
geometry when it can, the open sky when it cannot, and adds a small push.
Walls must be near vertical; levels are built from axis-aligned boxes, so curved
and sloped surfaces are not handled.

## Adding a mission

Add objectives in `missions.gd`. Types: `reach`, `use`, `stat`, `defeat`,
`break`, `rescue`, `chase`, `boss`. `cp` sets the checkpoint; `say` is dialogue.
Raise `BUILT` and add the mission to `tests/test.gd`'s loop (automatic up to `BUILT`).

## Enemies

Thug (melee), gunner (ranged, keeps distance), brute (ignores light blows unless
bound), drone (flies). At most two wind up at once. They steer directly and stop
at ledges; there is no navigation mesh.
