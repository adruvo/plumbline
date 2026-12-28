# Hearts two to seven are journeys

The first mine teaches the game. Each of the six after it is about its own heart, from the shale down to the chamber: what the heart does
to the cable on the way up, the mine already does on the way down. Table: `JourneyShapes`, state: `MineSim.journey`, one rule file for each
(`Journey...`), bot: `JourneyCraft`, pictures: `JourneyView`. Hearts and their rules: [hearts.md](hearts.md).

**Rules for all six.** No two are built alike. Each has one thing to do that is done nowhere else, one last hall built by hand over the
chamber, and one surprise. The way starts at Slate Landing: the topsoil is the same everywhere, and no lift goes past the places. The
chamber is sealed: the only way in is what the hall asks for. Nothing can be used up: whoever fails tries again from the winch. A mine
that was begun before 0.29.0 goes on without a journey, and so do contracts and the digs of the day, and every mine
of the first kind, so the demo has none of it.

| Mine, heart | Different on the way down | What he does only here | The last hall | The surprise |
|---|---|---|---|---|
| **Hollow, Swinging** | A gulf lies under the winch in layers 2, 3 and 4. Who hangs in it sways, and left and right in time make it wider. In the first he breaks walls no drill bites. In the second iron plates lie over them, and a gong lifts the plates only as long as it sounds. In the third the walls are too thick for him, and he swings against an iron ball until the ball breaks them | **Swing.** Nowhere else is he moved by his own weight | **The Clock.** Three pairs of gongs on the walls, he on the cable is the pendulum: strokes left and right in turn, pair after pair, open the floor. Every gulf that is open takes one stroke off each pair | With the last stroke the great pendulum of the hall comes loose and swings for good. He has to pass it with the heart |
| **Faulted, Broken** | A pair of scales stands on a plate in layers 2, 3 and 4. When it is level the rock splits, and the split is a free shaft down. The first wants ore, the second has a hole in the pan, the third takes only stones that have their weight on them: he has to find the right ones | **Weigh.** Ore from his bag, or stones he carries one by one, until the beam is level | **The Balance.** Each half of the heart is carried to its own pan, one after the other | The beam climbs with both halves, right through the rock, up to the winch. He stands on it and is the weight that keeps it level, while rubble falls onto it |
| **Drowned, Floating** | Deep wells. With an empty bag the water lifts him, with a full one he sinks | **Set the water.** Wheels fill and empty a basin, and he rides on what floats in it | **The Locks.** Three basins one over the other: each has to be full or empty at the right time to open the next | The flooded chamber lets the heart go first: it rises ahead of him and pulls him along |
| **Iron, Clinging** | Every layer has two kinds of magnets. One kind holds him, the other pushes him off | **Change his pole** at an anvil: what held him now carries him | **The Crane.** From its cabin he moves a great magnet along the roof and lifts the iron plates off the chamber | The crane takes the heart off his hook. He has to go back into the cabin and set it down at the way out |
| **Burning, Waking** | Under each hall the lava comes up once, he runs from it, and what it leaves is a new floor with new ore | **Cast.** He digs a channel and leads the lava into a mould | **The Foundry.** Two moulds, one channel each: the castings are the key and the bridge to the chamber | The third pour is not his: the lava breaks into the hall and he goes up on the plug that it lifts |
| **Living, Listening** | The mine hears him. Digging while it beats wakes what sleeps; between two beats he is silent | **Answer.** The heart knocks a row of beats, he knocks it back with the hammer | **The Ear.** Three lids, each opens for a longer row | For the last row it is silent, and he has to remember it |

## Money for one mine

From the second heart on money buys an outfit that goes down with him and is gone with the mine (`OutfitTable`, `OutfitRules`). It is
laid out before the first step, after the cable: a second line (the first time the cable parts it does not), a lamp crew (rooms, chests
and the good ore by the shaft are on the map), a digger (an open shaft under every winch), a guide (the places of the journey are on the
map, the right stones shine, and each place asks a third less; only where there are places). Prices grow with the hearts in the yard.

## The changes of the endless rounds

From 0.31.0 each of these mines has one of them from its third layer on: Hollow the thin cable, Faulted the counterweight, Drowned the air
from below, Iron the pairs, Burning the sticks, Living the lamp out. The falling roof is for whoever goes back into a common mine.

## How it is measured

`tools\balance.cmd seven`: minutes of every mine, minutes with the heart on the cable, minutes of what is done only there (`own`: ticks in
which he swings, weighs, turns wheels and so on), the purse, and careers that lost a heart. Added time that is not `own` or `heart` is a
longer walk and does not count.
