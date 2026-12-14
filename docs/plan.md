# Plan

The goal is the 1.0 described in [gdd.md](gdd.md), "1.0 roadmap".

## Done: 0.4.0, the bottom

- Layer 5, the Living Rock: dug holes heal shut except along the cable. Two ores, glands and
  valves as hazards, its own look and sound, a fourth winch.
- The finale: the heart comes up on the cable the player laid, or it does not. An ending scene
  that names the cable. Endless depth below it with a local best list.
- 18 contracts (one at least in every layer), 20 relics, 16 rooms, shifts 5 and 6.
- Hemp is no longer both the fastest and the safest cable: it frays both ways, burns, and a
  parted rope means a slow climb. Glowing rock heats the cable faster in the Kiln. Quakes of shift 4
  look for the ceiling over the cable.
- The hitches are measured and gone: `FrameWatch` fails the autoplay tour when a frame is late.
- Warnings that repeat are one text; the goal panel names a goal worth having (`GoalRules`).
- Save version 7, snapshot format 4: old descents go on above the new layer.

## Done: 0.3.0, reasons to go again

- The HUD never covers the miner: narrow gauges, and the camera keeps him clear of every
  panel (checked in every frame by the `walls` part of the autoplay).
- The miner has ten poses, painted in code (`MinerPainter`), and swings on the cable.
- Layer 4, the Magnet Vault: rock that holds the cable, spark veins, pulse stones, two ores,
  four rooms, a third winch, the lock as the new ending.
- Hemp rope as the fourth cable. Every cable has its own way to fail; a full bag slows the
  winch; the air gauge shows what the way home costs.
- Four shifts, paid starts in the lower halls, one more level for four upgrades.
- Weekly dig with a local best list.
- Careless and greedy bots next to the careful one (`MineBot.Style`).
- Save version 6, snapshot format 3: old descents go on above the new layer.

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
2. Balance is tuned against bots, not people. Shifts 1 to 6, layer 5 and the endless depth
   were only played by bots.
3. Late money has no use once every upgrade and lift is paid. Endless depth gives a reason to
   dig, not to earn.
4. Every contract is finished by a script or a bot in the tests, which proves that it is
   possible, not that it is fun or fair for a person.
5. Touch controls are a plain button pad, never tested on a phone by hand.
6. The daily and weekly boards show only local scores until the game has its own app id.

## Next: 0.5.0, people

1. Playtest with people; retune prices, shifts, the strain of the heart and cable lengths from
   their runs. Find out where they stop.
2. Cable 5 with its own way to fail, and rooms to 20.
3. Something to do with late money that is not a number.
4. Touch controls tried on real phones, Android frame times in layer 5.

## Later

Cable 6; difficulty steps to 8; rooms to 25; music (a shared system exists in a
sibling project and waits for a decision); own Steam app id with achievements, stats, boards
and the demo app; Android on real devices.
