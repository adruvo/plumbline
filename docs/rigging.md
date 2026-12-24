# Rigging

What the miner builds from the cable itself. Rules in `src/sim/mine_rigging.gd` and the files
beside it, numbers in `src/data/rig_table.gd`. Status and measures at the end.

## The rule in one breath

Hammer a piton in, press again: the cable behind you is **tied off** and stays in the mine as a
**fixed line**. From now on you are on a ring that runs on it. Along the line you slide down at
double speed and are pulled up without a bend; step off it anywhere and your live cable starts at
the ring. The line costs its length from the drum until you untie it.

- Lines make a tree that hangs from the winch: a new line starts where the ring of the last one is.
- `MineSim.rope` is only the **live** part, from the ring to the miner. Bends, heat, wear, roots and
  magnets of a line belong to the line. Cable used = all lines of this winch + the live part + grip.
- Touching any cell of a line clips the ring there, and the live cable is pulled in behind it.
- A line nothing ran on for two trips is wound in at the winch by itself, irons and ore with it:
  whoever forgets a line does not pay for it for long. A step out of the winch counts as a trip when
  the whole drum is tied off.
- Every winch has its own net. The net of another winch rests: nothing happens to it.

## Pieces

| Piece | From | Use |
|---|---|---|
| Hitch | the old line, layer 2 (at the latest the winch of the Ember Hall) | ties a line, 2 more irons |
| Hoist | the first lump that came up, at the latest the winch of the Ember Hall | on a line the send button hangs the bag on it: no hook used, one bag at a time |
| Weight | the second lump, at the latest the winch of the Iron Hall | 8 cheapest pieces hung on a hitch: riders and bags go up 1.6 times as fast and do not feel their load, the line saws through any plain rock it bends around and gets straight |

## Lodes: why he wants a line there

In the layers 2 to 5 the ore of the rock around has run together in places. They glow in the color of
their ore through the rock, 2 to 7 columns beside the way down, so that they are seen from the shaft.
Data in `src/data/lode_table.gd`, rules in `src/sim/rig_lodes.gd`.

- **A lump** is one piece as heavy as a full bag and more. No cable carries it. Tie a line in its cell
  and it hangs itself on: it climbs slowly, saws at every bend it passes, goes on while the miner digs
  or stands at the winch, and is paid when it is up. If the line tears it falls and lies there for
  another one. It lies at the end of a way with three or four bends, and each layer adds its own
  trouble to that way: a tight gallery in the shale, hot rock beside the line in the Kiln, magnets in
  the Vault, a valve and glands in the Living Rock.
- **A seam** is a side gallery with more good ore than two bags hold: worth several trips, and so worth
  a line and the hoist.
- The ore of a lode is taken out of the unseen rock around it. A mine holds no more ore than before:
  whoever leaves the lodes alone finds the rock beside them poorer, though not the rock along the shaft.
- A lump is the first of a vein: two more lie behind it, the next one is ready after a trip. So a line
  that is tied to one well is worth keeping whole.
- Who has the irons and knows the layer from another mine has two of them glow on his first way down.
  After that one lode is laid after a trip into the shale or deeper, about as deep as he goes and never
  deeper than his cable reaches. There are no seams before he has the hoist. Two wait below a winch at most; one he leaves alone for two trips does not keep the
  next one from coming.
- Where the mine is too full of rooms, small rooms that nobody has seen give way.
- Every lump that comes up is worth the next piece of the rigging.

## What a bad line costs

- Hot cells of the lines above count for a line too, and nine tenths of its heat run into the live cable
  that hangs from it: cutting a cable into pieces does not cool it.
- Irons lost with a line, and the iron of a hitch that tore, are not free. The keeper takes the price of
  the layer (`RigTable.IRON_PRICE`) out of the next sales, never more than half of one.

## Controls: the piton button, two presses at most

| Where | Press |
|---|---|
| anywhere | sets a piton, as always |
| on the piton just set | ties the line |
| at a hitch | hangs the weight when he owns one and has 8 pieces, else unties |
| at a hitch with a weight | takes ore, iron and cable back |
| at the winch, twice within 2 s | pulls every line in |

Keys, pad, mouse and touch have the button already. A picture over the hitch shows what the next
press does. Down held on a line follows it round its corners until it ends or the key is let go,
the reel button goes up. Send works as before, on a line it is the hoist.

## What it meets

| | A line | With a weight |
|---|---|---|
| Shale | a rider or a bag going up saws at every bend it passes | saws by itself, a bite a second, in every plain rock |
| Heat | has a heat of its own: more than 4 hot cells burn it through, water and dark gaps cool it | |
| Magnets | held cells cost cable, but neither winch nor bag feels them; a pulse stone cannot drag a miner on a line | hangs too heavy to be held: no extra cable |
| Living rock | stays open along the line and round the hitch | keeps a valve open |
| Glands, grubs | eat it through slowly, a tone stops them | |
| Hunters | run along lines at double speed; the eel parts a line, the salamander heats it, the crab stops what rides on it. All three go for a line on purpose while something climbs it, see below | |
| Runner | its bag changes onto the line at the ring and passes no bend | faster |
| Hammer | a tone that reaches the ring runs through the whole net | |
| Falling rock, blast | part it | |
| Heart | too heavy for a ring: the way to the winch becomes one live cable again, every bend counts | the shaft the weight made straight is the best way up |

| Cable | As a fixed line |
|---|---|
| Common line | torn, it holds above the tear |
| Spring | throws the rider up, 1.5 times as fast |
| Chain | no rock or blast parts it, it saws with its own bite |
| Hemp | every ride wears it at the bends |
| Root | grows on: costs half its length after two minutes |
| Glass | lights the way along it; too weak for a weight or the hoist |

**A line that parts** is gone with all that hangs on it. Its length and irons are back at the next
winch, ore falls where it hung. Whoever is on it loses his cable, as with any cut (the sheath saves
both). After any cut, reaching a whole line gives the cable back.

## The hunter at the line

What climbs a line creaks, and the hunters of the layers 2 to 4 hear it from 9 tiles away
(`src/sim/rig_prey.gd`). One sets out for the stretch just above the load. A sound and a word tell the
miner that something is after his line, a wave shows where. It gnaws for four and a half seconds before
it bites, twice as long as at the live cable. He can ride there and drill at it, strike his fork (the
tone runs through every line), or be back at the winch, where it sleeps again. From the second lump on,
a lump that sets off may wake one that lives beside the line. Chain is not to be bitten.

## No way to be locked in

A line lies only in open cells and is parted by rock that comes into them. Going along it costs no
cable, so whoever can stand at a place can ride home from it. Untying needs no iron, pulling in at
the winch frees everything, and a line that is lost gives its length back to nobody before that, so
the drum never owes more than it had.

## A clever player tries

- *Endless reach by chaining lines:* no, every tile of line comes off the same drum.
- *Dumping heat or wear into a line:* yes, once per iron. The line keeps it, burns first, and gives
  it back when untied.
- *Free ore on the weight:* it is his own ore, he gets the same back.
- *A hoist instead of coming home:* one bag at a time, slower than the winch, and air still runs out.
- *A bet about bends on a bent line:* the bends of the lines he hangs on count.
- *The heart on rails:* no rail for the heart.
- *Relics about pitons:* a hitch is no piton in the live cable; none of them counts it.

## Why a lazy player would bother

Without a line each trip starts with the same dull way down and ends with the winch groaning over
the same bends. One extra press on the way home makes the next way down twice as fast and the way
up smooth, and a cut above him is no longer the end of the trip. He never has to plan: pressing
twice where he turns round is already good play. He loses nothing by never doing it.

## Teaching

The mine shows it, one tip says the rest. The **old line** of an earlier miner hangs in a small gallery
with four bends, near the way down and about as deep as he goes, from the trip after he has been in the
shale. Every place in reach is looked at, so that nearly every mine has one. Touching it ties his cable
to it by itself: his first hitch. With Down held it leads him round its bends. A small lump lies right
before its end: it hangs itself on and climbs away over his head, and he has seen what a line is for.
The irons lie behind it, with the only tip there is: how to tie one. From then on the lodes glow beside
his way, a lump says that it wants a line, and the picture over a hitch shows what the next press does.
Missed on three trips, the irons lie at the winch. Contracts and the digs of the day and the week have no
rigging.

## Two jobs that ask for a line (a proposal, not built)

For the board of `docs/board.md`, each a row of `JobTable` and one rule. Both use what exists.

| Slip | From | Exact rule | What he does differently | Layers | Needs |
|---|---|---|---|---|---|
| The big one | smith | bring the marked lump home. It is twice as heavy as others and stops at every bend until the line has sawn it through or a weight hangs on the line | looks for the straightest way before he ties, digs a corner off, hangs a weight | 2 to 5 | the irons, a lump room (`RigLodes.lay_out`), pay on `Sign.LUMP_HOME` |
| Rope way | scholar | tie one line that ends within 2 tiles of his marked place, and send two bags up it on one trip | builds before he digs, stays below between the bags, keeps air for it | 3 to 5 | the hoist, a marked cell, `rig_hoists` counted on that line |

"The big one" in six words: *Bring the marked lump up whole.* "Rope way": *Two bags up from here.*
Both are off the board while he owns no irons, and neither is dealt on a Glass cable. A line that tears
is no failure: the lump lies there, the bag can be hung again. Payment as a share of `PAY`: 1.6 and 1.4.

## Saving

Save version 13, `rig` in the levels of a profile (0 to 3). A running mine saves every line with its
parent, way, pins, irons, weight, heat, wear, idle trips and the bags on it, what he owes for irons, and the
lodes: the lumps that wait, what is left of each vein and for how many trips it has waited
(`MineRigging.save`, `RigLodes.save`).

## Status and measures

Built as described. What lines earn a minute: `tools\balance.cmd yield 16`, the same 16 mines and the same
gear for all three, eight minutes each, layer by layer.

| Layer | Never, coins a minute | Used well, before the lodes | Used well | Used badly |
|---|---|---|---|---|
| 2, shale | 849 | -9 % | +45 % | -20 % |
| 3, Kiln | 3112 | +15 % | +46 % | +25 % |
| 4, Vault | 5348 | +5 % | +63 % | -10 % |
| 5, Living Rock | 7877 | -10 % | +60 % | -14 % |

One standard error is 5 to 16 points. The ore of a lode comes out of the rock around it, so whoever never
builds has a poorer mine than before the lodes: 18 percent in the shale, 5 in the Kiln, 4 better in the Living
Rock. In the Kiln the bad rigger gains, because he hoists bags in the cool galleries; what his lines burn there
does not eat that up, and dearer irons hurt the good rigger more than him.

The first career, `tools\balance.cmd rigging 32`, cable Line, 32 seeds:

| Measure | Found |
|---|---|
| Time to the heart: mines without the rigging, never used, well, badly | 20.5, 20.1, 20.6, 28.3 min, all won |
| Hitch, hoist, weight found after | 3, 10, 11 min (before: 3, 13, 17) |
| Lumps brought up in a career | 7 |
| Careers in which a hunter went for a line | 29 of 32 |
| Pairs of the table met in a career | 8 at least, 14 in the middle |

The picture of twelve lines in view costs 0.09 ms a frame (`rigging_many`: 0.06 of the processor for
drawing, 0.01 of the card, 0.02 of script; it was 0.3 before), the rules of twelve lines 0.05 ms a tick.

A bot plays faster than a player: his times are only good to compare.

**Left out on purpose:** turning the direction of the pull and hauling heavy things sideways (a puzzle
that the mine never asks for), the strongbox and the heart on the hoist (the last climb would be
empty), the mole that robs weights and quakes that aim at lines (loss without a way to answer it).
