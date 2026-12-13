# Plan

The goal is the 1.0 described in [gdd.md](gdd.md), "1.0 roadmap".

## Done: 0.2.0, three layers

- Layer 2 rule: the cable saws through shale. Layer 3 (the Kiln) with the heat rule, magma,
  steam vents, two ores, a lower winch in the Ember Hall and the gate as the new ending.
- Three cable types with a choice before each mine. Ten contracts. Eight rooms. Fourteen
  relics. Fifteen upgrade lines.
- Save version 5; old descents go on in the deeper mine (`MineSnapshot.upgrade_v1`).
- Ambience per layer, dig and break sounds per rock.
- The demo still ends at layer 3, limits in `DemoRules`.
- Fixed: a hit between the end of a hit-stop and the next frame left the game in slow motion.

## Done: 0.1.0, vertical slice

- Deterministic sim, taut cable around corners, digging, air, cargo, boulders, gas,
  dynamite, pitons, cut cable, surface sale, blackout, resumable descent.
- Bot and career runner, code drawn view, HUD, shop, menu, touch controls, procedural
  sounds, daily dig, English and Slovak, Steam adapter without writes while the app id is 480.

## Known weak spots (honest list)

1. **No music.** Only a synthesized drone per layer and effects.
2. **The miner is a small rigid sprite.** No real animation; the cable does not swing him.
3. **Money piles up at the end.** With the cables bought and the shop empty there is
   nothing left to buy. Endless depth and difficulty steps have to answer that.
4. Balance was tuned against the bot, not against people. The bot sees the whole map and
   rarely loses, so risk per cable type is only known from its cut and heat counts.
5. Every contract is finished by a script or a bot in the tests, which proves that it is
   possible, not that it is fun or fair for a person.
6. Touch controls are a plain button pad, never tested on a phone by hand.
7. The daily board shows only local scores until the game has its own Steam app id.

## Next: 0.3.0, reasons to go again

1. Difficulty steps 1 to 4, each one changing a cable rule, and a use for late money.
2. Layer 4 with its own cable rule (candidates: magnetic rock that pulls the cable, wind
   shafts that push it) and one new hazard.
3. Cable type 4, relics to 20, rooms to 14, contracts to 16, the weekly dig.
4. Miner animation (climb, hang, dig in four directions) and cable swing.
5. Playtest with people; retune prices and cable lengths from their runs.

## Later

Layer 5, the finale and endless depth; cables 5 and 6; difficulty steps to 8; music (a
shared system exists in a sibling project and waits for a decision); own Steam app id with
achievements, stats, boards and the demo app; Android on real devices.
