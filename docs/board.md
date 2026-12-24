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
| Marked stone | keeper | pass the cable round the marked stone and reel 8 tiles over it; no drill and no blast breaks it | picks the side of the stone, goes on below it, comes back the same way | 1 to 5 |
| Bell | keeper | bring the bell home; whenever he neither moves nor reels it drags him down a tile, a piton holds it | lays a straight way first, keeps air, does not stop | 1 to 5 |
| Knocking | the crew | reach the man behind the rock before his air ends, then bring him home; when it ends the knocking stops and the crew digs him out from the other side | listens, drills to a sound, leaves ore | 1 to 5 |
| Trap | hermit | wind the rattle in the trap (25 s); what hunts there comes to the noise by a way round lava, wood and boulders, through water if it must (`HunterRoad`), bites once at what hangs in it, and is caught when it walks in; it can be wound again | goes to the beast instead of away from it, gets his cable out of its way | 1 to 5 |
| Mill wheel | stoker | lead water from the lake into the cell of the wheel; any water will do | digs a channel that runs down and has no hole in it | 1 to 4 |
| Lamp out | clockmaker | no lamp on this trip, the bag pays 40 percent more if at least half of it comes home, sent bags count | finds ore by the ring of the hammer | 2 to 5, with the hammer |
| Fallen star | scholar | it cools, and pays less every second until he has it, down to 30 percent | races, goes the known way, digs nothing on it | 1 to 5 |
| Old digger | smith | start it, it digs its 14 rows only while he is within 5 tiles | follows a machine instead of leading | 2 to 5 |
| Smith's bit | smith | fetch the bit at the forge (drill +2 for this trip) and break 6 of the hard stones of the layer; the doors between the layers want a drill of his own | goes for the rock he always avoids | 1 to 5 |
| Two lamps | scholar | go to his study and hang a lamp on the other side of the shaft, both in one trip; then he shows a chest | digs sideways, two bends or more, pitons | 1 to 5 |

**Dropped.** *Double or nothing* and the bet on a full bag: they change the pay, the dig stays the same.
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

## Fixed lines (pass 2)

Nothing here asks how a cable got where it is. Bends, sawing and hauling are asked for through
`JobRules.bends` and the hooks of `MineCable.saw_at` and `MineHaul`, one place each: there a fixed line
can count, saw or carry.

## Measured

`tools\balance.cmd timeline 32`, bots that choose with judgement. Taken: how often he took it when it hung there.

| Slip | Offered | Taken | Done | Pay in the mean |
|---|---|---|---|---|
| Plumb line | 437 | 39% | 69% | 508 |
| Marked stone | 530 | 44% | 29% | 1072 |
| Bell | 186 | 52% | 84% | 1625 |
| Knocking | 87 | 75% | 95% | 1382 |
| Trap | 89 | 64% | 73% | 1454 |
| Mill wheel | 46 | 80% | 83% | 1995 |
| Lamp out | 321 | 77% | 58% | 1818 |
| Fallen star | 110 | 83% | 83% | 855 |
| Old digger | 140 | 33% | 80% | 1851 |
| Smith's bit | 66 | 46% | 58% | 2038 |
| Two lamps | 95 | 50% | 52% | 1043 |

Two weak places. Jobs with a room find less ground the longer a mine is dug, so almost half of all slips are the
plumb line and the stone. And bots do the stone in one of three tries: people have not been watched at it yet.
