# Pleiadian Wars: Shadow of the Logos

A third-person superhero action-platformer in the manner of a PlayStation game of
2000, set in New Asterion, 2002. Moshe Reed swings, climbs and fights with the
Noetic Filament. Godot 4.7, Compatibility renderer, GDScript only.

**Status: vertical slice (0.1.0).** Missions 1-3 of 20, one boss of six. Tested by
scripts and screenshots; **no person has played it through yet.** See
[docs/STATUS.md](docs/STATUS.md).

## Play

Unpack the build for your system and run it. The Windows build is unsigned
(**More info**, then **Run anyway**) and has not been run on Windows.
From source: open `project.godot` in Godot 4.7 and press F5.

## Controls

| Action | Keyboard / mouse | Pad |
| --- | --- | --- |
| Move / camera | WASD / mouse | left / right stick |
| Jump (on a wall: leap off; with Up: burst upward) | Space | A |
| Swing (hold in the air; Jump reels in) | E | right trigger |
| Zip to what you aim at | F | left trigger |
| Punch / heavy (air: dive kick / slam) | left / right mouse, J / K | X / Y |
| Dodge, counter, let go of a wall | Q | B |
| Run, wall run | Shift | left stick click |
| Bind (shot) / pull (yank) | R / T | RB / LB |
| Barrier | G | D-pad down |
| Takedown, suspend, finisher, next line | C | D-pad up |
| Lock on / pause | Tab / Esc | right stick click / Start |

To climb, jump at a wall while pushing into it. Every action can be rebound.

## Develop

```bash
python3 tools/make_textures.py
```

```bash
python3 tools/make_audio.py
```

```bash
tests/run.sh
```

Screenshots (needs a display, or `xvfb-run`):
`godot --path . --rendering-driver opengl3 tests/shots.tscn -- /some/folder`

Build (needs export templates): `godot --headless --path . --export-release Linux`
and the same with `Windows`.
