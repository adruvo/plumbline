# Hearts two to seven are journeys

The first mine teaches the game. Each of the six after it is about its own heart, from the shale down to the chamber: what the heart does
to the cable on the way up, the mine already does on the way down. Tables: `JourneyShapes`, `JourneyShapesDeep`, state: `MineSim.journey`, one rule file for each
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
| **Burning, Waking** | In layers 2, 3 and 4 a pot of lava hangs over clay. Once a place is open the lava comes up under it, he goes up from it, and what it leaves is ore on the floor. In the second place lava that runs too far is stone, in the third the moulds go by on a chain and two of five are cracked | **Cast.** He digs a channel and pulls the lever: the lava runs down, and aside to the nearer way down. A wrong hole fills up with slag by itself, so nothing can be ruined. Dots of chalk show a good way | **The Foundry.** One pour and two moulds: a wedge parts the lava, and both channels have to be open | The third pour is not his: the lava breaks into the hall and lifts the plug he stands on. It floats to the side he stands on, and lava runs out of the roof |
| **Living, Listening** | In layers 2, 3 and 4 a drum of skin hangs in the wall, and something behind it knocks. The first wants a row in its time, the second has three drums and no time, the third is a small heart that falters and wants him to knock with it | **Answer.** The heart knocks a row of beats and he knocks it back with the hammer, a beat may be 40 percent off. Every beat is a spot on a strip under him: nothing needs the ear | **The Ear.** Three lids under it, and two drums: a row of four, a row of five | For the last lid the heart is silent: both rows one after the other, from memory. Whoever errs hears them once more |

## The same thing means something else

A place is not done when he has understood it once. When the first half is solved the same thing asks for something else, and then for a
third thing (`JourneySecond`, one class for each kind, table `JourneySecond.Kind`). It stands still while he is away, a failure throws
him back a few steps and never to the start, and the save knows where he was. The floor opens after the last one.

| Mine | First place | Second place | Third place | Last hall |
|---|---|---|---|---|
| **Hollow** | *Lamps in the air* light up when he turns round right at one; past it is too far | *The lantern* swings by itself, and he swings in step with it: how fast is how much cable he has out | *The ball will not rest*: it runs into him and he takes its swing away | *The pendulum is loose*: the gongs count only on the side where it is not |
| **Faulted** | *Rats* come down the chains for the ore: he stands in their way. *The toad* is as heavy as he is: when it lands in one pan he is in the other, and sometimes it only stretches | *Two holes*: the pan he stands on stops losing sand, and both have to run empty together. *Three hooks*: a weight does more the further out it hangs | *The small scales*: the same stones in two equal halves. *It drips*: sacks of three weights against water that does not wait | *The false weight*: one of eight is heavier, the small scales tell him which |
| **Drowned** | *The stoppers* lie at the bottom, and his breath is short. *The long dive*: gas lies on the water and he breathes from bubbles | *Something in the water* leaps at who stands at a wheel. *The wandering ring*: the water has to stay in it | *Bells in the tide* ring only while the water stands at them. *Crates* drift into their hole when he brakes the tide at the right height | *The flood*: every wheel empties its own lock now, and none may run over |
| **Iron** | *Lanes are guns* for balls he can only hold with the other pole. *The rolling ball* is drawn and driven along the floor by his pole | *Iron crabs* follow him under a lane of the other sign. *The walls spit iron*: his own sign flies past him | *The spark* jumps before the lanes turn. *Two towers* of plates that hold only on the other sign | *Iron from above*: the magnet has to be there before it lands |
| **Burning** | *Slag*: the pot tips by itself, and the lever turns a plate: what glows into the mould, what is dark onto the heap. *The roof drips*: he is the ladle and carries three drops at a time | *The bellows*: the fire has to stay in a frame that moves. *The lava comes up* and goes again, and he takes what it left before the next time | *The long anvil*: over the glowing spot, and down before it is dark. *The color of iron*: into the water when the piece looks like the one in the frame | *Out of the moulds*: he draws both pieces out with the winch, and lets go when one glows. *The third pour*: up on the plug |
| **Living** | *The eyes* open on a beat, and who moves then is seen. *The echo*: every ring stops as far from him as the thing is, so it lies where the rings meet | *Two valves* open one after the other. *Sparks on the nerves*: strike the drum when its spark is there | *One beats wrong* of four small hearts. *The blind one* crawls to where it heard his last step, and he leads it over the open mouth | *The heart errs*: one beat of the row comes from the wrong side, he strikes the right drum just then. *The silent row* |

Nobody is kept in one place for good: after a minute and a half in the same half it asks for less, and after four for next to
nothing (`JourneySecond.patience`).

On the way up the Floating and the Clinging heart take hold of the rock three times (`HeartSnags`). They pull faster then, and let go
after a few pulls he stood well: held down for the one, leaned to the other wall for the other.

The Waking heart (`HeartKiln`) has lava behind it. Plates of thin rock stand beside the way: he pushes one in and the lava runs off there. Three times the
heart stops and four plates have to go, left or right.
When the heart flares he must not pull. The Listening heart (`HeartHearing`) beats out of time, and who moves on a beat is heard; three times it
stops and knocks a row left and right, and he knocks it back.

**What he has to do is always to be read.** Name and rule of the place, or of its second half, stand in the panel under the purse until it is
solved; between the places the panel names the next one and the meters to it, at the end the heart. Never what to buy. See [voice.md](voice.md).

**No place may be shut.** Rooms of the mine are built before the journey, and a wall of one, or one together with a broken plate, can lie
across the way into a place or from its floor to the next winch. `JourneyGround.open_ways` keeps both open, also in a mine from an older
save. `WayCheck` asks it of every kind of mine: from every winch to the next one, to every place and to the heart, through rock his drill
bites and on no more cable than the poorest bot had there. `journey_ways_test.gd` does it for a few mines, `tools\balance.cmd ways 500` for
thousands.

## Money for one mine

From the second heart on money buys an outfit that goes down with him and is gone with the mine (`OutfitTable`, `OutfitRules`). It is
laid out before the first step, after the cable: a second line (the first time the cable parts it does not), a lamp crew (rooms, chests
and the good ore by the shaft are on the map), a digger (an open shaft under every winch), a guide (the places of the journey are on the
map, the right stones shine, and each place asks an eighth less; only where there are places). Prices grow with the hearts in the yard, up to four times
the first price (`OutfitTable.MOST`).

## The changes of the endless rounds

At the winch of the third layer of such a mine two of them are laid out, as at the start of an endless round, and the one he takes counts
until the next winch (`TwistRules.at_winch`). One he never had comes first, and of these the one the mine is known for
(`TwistTable.OF_MINE`); what would make a mine impossible is never offered there (`TwistTable.never`). Who has to go down into a kind of
mine again finds two under every winch but the last: the same mine is not the same twice.

## Another try is not the same way twice

Who loses a mine or leaves it finds the places he solved there open in the next mine of that kind (`JourneyTries`, `Profile.places_open`):
nothing is in the way. He does not dig the way he knows again either: he begins at the winch under the last of them
(`JourneyTries.go_on`), with all three open right over the hall of the heart. The last hall always waits. Once the heart is up all of them are shut again for
who comes back.

## The dial warns in time

The mark on the dial of the strain stands where one more pull of this heart, with nothing done about it, would part the cable
(`MineHeart.edge`, `HeartRule.looms`): at 70 percent for the heavy heart, lower for one that tugs, leans or listens. The warning, the red
of the dial and the bots go by the same mark. The rule itself did not get softer.

## How it is measured

`tools\balance.cmd seven`: minutes of every mine, minutes with the heart on the cable, minutes of what is done only there (`own`: ticks in
which he swings, weighs, turns wheels and so on), the purse, and of every heart how often it was hooked, how often it was lost and why. Added time that is not `own` or `heart` is a
longer walk and does not count.
