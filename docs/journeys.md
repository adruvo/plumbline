# Hearts two to seven are journeys

The first mine teaches the game. Each of the six after it is about its own heart, from the shale down to the chamber: what the heart does
to the cable on the way up, the mine already does on the way down. Table: `JourneyShapes`, state: `MineSim.journey`, one rule file for each
(`Journey...`), bot: `JourneyCraft`, pictures: `JourneyView`. Hearts and their rules: [hearts.md](hearts.md).

**Rules for all six.** No two are built alike. Each has one thing to do that is done nowhere else, one last hall built by hand over the
chamber, and one surprise. The way starts at Slate Landing: the topsoil is the same everywhere, and no lift goes past the places. The
chamber is sealed: the only way in is what the hall asks for. Nothing can be used up: whoever fails tries again from the winch, and
in a place that is not solved yet the air lasts four times as long (`MineAir.PLACE_DRAIN`). Who runs
out of air on the cable is pulled up to the station once in every such mine; the bag is gone. A mine
that was begun before 0.29.0 goes on without a journey, and so do contracts and the digs of the day, and every mine
of the first kind, so the demo has none of it.

| Mine, heart | Different on the way down | What he does only here | The last hall | The surprise |
|---|---|---|---|---|
| **Hollow, Swinging** | A gulf lies under the winch in layers 2, 3 and 4. Who hangs in it sways, and left and right in time make it wider. In the first he breaks walls no drill bites. In the second iron plates lie over them, and a gong lifts the plates only as long as it sounds. In the third the walls are too thick for him, and he swings against an iron ball until the ball breaks them | **Swing.** Nowhere else is he moved by his own weight | **The Clock.** Three pairs of gongs on the walls, he on the cable is the pendulum: strokes left and right in turn, pair after pair, open the floor. Every gulf that is open takes one stroke off each pair | With the last stroke the great pendulum of the hall comes loose and swings for good. He has to pass it with the heart |
| **Faulted, Broken** | A pair of scales stands on a plate in layers 2, 3 and 4. When it is level the rock splits, and the split is a free shaft down. The first wants ore, the second has a hole in the pan, the third takes only stones that have their weight on them: he has to find the right ones | **Weigh.** Ore from his bag, or stones he carries one by one, until the beam is level | **The Balance.** Each half of the heart is carried to its own pan, one after the other | The beam climbs with both halves, right through the rock, up to the winch. He stands on it and is the weight that keeps it level, while rubble falls onto it |
| **Drowned, Floating** | In layers 2, 3 and 4 a tub of water lies in the way, with an iron buoy in it. An empty bag floats in it, a full one sinks. The first has a wheel for in and one for out. What leaves one of the twins is in the other. The third has a tide, and a brake that holds it for seven seconds | **Set the water.** At the right height he pushes the buoy into its seat in the wall; the last seat opens the floor | **The Locks.** A barge lies on the topmost of three gates. A gate opens when the lock under it is full and its own is empty, and all the water runs through the same three | The heart swims up ahead of him and takes him along. He holds it back when it is about to tug |
| **Iron, Clinging** | In layers 2, 3 and 4 the way goes through lanes between magnets, blue ones with a ring and red ones with a cross. A lane of his own pole throws him down, the other draws him up. In the third place the lanes change and he does not | **Change his pole** at an anvil: the lane that held him now carries him. In passing he opens the clamps beside a lane, some only on the way down and some only on the way up | **The Crane.** From its cabin he moves a great magnet along the roof, and it rolls on after he lets go: three plates have to go off the chamber and into the bays | The crane takes the heart off his hook. He has to go back into the cabin and set it down under the way out |
| **Burning, Waking** | Under each hall the lava comes up once, he runs from it, and what it leaves is a new floor with new ore | **Cast.** He digs a channel and leads the lava into a mould | **The Foundry.** Two moulds, one channel each: the castings are the key and the bridge to the chamber | The third pour is not his: the lava breaks into the hall and he goes up on the plug that it lifts |
| **Living, Listening** | The mine hears him. Digging while it beats wakes what sleeps; between two beats he is silent | **Answer.** The heart knocks a row of beats, he knocks it back with the hammer | **The Ear.** Three lids, each opens for a longer row | For the last row it is silent, and he has to remember it |

## The same thing means something else

A place is not done when he has understood it once. When the first half is solved the same thing asks for something else, and then for a
third thing (`JourneySecond`, one class for each kind, table `JourneySecond.Kind`). It stands still while he is away, a failure throws
him back a few steps and never to the start, and the save knows where he was. The floor opens after the last one.

| Mine | First place | Second place | Third place | Last hall |
|---|---|---|---|---|
| **Faulted** | *Rats* come down the chains for the ore: he stands in their way. *The toad* is as heavy as he is: when it lands in one pan he is in the other, and sometimes it only stretches | *Two holes*: the pan he stands on stops losing sand, and both have to run empty together. *Three hooks*: a weight does more the further out it hangs | *The small scales*: the same stones in two equal halves. *It drips*: sacks of three weights against water that does not wait | *The false weight*: one of eight is heavier, the small scales tell him which |
| **Drowned** | *The stoppers* lie at the bottom, and his breath is short. *The long dive*: gas lies on the water and he breathes from bubbles | *Something in the water* leaps at who stands at a wheel. *The wandering ring*: the water has to stay in it | *Bells in the tide* ring only while the water stands at them. *Crates* drift into their hole when he brakes the tide at the right height | *The flood*: every wheel empties its own lock now, and none may run over |
| **Iron** | *Lanes are guns* for balls he can only hold with the other pole. *The rolling ball* is drawn and driven along the floor by his pole | *Iron crabs* follow him under a lane of the other sign. *The walls spit iron*: his own sign flies past him | *The spark* jumps before the lanes turn. *Two towers* of plates that hold only on the other sign | *Iron from above*: the magnet has to be there before it lands |

On the way up the Floating and the Clinging heart take hold of the rock three times (`HeartSnags`). They pull faster then, and let go
after a few pulls he stood well: held down for the one, leaned to the other wall for the other.

**No place may be shut.** Rooms of the mine are built before the journey, and until 0.30.0 a wall of one could lie across the way into a
place: in 0.29.0 16 of 100 Hollow and 17 of 100 Faulted mines could not be finished. `JourneyGround.open_ways` keeps a way under every winch that a drill can take, also
in a mine from an older save, and a test digs into every place of 160 mines.

## Money for one mine

From the second heart on money buys an outfit that goes down with him and is gone with the mine (`OutfitTable`, `OutfitRules`). It is
laid out before the first step, after the cable: a second line (the first time the cable parts it does not), a lamp crew (rooms, chests
and the good ore by the shaft are on the map), a digger (an open shaft under every winch), a guide (the places of the journey are on the
map, the right stones shine, and each place asks an eighth less; only where there are places). Prices grow with the hearts in the yard.

## The changes of the endless rounds

From 0.31.0 each of these mines has one of them from its third layer on: Hollow the thin cable, Faulted the counterweight, Drowned the air
from below, Iron the pairs, Burning the sticks, Living the lamp out. The falling roof is for whoever goes back into a common mine.

## How it is measured

`tools\balance.cmd seven`: minutes of every mine, minutes with the heart on the cable, minutes of what is done only there (`own`: ticks in
which he swings, weighs, turns wheels and so on), the purse, and of every heart how often it was hooked, how often it was lost and why. Added time that is not `own` or `heart` is a
longer walk and does not count.
