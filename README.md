# Pleiadian Wars: Shadow of the Logos

A third-person superhero action-platformer in the manner of a PlayStation game of
2000, set in New Asterion, 2002. Moshe Reed - **Ganja Man**, the seven-leaved
hero of the goddess Min-Hapi - swings, climbs and fights with living cannabis
rope, and guards her sacred herb. Godot 4.7, Compatibility renderer, GDScript only.

**Status: campaign complete, unplaytested (0.5.0).** All 20 missions and six major bosses are in. Tested by
scripts and screenshots; **no person has played it through yet.** See
[docs/STATUS.md](docs/STATUS.md).

## Trailer

[![Watch the Ganja Man commercial](docs/images/trailer.png)](downloads/ganja-man-trailer.mp4)

[Watch the commercial](downloads/ganja-man-trailer.mp4) (62 seconds, 22 MB).

![Ganja Man, a rooftop swing and Seven Leaves](docs/images/screens.png)

**Mature content:** cannabis is a central theme of the story.

## Play

Download a build, unzip it and run the file inside:

- [Linux](downloads/ganja-man-linux.zip): `shadow-of-the-logos.x86_64`
- [Windows](downloads/ganja-man-windows.zip): `shadow-of-the-logos.exe`. Unsigned
  (**More info**, then **Run anyway**) and not yet run on Windows.
- [macOS](downloads/ganja-man-macos.zip): `Pleiadian Wars- Shadow of the Logos.app`,
  for Intel and Apple Silicon. Not notarised and not yet run on a Mac. Open it
  once, then allow it under **System Settings > Privacy & Security**.

From source: install [Godot 4.7](https://godotengine.org/download), open
`project.godot` and press F5. Licences for what the builds contain are in
[downloads/NOTICES.md](downloads/NOTICES.md).

## Controls

| Action | Keyboard / mouse | Pad |
| --- | --- | --- |
| Move / camera | WASD / mouse | left / right stick |
| Jump (on a wall: leap off; with Up: burst upward) | Space | A |
| Swing (hold in the air; Jump reels in) | E | right trigger |
| Zip to what you aim at | F | left trigger |
| Punch / heavy (air: dive kick / slam) | left / right mouse, J / K | X / Y |
| Uppercut (launches) | two punches, then heavy | X X Y |
| Rope dash-kick | zip while aiming at or locked on a foe | left trigger |
| Seven Leaves (when charged) | V | D-pad left |
| Dodge, counter, let go of a wall | Q | B |
| Run, wall run | Shift | left stick click |
| Bind (shot) / pull (yank) | R / T | RB / LB |
| Barrier | G | D-pad down |
| Takedown, suspend, finisher, next line | C | D-pad up |
| Lock on / pause | Tab / Esc | right stick click / Start |

Dodging at the last moment slows time. Landing hits and dodging well charge
Seven Leaves. Every third foe down drops a healing bud. Finishing a mission in
one run earns a grade (S, A, B or C).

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

To see movement as film strips, run `tests/strips.tscn` the same way.
To look over every model and pose:
`godot --path . --rendering-driver opengl3 tests/models.tscn -- /some/folder`

Build (needs export templates): `godot --headless --path . --export-release Linux`
and the same with `Windows` or `macOS`.
