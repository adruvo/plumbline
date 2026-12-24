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
| Hoist | winch of the Ember Hall | on a line the send button hangs the bag on it: no hook used, one bag at a time |
| Weight | winch of the Iron Hall | 8 cheapest pieces hung on a hitch: riders and bags go up 1.6 times as fast and do not feel their load, the line saws through any plain rock it bends around and gets straight |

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
| Hunters | run along lines at double speed; the eel parts a line, the salamander heats it, the crab stops what rides on it | |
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

The **old line** of an earlier miner hangs in a small gallery with four bends, near the way down and
about as deep as he goes, from the trip after he has been in the shale. Every place in reach is
looked at, so that nearly every mine has one. Touching it ties his cable to it by itself: his
first hitch. With Down held it leads him round its bends to the irons at its end, and the reel
pulls him up past them as if there were none. The next time he hammers a piton in, the picture over
it shows the knot. Missed on three trips, the irons lie at the winch. Contracts and the digs of the
day and the week have no rigging.

## Saving

Save version 13, `rig` in the levels of a profile (0 to 3). A running mine saves every line with its
parent, way, pins, irons, weight, heat, wear, idle trips and the bags on it
(`MineRigging.save`).

## Status and measures

Built as described. Measured with `tools\balance.cmd rigging` (32 careers of a bot, cable Line, the
same seeds each time) and `tools\autoplay.cmd 1920x1080 rigging_many`:

| Measure | Asked | Found |
|---|---|---|
| Time to the heart with lines against without | within 15 percent | +1.2 percent (20.7 against 20.5 min) |
| The same, lines used badly | - | +21 percent, all 32 won |
| Careers that used hitch, hoist, weight | 30 of 32 | 32, 32, 30 |
| Pairs of the table met in a career | 5 | 8 at least, 10 in the middle |
| Hitch, hoist, weight found after | first hour | 3, 13, 17 min |
| Frame with 12 lines in view, without a cap | no slower | 1.7 ms against 1.4 ms without lines |

The other cables, 16 careers each, lines used well: Spring -8, Chain +3, Hemp +6, Root -7, Glass +4
percent, all won. Weight used in 14, 15, 15, 15 of 16 (Glass can have neither weight nor hoist, and
meets 4 pairs at least, 5 in the middle). Used badly, Glass costs +80 percent and Chain +58.

A bot plays faster than a player: his times are only good to compare.

**Left out on purpose:** turning the direction of the pull and hauling heavy things sideways (a puzzle
that the mine never asks for), the strongbox and the heart on the hoist (the last climb would be
empty), the mole that robs weights and quakes that aim at lines (loss without a way to answer it).
