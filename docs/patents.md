# Patents: one of two in every hall

The shop was a queue: 32 careers of the bot ended with six different kits. Now the shop sells only what
everybody needs, and what makes one mine different from the next hangs in the halls.

## The rule

- In each of the three halls two machines hang on the wall, one to the left of the winch and one to the right.
  **Whoever walks up to one is asked which of the two he wants**, on one page with both cards (`RelicPopup`), the one he
  stands at first. No price. Until 0.33.0 he simply had it, and what the two do stood on plates in the rock, cut at the
  edge of the screen and under the dials.
- A patent is for this mine only. Whoever walks over to the other machine is asked again, and can keep what he has
  (Escape does that). The panel under the purse says that two patents hang here as long as he has none.
- **Three trips are a trial.** After that it is bolted on.
- A miner who takes the lift past a hall picks one of its two at the start, on the two cards of a chest.
- Endless mines keep the patents. Contracts, the daily and the weekly dig have none: their kit is fixed.

| Hall | Left | Right |
|---|---|---|
| Ember | **Long drum**: 25 m more cable, but no more than 10 pieces in the bag | **Twin hook**: a bag twice the size, but every bend slows the winch twice as much |
| Iron | **Rivet gun**: nine more pitons, but a quarter less air | **Plumb drill**: twice the bite with one bend at most, half with more than three |
| Living | **Breather line**: the whole cable gives air, but a cut is a blackout | **Fuse line**: one stick goes off at every piton, its ore lands in the bag, the cable is spared |

Every one is a question about how the line lies. The long drum wants few pieces of good ore, far away; the twin
hook wants a straight way home. The rivet gun makes a crooked line cheap, the plumb drill forbids it. The
breather line punishes every risk of a cut, the fuse line wants iron all along the wall: with the rivet gun it is
a string of holes, with the plumb drill it hardly goes off. Eight sets, six cables.

## The shop

Ten lines instead of seventeen, two in each of five groups: cable and pitons, drill and dynamite, tank and winch,
bag and runner, lamp and tuning hammer.

| Gone | Where its use went |
|---|---|
| Cable grease | every step of the winch slows less at bends |
| Heat jacket | every step of the cable stands more heat |
| Spiked boots | nowhere: speed is a straight line and a good winch |
| Ore scanner | the tuning hammer |
| Steel sheath | the shear pin (relic) and the workbench underground |
| Rescue beacon | the lost pack, since 0.21.0 |
| Survey map | the echo stone (relic) shows the next rooms |

**Old saves:** what was paid for the seven lines goes back into the purse, once (save version 14).

## Relics

- One record each in `RelicTable`: name, what it needs to be of use, what it changes in the kit, whether it is
  closed at first, whether it is still dealt. What a relic or a patent does in the mine is in one file,
  `PerkRules`; the rest of the sim asks there and never by name.
- No longer in chests: lodestone, silk spool, iron lung, hungry bit, last inch. They were numbers. A mine in
  progress keeps the ones it has.
- Stronger, because hardly anybody would take them: canary (gas gives air), geode, plumb bob, green lung, pulley,
  shear pin, reversed pole, echo stone.

## Charts

Each of the three charts names a relic of its own, one that is still closed, and that is the one its order opens.
The order pays by how hard the nature is, 1500 for a hollow mine to 2400 for a living one.

## How it is measured

- `tools\balance.cmd patents`: minutes to the heart for six cables and eight sets. Wanted: at least four sets within
  15 percent of the best for a cable.
- `tools\balance.cmd timeline`: the sets the bot chose and how many different ends 32 careers have. Wanted: no set
  above 40 percent, at least 20 ends.
