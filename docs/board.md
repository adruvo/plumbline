# The board at the winch

Before every trip two slips hang on the board beside the winch. One press takes one, the same press
puts it back, walking off without one is fine. Data in `src/data/job_table.gd`, the state of the board in
`src/sim/job_board.gd`, one rule per kind in `src/sim/job_rules.gd`, the dealing in `src/sim/trip_dealer.gd`.

## The rule for a job

It has to change what the player does **on the way down**, not only what he is paid. Every kind below
was asked that. A new kind is a row of `JobTable` and at most one rule.

## The kinds

| Slip | From | Exact rule | What he does differently | Layers |
|---|---|---|---|---|
| Plumb line | keeper | stand at N m with at most 2 bends in the cable; a bend too many is taken back by going back up | digs straight through what he would go around, blasts a boulder | 1 to 5 |
| Bell | keeper | bring the bell home; whenever he neither moves nor reels it drags him down a tile, a piton holds it | lays a straight way first, keeps air, does not stop | 1 to 5 |
| Knocking | the crew | reach the man behind the rock before his air ends, then bring him home; when it ends the knocking stops and the crew digs him out from the other side | listens, drills to a sound, leaves ore | 1 to 5 |
| Trap | hermit | wind the rattle in the trap (25 s); what hunts there comes to the noise by a way round lava, wood and boulders, through water if it must (`HunterRoad`), bites once at what hangs in it, and is caught when it walks in; it can be wound again | goes to the beast instead of away from it, gets his cable out of its way | 1 to 5 |
| Mill wheel | stoker | lead water from the lake into the cell of the wheel; any water will do | digs a channel that runs down and has no hole in it | 1 to 4 |
| Lamp out | clockmaker | no lamp on this trip, the bag pays 40 percent more if at least half of it comes home, sent bags count | finds ore by the ring of the hammer | 2 to 5, with the hammer |
| Fallen star | scholar | it cools, and pays less every second until he has it, down to 30 percent | races, goes the known way, digs nothing on it | 1 to 5 |
| Old digger | smith | start it, it digs its 14 rows only while he is within 5 tiles | follows a machine instead of leading | 2 to 5 |
| Smith's bit | smith | fetch the bit at the forge (drill +2 for this trip) and break 6 of the hard stones of the layer; the doors between the layers want a drill of his own | goes for the rock he always avoids | 1 to 5 |
| Two lamps | scholar | go to his study and hang a lamp on the other side of the shaft, both in one trip; then he shows a chest | digs sideways, two bends or more, pitons | 1 to 5 |
| The big one | smith | bring the marked lump up on a fixed line, it hangs still at every bend, see `docs/rigging.md` | plans a straight way, saws, hangs a weight | 2 to 5, with the irons |

**Later.** The fallen star is dealt after the first heart, the two lamps after the second, the mill wheel after the third
(`JobTable.HEARTS`); who is still in one mine after 20 trips gets the star all the same, after 28 the lamps (`JobTable.TRIPS`). Trap and smith's bit wait for the first way into the fourth layer and the lamp out for the fifth
(`JobTable.LAYERS`), after that they are dealt in every layer of the table. Before it one of them comes only
when no second slip can be found. The first minutes bring the tools, that is enough that is new. Who knows one from an older save keeps it.

**Dropped.** *Marked stone* (0.27.0): pass the cable round a stone and reel over it. It paid 87 coins, was taken in 14 of
100 cases and asked for a bend that nobody wants. *Rope way* (0.27.0): a bag up the hoist from a mark nobody has another
reason to go to. *Double or nothing* and the bet on a full bag: they change the pay, the dig stays the same.
The bet on speed: the star has the clock and gives it a thing to run for. The still hour (magnets
asleep) is a present and not a task, it stays something that happens. The bet on bends became the plumb line.

## What a slip shows, in one glance

A picture of the job, who offers it, at most six words, metres and side, the pay, and the key that takes
it. The one taken gets a pin, the other one dims. On the way the panel under the purse shows how far it is
and the one number that can spoil it. Marked things in the mine shine through the rock like every other
light. Send takes the left slip, strike the right one: at a winch both keys had nothing to do. A mouse
or a finger takes the slip itself.

## Dealing

- From the sixth trip on, at every winch, in a career and in the endless mine. No slips in contracts and
  digs of the day and the week.
- Two different kinds, neither the one he took on the trip before, and not the pair he just saw when
  there is another. A kind he never had is dealt first, one new kind a trip.
- Only what this mine can hold: a place in ground nobody has seen that this cable reaches. It is built
  when he walks off with the slip.
- One kind is tried a tick (`TripDealer.go_on`, after the rooms and hunters of the trip), since looking for a place takes up to 2 ms: the board is full
  after 12 ticks at most.
- Pay grows with the layer, and a little with the metres.

## Without a job

Ore, tales and people are where they were. Nobody mentions the board, no pay is lower.

## When it fails

The slip is gone, nothing else: no fine, no lost upgrade. The marked things stay where they are. What
hung on the cable lies where the cable was cut and can be hooked again on the same trip. The keeper says one line about it. A blackout loses the
job with the mine.

## Slate Landing

A fourth winch in a gallery at the top of the shale, 30 m down, 13 tiles wide: whoever walks in has
his cable there from then on. It pays nothing. The seal is 30 rows below it, so a cable of 42 m gets to
the Ember Hall. Contracts, the digs of the day and the week and the endless mine have none.

## The common mine borrows

Every common mine takes two pieces from the natures into its shale: a hot seam with two gaps or a
magnet rib with a lane beside it, and a lake or a hard plate with one gap. So the first mine already
asks for a way around something, and two common mines differ in what he does there.

## Fixed lines

`JobRules.bends` counts the bends of the lines he hangs from too, so tying off does not make a way straight. The big one asks
for a line of its own, see `docs/rigging.md` and `RigJobs`.

## Measured

`tools\balance.cmd timeline 32`, bots that choose with judgement. Taken: how often he took it when it hung there.

| Slip | Offered | Taken | Done | Pay in the mean |
|---|---|---|---|---|
| Plumb line | 326 | 66% | 50% | 181 |
| Bell | 206 | 35% | 68% | 706 |
| Knocking | 113 | 54% | 80% | 915 |
| Trap | 101 | 52% | 67% | 1210 |
| Mill wheel | 38 | 89% | 61% | 1101 |
| Lamp out | 262 | 91% | 57% | 1858 |
| Fallen star | 96 | 84% | 69% | 627 |
| Old digger | 93 | 50% | 63% | 1458 |
| Smith's bit | 71 | 47% | 35% | 809 |
| Two lamps | 89 | 60% | 35% | 740 |
| The big one | 212 | 48% | 27% | 1452 |

Measured with 0.22.0. Weak places: bots do the big one in 27 of 100 tries, and with lodes to go for they
finish most of the older kinds less often than in 0.20.0. People have not been watched at them yet.
