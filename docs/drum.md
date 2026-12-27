# The Old Drum and the rounds under the heart

What is left to do when all seven hearts hang (see [hearts.md](hearts.md)): one last place, and a mine without a bottom that is not the
same in every round. Sim: `DrumRules`, `DrumGenerator`, `TwistTable`, `TwistRules`. Pictures: `DrumFeedback`, `GreatWinchArt`, `Emblem`.

## The Old Drum

**Way in.** With seven hearts the wheel in the yard turns, and the choice of a start (beside the cable) has one more: The Old Drum, for
nothing. The page of the Great Winch and the last line of a mine say so. The lift takes him to the last winch.

**Walls of cable.** The layer under it is wound out of old cable (`Tiles.WOUND`, a bed like bone or comb, `MineBeds.Plan.DRUM`). Who cuts
one turn has the two on each side too, and his own cable is a metre longer for the rest of this mine. So the way down is never too long,
but every cut opens five tiles at once: what lay on them comes down.

**A piece of every layer.** Five bands lie across it in an order that changes, each with the one thing that layer does to a cable: loose
boulders, shale that a bend saws, hot rock, magnets, glands. Every band has a lane of bare cable.

**All hearts in one.** On the way up its heart is another one every six metres: heavy, clinging, swinging, waking, listening, floating.
The banner says which, the plate how. The broken one is left out, it does not hang on his cable. A plan for one heart is a plan for six
metres.

**What it opens.** It pays 20000, sits on the axle of the Great Winch, in the yard and in the menu, and the endless rounds lay out three
changes instead of two. No seal and no shift: it is not one more heart.

## A round is different

Until 0.24.0 each endless round took 4 m of cable. Now two changes are laid out where it begins, he takes one, and it is gone with the
round. The one he just had is not among them. Each has to change what he does, not a number:

| Change | What is different | What he does about it |
|---|---|---|
| Air from below | A winch fills half the tank, each new row of a trip gives 3.5 % | Goes down fast and new ways, does not wait |
| Counterweight | The winch pulls only with a third of a bag of ore, then twice as fast | Fills the bag before he turns round, or climbs |
| In pairs | Two hunters are awake on every trip, 600 for each driven off | Hunts them, with pitons and the hammer |
| Lamp out | His lamp reaches 2 m, 5 more pitons, each in the cable is a light | Pins a lit way through the dark |
| Thin cable | 40 % longer, cracks with more than 4 bends since the last piton | Goes straight, or pins each few bends |
| Sticks for a drill | A third less bite, a new stick every 9 s | Blasts his way and minds where he stands |
| The roof follows | Every 15 s rock breaks loose over his tunnels | Keeps his cable plumb |

Dropped: upside-down gravity (the cable model hangs from the top), two cables (nobody could read them), a round without a winch at all
(only slower). A twist is carried like a relic (numbers from 40, `RelicTable`), so the save, the pause page and the kit know it already.
