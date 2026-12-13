# Plumbline - game design

Mining roguelite on a cable. Target: Steam, 12.99 to 14.99 USD at 1.0; mobile later.
References: Dome Keeper, A Game About Digging A Hole, Wall World, SteamWorld Dig.

This document describes what is in the repository now (three layers) and marks what is only
planned (see "1.0 roadmap" at the end). Numbers live in `src/data/`; when they disagree with this text, the data
is right and this text is stale.

## The hook

The miner hangs on a visible cable from the winch at the surface. The cable records the
route: it bends around every corner the miner turned, and it is the lifeline.

- **Length is a hard limit.** The cable is a taut rope wrapped around tile corners. Its
  length is the real path length, so a straight shaft reaches deeper than a winding one.
- **Bends cost time.** Holding "reel in" winches the miner back along the cable. Every
  bend since the last piton adds friction and slows the winch.
- **It can be cut.** A boulder that comes down on the cable cuts it. The cargo drops where
  the miner stands and the miner has to climb out on foot, slower, for a new cable.
- **Air runs down** the whole time below ground. Out of air means blackout: the descent is
  lost with everything carried.

So every block is a question: one more block means more cable, one more bend and less air.

**Rule for everything we add: no upgrade, relic or cable may let the player ignore the
cable.** Upgrades make it longer, faster or tougher. None removes length, bends, heat or
the danger of a cut.

## Core loop

1. Dig down from the winch. Push into a tile to dig it. Four directions, grid locked.
2. Fill the bag with ore. Copper, silver, gold in layer 1; azurite and starglass deeper.
3. Reel in (or walk) back to the surface. Ore is sold on arrival, air and items refill.
4. Spend the money in the winch house on fifteen upgrade lines.
5. Dive again, deeper. Break the seal under layer 2 and start the old winch in the Ember
   Hall: a second surface with its own shop, where the cable starts again.
6. From there cross the Kiln and break the gate under it to win.

Money and upgrades belong to the profile and stay between descents. The mine belongs to
the descent: a blackout, a win or "open a new mine" in the shop digs a fresh one from a
new seed. Relics belong to the mine too.

## World

31 tiles wide, 124 deep, generated from one seed (`MineGenerator`).

| Rows | Layer | Rock | Holds | The cable |
| --- | --- | --- | --- | --- |
| 0 to 27 | 1 Topsoil | dirt, stone, caves | copper, silver, gold, boulders | bends and length |
| 28 to 59 | 2 Shale Deeps | shale, hard rock, gravel | gold, azurite, starglass, gas | saws through shale |
| 60 to 61 | Seal | armored seal plates | needs drill power 3 or dynamite | |
| 62 to 64 | Ember Hall | open cavern | the lower winch, the demo ends here | starts again |
| 65 to 115 | 3 Kiln | basalt, obsidian, slag, hot seams | fire opal, sunstone, magma, vents | heats up |
| 116 to 117 | Gate | needs the best drill | breaking it wins | |

Tiles have hit points and armor. Drill power minus armor is the damage per hit; a drill
that cannot beat the armor only clangs.

### One cable rule per layer

- **Layer 2 saws.** Reeling in pulls the cable through the shale corners it bends around.
  After enough pull the tile breaks: the route gets straighter by itself, but what lay on
  that tile comes down. Bending around shale on purpose is a tool.
- **Layer 3 burns.** Cable that lies beside glowing rock heats up, from 0 to 100 percent.
  At 100 it burns through. Four hot seams cross the whole Kiln, each with cool gaps, and
  the generator guarantees one column through every seam with no hot rock beside it. Reeling
  in, a cooler route or the winch cool the cable.

### Rooms (8)

Two or three handmade rooms are stamped into each layer, different ones in every mine: old
camp, lost cargo (strongbox), flooded pocket, broken winch (spare cable), rockfall vault,
crystal cave, relic shrine, old furnace. Shapes and contents: `RoomTable`. A contract can
ask the generator for certain rooms.

## Cables (3)

Chosen on a screen before every mine from the second one on. The first is free, the others
are bought once. They replace "one character".

| Cable | Good | Bad | What it changes |
| --- | --- | --- | --- |
| Splice line | full length, a cut can be tied again at the broken end | heats up quickly | a cut is a climb, not the end of the dive |
| Spring line | stretches almost a third past its end and snaps back | shorter, bends slow it more | reach for one more ore, then let go |
| Anchor chain | two cuts per trip bounce off, saws twice as fast, stays cool | short and heavy when a lot is out | straight, brutal routes |

## Hazards

- **Boulders and gravel** fall when the tile under them is opened, after a short wobble.
  On the miner they cost air. On the cable they cut it.
- **Gas pockets** (layer 2) flood nearby tunnels for a few seconds. Air drains five times
  faster in the cloud.
- **Water** (flooded pockets) slows the miner, uses more air, drains when opened from below
  and turns lava into slag.
- **Crystal** shatters as a whole cluster when one tile breaks.
- **Magma** (layer 3) runs down every open tunnel when its pocket is opened, burns the
  cable and sets into slag after a while.
- **Steam vents** (layer 3) blow on a fixed beat, with a hiss before every blast. The jet
  costs air and heats the cable.
- **Dynamite** is the player's own hazard: a 3 by 3 blast on a fuse, which loosens
  everything above it.

## Upgrades (15 lines)

Cable length, drill bit, air tank, cargo bag, headlamp, winch motor, cable grease, spiked
boots, pitons, dynamite, ore scanner, steel sheath, heat jacket, rescue beacon, survey map.
Values and prices: `UpgradeTable`.

- **Pitons** pin the cable where the miner stands: bends above the piton stop counting for
  winch friction. They are picked up again when the miner reels past them.
- **Steel sheath** saves the cable from one cut per trip.
- **Ore scanner** makes ore glint through unexplored rock around the miner.
- **Heat jacket** slows the heating of the cable, it never stops it.
- **Rescue beacon** sells a part of the bag after a blackout.
- **Survey map** shows the old rooms of a mine before the first dig.

## Relics (14)

Found in chests, one effect each for the rest of that mine. Ten of them change a rule:

| Relic | Effect |
| --- | --- |
| Wire saw | the cable saws ordinary rock in every layer |
| Splicing knife | any cable can be tied again after a cut |
| Drag hook | ore that falls within three tiles jumps into the bag |
| Breathing pin | no air is used beside a set piton |
| Counterweight | the fuller the bag, the faster the winch |
| Geode heart | falling boulders burst into ore |
| Guardian bell | the first blackout brings the miner home without the bag |
| Ember coil | the hotter the cable, the faster the winch |
| Shaped charge | dynamite blasts a shaft five tiles down |
| Brass canary | gas does no harm |

The other four change numbers: Lodestone, Silk spool, Iron lung, Hungry bit. A relic that
would do nothing (a knife on the splice line, the coil above the Kiln) is not offered.
Fixed, known effects; nothing is sold as a random reward.

## Contracts (10)

Handmade goals on fixed seeds, opened from the main menu. The client lends the kit and the
cable, so a contract tests the player, not the shop. Ore sold in a contract is not paid out;
the reward is paid in full once and a quarter of it on repeats. They unlock with the deepest
layer reached. Goals: copper in four dives, depth with one bend, a fast sale, a strongbox,
silver without a cut, sawing, visiting rooms, gold on the smallest tank, opals below 60
percent heat, the gate. Data: `ContractTable`.

## Controls

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and dig | WASD or arrows | left stick or D-pad | four way pad |
| Reel in (hold) | Space | A | Reel in button |
| Set piton | Shift | X | Piton button |
| Dynamite | Q | Y | Dynamite button |
| Shop (at a winch) | E | RB | Shop button |
| Pause | Escape | Start | Pause button |

All game actions can be rebound in the settings.

## Feel and look

Darkness, a warm headlamp, ore that glints. All art is drawn in code: a 28 px tile atlas
with a matching normal and glow atlas (`TileAtlas`), lit per pixel by a shader that reads
the sim's light field (`MineView`). The cable is a smooth polyline with sag and sway that
tightens and turns from mint to amber to red as it runs out. Dust on every hit, crack
stages on tiles, rising pitch on ore streaks, shake and hit-stop on cave-ins and blasts,
a red edge and a beeping tank when the air is low. Two diegetic gauges arc around the
miner (air left, cable right); the same numbers are in the HUD.

Each layer has its own ambience loop, back wall and tint; the Kiln glows from the seams
themselves. Every rock has its own dig and break sound. The three cables are drawn
differently (twisted rope, coils, links) and glow when they are hot.

Palette: umber black, bone white text, verdigris accent, lamp amber and coin gold.
Fonts: Big Shoulders (display) and Outfit (text), both OFL.

## Retention

- Depth record in the HUD and the menu, toast on a new record.
- Layer reveal banner on first entry into a layer.
- "Next goal" in the HUD: the cheapest upgrade not yet owned with a progress bar that
  counts the ore in the bag.
- Daily dig: the same mine for everybody on a UTC day, a fixed kit, one descent. Score is
  sold value plus five per meter of depth, sent to a per day leaderboard through
  `Platform.backend`.

## Demo and money

Premium game with a demo. The demo ends when layer 3 is reached (the Ember Hall), with a
"wishlist the full game" screen. It has two of the three cables and the first four
contracts. All limits are in one place: `DemoRules`. No in-game purchases are planned for
the PC version. On mobile the model is free to try with one unlock (`Entitlements`); the
same wall offers the unlock there.

## 1.0 roadmap

What "finished" means. Own designs only: no content, names or art from other games.

| | Now | 1.0 |
| --- | --- | --- |
| Layers | 3 | 5 and a finale |
| Cable types | 3 | 6 |
| Relics | 14 | 30 |
| Contracts | 10 | 30 |
| Set-piece rooms | 8 | 25 |
| Hazards | 7 | 12 |
| Difficulty steps | 1 | 8 |
| Seeded modes | daily | daily and weekly |
| After the ending | a new mine | endless depth |
| Price | | 12.99 to 14.99 USD |

Why: players of comparable games praise the loop, the digging, the pixel art and the music.
They complain about doing the same thing all the time, runs that look alike, a single
character, no save during a run, an abrupt ending, money without use at the end and upgrades
that make digging itself irrelevant. Each layer therefore adds one new rule for the cable,
cables stand in for characters, rooms and contracts make mines differ, a descent is always
saved, and no upgrade goes around the cable.

**Not planned:** waves of enemies against a base, co-op at 1.0, paid random rewards.
