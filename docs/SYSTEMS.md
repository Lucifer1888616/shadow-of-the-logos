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
| `src/actors/humanoid.gd` | Jointed figures, per-outfit gear and all animation |
| `src/actors/minhapi.gd` | The seven-armed vision |
| `src/actors/` (rest) | Enemy AI, Iron Jackal, projectiles |
| `src/world/props.gd` | Vehicles, street furniture, water towers, drone |
| `src/world/traffic.gd` | Pedestrians and moving cars |
| `src/world/harbor.gd` | Iron Harbor |
| `src/world/hazards.gd` | Fire, the Mother Plant, caged growers |
| `src/world/construct.gd`, `visions.gd` | The Mantid artificial world, the false-goddess puzzle |
| `src/world/transit.gd` | Subway trains, the escorted scientist |
| `src/world/underground.gd`, `tower.gd` | Subway, laboratory, Meridian Tower |
| `src/world/level.gd` | `block()` geometry merged per texture and region, baked light and shadows |
| `src/world/city.gd`, `undercroft.gd` | The three levels |
| `src/missions/missions.gd` | Mission data |
| `src/missions/mission_runner.gd` | Carries out objectives, checkpoints, trial, arena |

## Movement

States: ground, air, swing, wall, ceiling, zip, act (attacks), dodge, hurt, dead,
mantle (climbing a ledge). Releasing jump early shortens it; a press just before
landing is remembered; a hard landing while moving rolls; letting go of a swing
on the way up throws you further, with a somersault.
Swinging is a rope constraint: beyond the rope length the outward speed is removed.
**Physical** swinging needs real geometry to hold. **Assisted** (default) uses
geometry when it can, the open sky when it cannot, and adds a small push.
Walls must be near vertical; levels are built from axis-aligned boxes, so curved
and sloped surfaces are not handled.

## Adding a mission

Add objectives in `missions.gd`. Types: `reach`, `use`, `stat`, `defeat`,
`break`, `rescue`, `chase`, `boss`, `stealth`, `free`, `fire`, `rescue_many`,
`protect`, `touch`, `escort`, `discern`. `cp` sets the checkpoint; `say` is dialogue.
Raise `BUILT` and add the mission to `tests/test.gd`'s loop (automatic up to `BUILT`).

## Enemies

Heavy blows and the uppercut (heavy after two light blows) knock thugs and
gunners down. Thug (melee), gunner (ranged, keeps distance), brute (ignores light blows unless
bound), drone (flies). At most two wind up at once. They steer directly and stop
at ledges; there is no navigation mesh.

## Figures

Each outfit is one 256x256 atlas (`assets/tex/body_*.png`, drawn by
`tools/make_textures.py`); the atlas layout is documented there and mirrored by
the `Rect2` constants in `humanoid.gd`. Parts are welded at build time into one
skinned mesh; parts marked `soft` bend across neighbouring joints. To add a character, paint an atlas and
list its gear in `Humanoid.GEAR`.
