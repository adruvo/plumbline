# Hunters

Five beasts that read the cable, and what there is to lose. Body and senses in `src/sim/mine_hunter.gd`,
one file of behavior each (`src/sim/hunt_*.gd`), numbers in `src/data/hunter_table.gd`, what a held cable
does in `src/sim/cable_hold.gd`.

## The rule

A hunter never just hurts. It does something to the **line of the cable**, that can be seen, and that a miner
who understands cables can prevent, undo or use. Whatever only took a bit of ore or air is gone.

What all share: they sleep in a den and hear the drill and the winch from 9 tiles, the warden from 14. Only the eel feels
who is in its water without a sound. They set out, get ready
(the pose with the mark over it), then hold on. A drill in the face drives one off while it gets ready or holds,
a tone of the hammer drives off mole and eel and shakes the other three loose for five seconds and never away, a blast or a falling rock finishes it.
When the winch brings the miner to the place it holds, it lets go. So nobody is ever locked in. A piton or the winch also makes it
drop a piece of good ore, the hammer does not.

## The five

| | Mole, 1 | Eel, 2 | Salamander, 3 | Crab, 4 | Warden, 5 |
|---|---|---|---|---|---|
| **Reads** | where the cable hangs free: above the last piton it is too tight | the cable, or a leg, in its water | the warm cable: gets on it high up | bends: nothing else gives it a hold | the way home: gets on at the top |
| **Does** | digs a real tunnel to it and hauls the cable into it: longer, with new bends | winds up slack, a tile at a time, and when none is left winds him in | runs down the cable to him and heats every tile it is on | sits down on a bend, which stays even when the rock is gone; the winch crawls | sews the shaft shut from the top down, a stitch every few tiles |
| **Costs him** | cable and time | reach, then air | the cable, when it burns | time | time and air on the way home |
| **Seen before** | dust trickles from the wall it will come through | rings on dark water, a fin | the top of the cable glows, and the glow comes closer | ticks and scrapes on iron, sparks at the bend | a pale light climbs down behind him |
| **Answers** | stand still; a piton over it; drill; tone | go round the pool; open its floor so that it lies dry; reel three tiles running; a piton under the pool; drill, tone | a piton: it does not cross iron; water on the way; a tone gives him five seconds; drill when it arrives | hang straight; reel three tiles running; blast; a tone gives him five seconds; drill at it | go home early; pitons keep the way open; ride up at it on the winch; tone tears all stitches and sends it back to the top; meet it with the drill |
| **Used** | its tunnel is dug for nothing, through hard rock too, and ore in it falls out | its pool on hot rock or lava | melts obsidian and slag beside the cable, so a bend can melt out of it | carries what hangs under it: bends over it do not slow the winch | while it sews, the rock forgets to heal: side ways stay open |
| **A tied line** | cannot be hauled, it is iron at both ends: tying off frees him | held like a cable in its water | runs down it and heats it, stops at the hitch | stays on its bend, the winch is slow | sews the way whatever hangs in it |
| **A job** | its new bends spoil the plumb line | winds in whoever swims for something | burns the cable the bell hangs on | the winch crawls while a clock runs | stitches on the way home cost the time of a clock |

No two do the same: one lengthens, one winds in, one burns, one locks, one shuts the door.

The mole and the crab take hold within sight of him when they can. What works farther up the cable has a small plate
with its head at the edge of the screen (`HunterBadge`), yellow while it holds.

**Fixed lines.** Tying off frees from the mole only: there is no slack left to haul. The salamander runs on and burns
the line until it meets iron or water, the crab stays on its bend, the warden sews on. The mole, the salamander and the
crab also go for a line while a load climbs it, see "The hunters at the line" in [rigging.md](rigging.md).

## First meeting

The first one of a kind lives beside its answer, and one short tip says what it is after, not what to press.
Mole and warden: two pitons lie on the way. Eel: the floor of its pool is one tile thick over a hole. Salamander:
a pocket of water. Crab: dynamite.

## Two at once

A beast is dealt on the first trip into its layer that has a place for it, and the eel stays at home in its pool until it
was beaten. From the second meeting on another kind may live near by: the mole in the shale and in the Kiln, the salamander in
the Vault, the crab in the Living Rock, any of them in the endless mine. They do not love each other:

| | |
|---|---|
| Mole digs into the pool | the pool runs out, the eel lies dry |
| Salamander reaches the crab | the iron gets hot, the crab lets go; the salamander loses its heat and goes |
| Salamander reaches the pool or the eel | it goes out |
| Warden reaches the crab | sews it in: it stays and carries, but slows nobody any more |
| Mole and salamander, mole and warden | the mole runs from it |

So a second hunter is not twice the trouble. It may be the answer.

## The heart

While the heart hangs on the cable a warden, a crab or a mole comes for it every half a minute or so, from farther than
usual. The jerk when one takes hold strains the cable, it pulls on, and until it lets go a rest of
the winch gives back only 40 percent (`MineHeart.HELD_REST`); after five seconds it lets go by itself, also when it sat there before the hook. At full strain the strand parts, the heart sinks back to its chamber, and he can go and
fetch it again.

## What a blackout costs

The mine with its relics, the bag and the job, as before. New: **a third of what he sold in this mine**, never more
than he has, never an upgrade. It is not gone. His pack lies in the next mine, about as deep as he fell, with a
lamp beside it, and whoever fetches it has everything back. A second blackout before that keeps the
heavier pack. The rescue beacon saves its share of it. The first 60 coins are never touched, so a beginner loses nothing.

## Dropped

- *The bite out of the bag* (mole) and *the bite of air* (warden) as the main thing: only damage. Air is lost to the
  eel and the warden only when he let them come all the way.
- *A cable eaten for good* (eel): nothing to do about it afterwards.
- *Rock closing over the cable itself* (warden): the rope cannot lie in rock, and he would be locked in.
- *The crab as a lock on the winch*: a stop that only one tool opens is a dead end.

## Dust, not shaking

The ground trembles before the mole comes out and when the warden gets on the cable: it is heard, dust falls and small
stones jump. The picture stands still.
