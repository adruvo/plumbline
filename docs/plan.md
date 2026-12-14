# Plan

The goal is the 1.0 described in [gdd.md](gdd.md), "1.0 roadmap".

## Done: 0.5.0, reasons to play again

- Measured first: after the first win a bot took the lift to the last hall, five minutes, no choice
  left. Now three charts lie on the table after a win, three layers are played, and a chart has one
  of seven natures that let the cable rule of one layer into the others, and an order.
- Six profiles, five careers each, careful bot, a new cable and shift every time
  (`tools\balance.cmd again 6`):

  | | Career 1 | Careers 2 to 5 |
  | --- | --- | --- |
  | Minutes | 19 to 35 | 5 to 24, median 10 |
  | Layers played | 5 | 3 |
  | Relics taken | 8 to 19 | 2 to 14, median 6 |
  | Orders filled | none yet | one per career |
  | Bends on the cable | 4.6 to 6.2 | 6.1 to 9.7 |

- Root line and glass line, ten relics that orders open, nine rooms, nests of grubs, twelve
  contracts, shifts 7 and 8. A chest shows two relics, one is taken.
- The touch controls are painted: a wheel, a drum with the player's own cable, tool lids. Every
  finger is followed on its own.
- A new ambience of eight seconds per layer and sounds for everything new, limited below the peak.
- Found by the bots and fixed: a miner who set a piton and held reel at once hung on it forever.
- Save version 8.
- Minutes to the heart from no gear, two careers per cell (careful / careless). All of them won:

  | Shift | Line | Spring | Chain | Hemp | Root | Glass |
  | --- | --- | --- | --- | --- | --- | --- |
  | 0 | 25 / 33 | 22 / 22 | 23 / 25 | 26 / 22 | 25 / 25 | 20 / 22 |
  | 1 | 19 | 21 | 24 | 25 | 28 | 22 |
  | 2 | 24 | 23 | 21 | 21 | 27 | 21 |
  | 3 | 23 | 22 | 21 | 27 | 26 | 23 |
  | 4 | 23 / 23 | 25 / 27 | 24 / 26 | 30 / 26 | 21 / 20 | 21 / 23 |
  | 5 | 24 | 32 | 29 | 22 | 22 | 23 |
  | 6 | 26 | 25 | 31 | 24 | 27 | 22 |
  | 7 | 25 / 31 | 30 / 23 | 25 / 26 | 26 / 24 | 23 / 32 | 22 / 24 |
  | 8 | 28 / 32 | 24 / 23 | 23 / 33 | 30 / 33 | 21 / 28 | 23 / 27 |

  Blackouts per career in the cells with both: careful 0.3, careless 0.8.
- No relic wins a mine alone (`tools\balance.cmd relics 7 0`, the same seven mines from the Ember
  Hall with and without it). Time: from 32 percent less (Ember coil) to 6 percent more. Money: from 9
  percent less (Geode heart) to 49 percent more (Knotted string, which wins fewer mines). The
  Worm gear was too strong and now needs three bends for a step. Eight relics change nothing for
  the bot, because it does not use pitons, dynamite or full bags on purpose.

## Done: 0.4.1, quality round

No new content. The first ten minutes were looked at like a new player would, then:

- The surface and the heart are painted on the pixel grid of the tiles, with light, dithered sky
  and small motion. The heart hangs in a sling on the cable and rides up to the headframe.
- The first tips name the key and say the next step. The shop starts with five cards, the cable
  is asked for when there is a choice, the goal and shop hints wait for the first ore, the cable
  cards lost a paragraph each. Slovak was read through on every screen.
- Found and fixed: a cable along a right-hand wall did not count as "in the hole", so the Living
  Rock grew over it and jammed the winch for good. This, not the strain, lost the heart for careful
  players. They now bring it up in 24 of 24 tries (5 before) and lose it 0.6 times on the way,
  careless ones 3.2 times.
- Found and fixed: a miner held next to an air pin could stay there forever. The pause menu can
  end a dive, the bot goes home when it has dug nothing for 30 seconds. A winch no longer reaches through the floor.
- Cable on the right and under a ceiling now counts for heat and magnets like cable on the left.
  The Kiln heats 15 percent slower in return, and the gate contract has 8 dives.
- Shift 2 takes 4 m per cut and stops at 16 m, shift 6 takes 1 m per dive. Hemp frays a little
  slower, climbs faster after a cut and strains less at a bend under the heart.
- Three hitches found by the full tour are gone: the bot behind the main menu plans in the
  background, the heart is painted when the mine opens, leaving a mine saves in the background.
- Bot careers from no gear to the heart, 4 to 8 per cell, minutes (careful / careless):

  | Shift | Line | Spring | Chain | Hemp |
  | --- | --- | --- | --- | --- |
  | 0 | 24 / 28 | 28 / 26 | 28 / 29 | 27 / 34 |
  | 4 | 22 / 28 | 30 / 28 | 27 / 31 | 25 / 33 |
  | 5 | 25 / 32 | 29 / 28 | 31 / 37 | 31 / 45 |
  | 6 | 32 / 37 | 33 / 35 | 29 / 43 | 29 / 36 |

  Every one of them finished. Before, shift 4 on hemp took a careless bot 51 minutes and shift 5
  66, with one career in three not finished.
- Code: `Loose`, `Parts`, `HudBanner`, `TileOverlays` replace copies; dead texts and constants gone.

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

1. **No music.** Only ambience and effects.
2. Balance is tuned against bots, not people. The natures, orders, shifts and the endless depth
   were only played by bots.
3. Late money is still more than anybody needs. Other charts cost 4000, that is a small drain.
4. Every contract is finished by a script or a bot in the tests, which proves that it is
   possible, not that it is fun or fair for a person.
5. The touch controls were tried on an emulator, never with real thumbs.
6. The daily and weekly boards show only local scores until the game has its own app id.
7. The bot picks relics from a fixed list. Which relic people like is not known.

## Next: people

1. Playtest with people; retune prices, shifts, the strain of the heart and cable lengths from
   their runs. Find out where they stop, and whether they read the charts.
2. Something to do with late money that is not a number.
3. Real phones, Android frame times in layer 5.

## Later

Music (a shared system exists in a
sibling project and waits for a decision); own Steam app id with achievements, stats, boards
and the demo app; Android on real devices.
