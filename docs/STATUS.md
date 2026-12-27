# Status

## Built and checked by `tests/run.sh`

- Walking, jumping, dodging; climbing, wall crawl, outer corners, vaulting,
  wall jump, ceiling crawl; swinging in both modes; zipping onto walls.
- Punch combo, binding shot, yank, brute armour, takedown, barrier, enemy
  attacks, death and checkpoint retry.
- All 20 missions reach their ending and every checkpoint loads safely; the last
  rolls the credits.
- Sentinel front armour, sweeping beams, AION-7's phases, all six Faces of the
  Cube, and letting go.
- Moving and phantom platforms, the false-goddess puzzle, Mantis Prime's and
  the Hollow Prophet's phases.
- Trains hit and can be halted; the escort waits, walks and can be lost;
  Amphibinoids leap; the Pale Serpent's three phases.
- The button-only bot climbs all three tiers of Meridian Tower.
- Lookouts patrol, a silent takedown raises no alarm, being seen does; the
  harbor water returns Moshe to the quay; fire hurts and is smothered by shot
  and barrier; burners can destroy the Mother Plant.
- Iron Jackal's three phases.
- Time trial, arena, saving, loading, key rebinding.
- Rope dash-kick, Seven Leaves, hit chain, slow time on a late dodge, healing
  drops, mission grades. The radar, zip marker and off-screen warnings were
  checked by eye only. Grade thresholds and charge rates are untuned guesses.
- Pedestrians walk, cars drive and brake for Moshe, the uppercut launches and
  the launched enemy gets up.
- Held and tapped jumps, early jump presses, landing rolls, smooth ledge climbs,
  camera distance against a wall.
- Triangle counts: ordinary characters within 1,200; the hero, the Jackal and
  Min-Hapi within 1,500. Min-Hapi has seven arms.
- A bot using only buttons: climbs to the relic, crosses the chasm, climbs out
  of the vaults and up the clock tower.

The mission tests move the player between goals by teleport and defeat enemies
directly. They prove the scripting, not that the fights are fun or fair.

## Not checked

- No human playtest: feel, camera, difficulty and pacing are unjudged.
- Animations were checked as film strips (`tests/strips.tscn`), not watched live.
- Frame rate on real hardware. Renders here used software OpenGL.
- A physical controller. The Windows build on Windows.
- How the audio sounds. It was generated and never listened to.

## Distribution

The game presents cannabis favourably and centrally. Expect a mature age rating,
and check each store's and country's rules on drug content before release.

## Before calling it finished

A person needs to play all twenty missions. Expect unreachable spots, fights
that are too hard or too easy, and camera trouble the tests cannot see.

## Missing from the brief

- The Broker (mission 4) is a lesser
  boss with no phases.
- The button-only bot has walked only parts of missions 1, 2 and 10. No mission's
  difficulty is tuned (the Mother Plant, the escort and the Serpent most of all).
- The escorted scientist walks a straight line and ignores traffic.
- Districts: Meridian Heights is only its tower; Subterranean Asterion only the
  subway and one laboratory; Ashfield and
  Old Dominion are only corners of the downtown map; no building interiors
  except the vaults.
- Amphibinoid, Mantid and machine enemy types beyond the drone.
- Prerendered-style cinematics and a concept art gallery.
- Protective barriers block all damage but have no shape in the world beyond a
  cylinder; there are no environmental puzzles beyond breaking machinery.
- Dense crowds, and traffic on east-west streets. Pedestrians walk fixed loops.
- Animations are procedural, not keyframed; no character has facial animation.
- Voice acting. Dialogue is subtitled.

## Known limitations

- Enemies steer straight at the player and can snag on obstacles.
- Surfaces must be axis-aligned boxes.
- Swinging can carry you well past a goal.
- The city still makes a few hundred draw calls.
- The camera can clip close to walls in narrow gaps.
