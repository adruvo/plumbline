# Plumbline - game design

Mining roguelite on a cable. Target: Steam, 7.99 USD, a 6 to 8 hour arc; mobile later.
References: Dome Keeper, A Game About Digging A Hole, Wall World, SteamWorld Dig.

This document describes what is in the repository now (the vertical slice) and marks what
is only planned. Numbers live in `src/data/`; when they disagree with this text, the data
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

## Core loop

1. Dig down from the winch. Push into a tile to dig it. Four directions, grid locked.
2. Fill the bag with ore. Copper, silver, gold in layer 1; azurite and starglass deeper.
3. Reel in (or walk) back to the surface. Ore is sold on arrival, air and items refill.
4. Spend the money in the winch house on twelve upgrade lines.
5. Dive again, deeper. Break the seal under layer 2 and enter the Ember Hall to win.

Money and upgrades belong to the profile and stay between descents. The mine belongs to
the descent: a blackout, a win or "open a new mine" in the shop digs a fresh one from a
new seed. Relics belong to the mine too.

## World

31 tiles wide, 68 deep, generated from one seed (`MineWorld.generate`).

| Rows | Layer | Rock | Holds |
| --- | --- | --- | --- |
| 0 to 27 | 1 Topsoil | dirt, stone, caves | copper, silver, gold, boulders, relic chests |
| 28 to 59 | 2 Shale Deeps | shale, hard rock | gold, azurite, starglass, gas pockets, boulders |
| 60 to 61 | Seal | armored seal plates | needs drill power 3 or dynamite |
| 62 and below | 3 Ember Hall | open cavern | entering it wins the slice |

Tiles have hit points and armor. Drill power minus armor is the damage per hit; a drill
that cannot beat the armor only clangs.

## Hazards

- **Boulders and gravel** fall when the tile under them is opened, after a short wobble.
  On the miner they cost air. On the cable they cut it.
- **Gas pockets** (layer 2) flood nearby tunnels for a few seconds. Air drains five times
  faster in the cloud.
- **Dynamite** is the player's own hazard: a 3 by 3 blast on a fuse, which loosens
  everything above it.

## Upgrades (12 lines, 37 levels)

Cable length, drill bit, air tank, cargo bag, headlamp, winch motor, cable grease, spiked
boots, pitons, dynamite, ore scanner, steel sheath. Values and prices: `UpgradeTable`.

- **Pitons** pin the cable where the miner stands: bends above the piton stop counting for
  winch friction. They are picked up again when the miner reels past them.
- **Steel sheath** saves the cable from one cut per trip.
- **Ore scanner** makes ore glint through unexplored rock around the miner.

## Relics (5)

Found in chests, one effect each for the rest of that mine: Lodestone (ore sells for 25%
more), Silk spool (bends slow the winch half as much), Iron lung (30% more air), Hungry bit
(drill power +2, air drains 20% faster), Brass canary (gas does no harm). Fixed, known
effects; nothing is sold as a random reward.

## Controls

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and dig | WASD or arrows | left stick or D-pad | four way pad |
| Reel in (hold) | Space | A | Reel in button |
| Set piton | Shift | X | Piton button |
| Dynamite | Q | Y | Dynamite button |
| Shop (at the surface) | E | RB | Shop button |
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

Premium game with a demo. The demo is the slice: it ends when the Ember Hall is reached,
with a "wishlist the full game" screen. No in-game purchases are planned for the PC
version. On mobile the model is free to try with one unlock (`Entitlements`).

## Planned for the full game (not in the repository)

Layers 3 to 6 with their own rock, ore and hazards (lava, flooding, cave-ins that follow
the player), about 25 relics, cable types (elastic, armored, conductive), anchors that
move the winch, a contract board, cosmetics, music.
