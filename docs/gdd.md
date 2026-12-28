# Plumbline - game design

Mining roguelite on a cable. Target: Steam, 12.99 to 14.99 USD at 1.0; mobile later.
References: Dome Keeper, A Game About Digging A Hole, Wall World, SteamWorld Dig.

This document describes what is in the repository now (five layers and an ending) and marks what is only
planned (see "1.0 roadmap" at the end). Numbers live in `src/data/`; when they disagree with this text, the data
is right and this text is stale.

## The hook

The miner hangs on a visible cable from the winch at the surface. The cable records the
route: it bends around every corner the miner turned, and it is the lifeline.

- **Length is a hard limit.** The cable is a taut rope wrapped around tile corners. Its
  length is the real path length, so a straight shaft reaches deeper than a winding one.
- **Bends cost time.** Holding "reel in" winches the miner back along the cable. Every
  bend since the last piton adds friction and slows the winch.
- **It can be cut.** A boulder that comes down on the cable cuts it. The cargo drops where
  the miner stands and the miner has to climb out on foot, slower, for a new cable.
- **Air runs down** the whole time below ground. Out of air means blackout: the descent is
  lost with everything carried, and a third of what was sold in this mine lies with his pack in
  the next one, to be fetched (`StakeRules`, [hunters.md](hunters.md)). Upgrades are never lost.

**There is always a way on.** A new mine is free and pays without any gear, the shop opens it
from every winch, and the pause menu ends a dive that cannot go on ("Give up this dive", the
same as a blackout). `way_forward_test.gd` holds this.

So every block is a question: one more block means more cable, one more bend and less air.

**Rule for everything we add: no upgrade, relic or cable may let the player ignore the
cable.** Upgrades make it longer, faster or tougher. None removes length, bends, heat or
the danger of a cut.

## Core loop

1. Dig down from the winch. Push into a tile to dig it. Four directions, grid locked.
2. Fill the bag with ore. Copper, silver, gold in layer 1; azurite and starglass deeper.
3. Reel in (or walk) back to the surface. Ore is sold on arrival, air and items refill.
4. Spend the money in the winch house. It starts with five upgrade lines; the next five come
   out once 60 coins were earned and the last five at 300 (`Profile.sells`), so a beginner
   chooses between things he can pay soon.
5. Dive again, deeper. Break the seal under layer 2 and start the old winch in the Ember
   Hall: a second surface with its own shop, where the cable starts again.
6. From there cross the Kiln and break the gate under it. The Iron Hall behind it has a
   third winch.
7. Cross the Magnet Vault and break the lock above the core. Under it lies the Living Hall
   with the fourth winch, and then the Living Rock.
8. Hang the heart on the cable and winch it up. That is the ending. It opens the next shift,
   a harder mine that pays better, and the endless depth.

Once the Magnet Vault was reached (`Profile.has_charts`), which may be before the first heart, every new mine
is picked from three charts (see "Charts"). With the lift to the Ember Hall it takes three layers to the heart, not five. So the second career is a choice of a place and a cable for it, not
the first one again.

Money and upgrades belong to the profile and stay between descents. The mine belongs to
the descent: a blackout, a win or "open a new mine" in the shop digs a fresh one from a
new seed. Relics belong to the mine too.

## The first five trips

A new player needs a reason for the next trip, so each of the first five brings one thing nobody has
met before (`TripDealer`). The old keeper on his bench says what may wait, the thing itself gives a
sign through the rock (light, a glint, knocking, a beat), and it comes again in the next mine if it was missed.

| Trip | Thing | What it asks |
| --- | --- | --- |
| 1 | a lamp that still burns and the map of the keeper beside it | go off the straight way for it: every vein around shows through the rock |
| 2 | an iron chest | 70 money, but it hangs on the cable and nearly halves the winch: is there air for that? |
| 3 | the ground trembles, the ceilings crack, then the rock splits | get out from under the cracks; there is silver and gold in the walls of the split |
| 4 | somebody knocks behind the rock | break through to Jonas and winch him up while two breathe from one tank. He stays as the porter of the yard |
| 5 | a vein that beats | leave it, or cut it for a drop of ichor worth 240 while every tunnel without the cable grows shut |

Nothing of it is in contracts, daily and weekly digs or in the mines of somebody who has dug before.

## The trips after that

From the sixth trip on one tale at a time is dealt at the winch (`TaleTable`, `TripDealer`). The keeper
announces it with its depth and side, it gives a sign through the rock, and the next time he is up
he has something to say about how it went. Every tale of a layer is told once before any comes again;
after that the hunters and moods of the rock go on with three trips in four. What he went past
is told again before anything repeats. The two rooms with a tool come first and again until he has it. In the lower halls the keeper talks through a speaking tube.

A career has 45 trips and only four or five of them begin in each of the deep layers. So a trip carries more than
the tale it was announced with: one more in layers 2 and 3, two in layers 4 and 5 (`TaleTable.MORE`).
The keeper says nothing of those; their light is seen through the rock. A room nobody has looked into
stays where it is. Bots that go to what they were told about and to a light they see meet 23 of 32 on
the way to the first heart.

| Layer | Who | What hunts | What the ground does | Rooms |
| --- | --- | --- | --- | --- |
| 1 Topsoil | a canary (shows gas and fire behind the rock) | the mole: ore out of the bag | | |
| 2 Shale Deeps | the letter of the brother | the eel: 4 m of cable | the lake over the shale runs down the tunnel | the last cart, the skull, the cellar with grubs, the singing glass, the hoist room with the runner, the bone bells with the tuning hammer |
| 3 Ember Hall | the stoker (wet felt keeps heat off the cable) | the salamander: heats the cable | walls glow, then lava with opal in it | the crucible: a bag of ore becomes bars |
| 4 Magnet Vault | the hermit (cable for bread), the clockmaker (stops the clock: some seconds of air for nothing) | the crab: hangs on the cable, the winch crawls | the magnets sleep for one trip; iron dust carries the bag, it weighs nothing | the brass sky, which points at ore |
| 5 Living Rock | the gardener (asks the rock to hold still) | the warden: air | small lights lead to pearls; the rock breathes out and fills the bottle | the cyst that closes, the painted wall |

**The board.** From the same trip on two slips hang beside the winch: jobs that ask him to go down in
another way, one rule each, paid at the winch. He takes one, or none. The twelve kinds, their pay and
how they are dealt are in [board.md](board.md) (`JobTable`, `JobRules`).

**Hunters** ([hunters.md](hunters.md); `MineHunter`, `HunterHabit`, `HunterPack`) sleep in a den, hear the drill and the
winch within nine tiles, and come through the rock for the cable: the mole hauls it into its tunnel, the eel winds it up,
the salamander runs down it, the crab sits on a bend, the warden sews the way home shut. Each has two answers or more of its
own; all lose who stands still and fear the drill, a tone, a blast and a falling rock. Timber stops them. They give up after
two tries. Two of them may be about, and they mind each other. While the heart hangs on the cable one comes after the other.

Whoever comes home with less than a tenth of the air is told how many seconds were left, and the keeper
heard the gasp (`TripLog.NARROW`). It pays nothing: a reward would teach to wait for the last second.

Nothing of it is in contracts or in the daily and weekly digs.

## World

31 tiles wide, 232 deep, generated from one seed (`MineGenerator` for layers 1 to 3,
`VaultGenerator` for layer 4 and `DeepGenerator` for layer 5, each with its own random numbers). A mine of
a career gets Slate Landing at 30 m, a gallery with a winch of its own, and a common one two pieces of the
natures in its shale (`CareerGenerator`, see [board.md](board.md)).

| Rows | Layer | Rock | Holds | The cable |
| --- | --- | --- | --- | --- |
| 0 to 27 | 1 Topsoil | humus, clay, sand, chalk, coal, moss, stone, caves | copper, silver, gold, boulders, small finds | bends and length |
| 28 to 59 | 2 Shale Deeps | shale in four colors, hard rock, gravel | gold, azurite, starglass, gas | saws through shale |
| 60 to 61 | Seal | armored seal plates | needs drill power 3 or dynamite | |
| 62 to 64 | Ember Hall | open cavern | the lower winch | starts again |
| 65 to 115 | 3 Kiln | basalt, obsidian, slag, hot seams | fire opal, sunstone, magma, vents | heats up |
| 116 to 117 | Gate | needs drill power 5 | | |
| 118 to 120 | Iron Hall | open cavern | the third winch | starts again |
| 121 to 167 | 4 Magnet Vault | ferrite, steel rock, rust, magnet rock | star iron, aurorite, spark veins, pulse stones | is held |
| 168 to 169 | Lock | needs drill power 7 | | |
| 170 to 172 | Living Hall | open cavern | the fourth winch | starts again |
| 173 to 231 | 5 Living Rock | three beds of bone, flesh, gills, nerves or comb, sinew, open vessels | bone pearl, ichor, glands, valves | is kept alive |
| 221 | The heart | a closed chamber | the ending | carries the heart |

Tiles have hit points and armor. Drill power minus armor is the damage per hit; a drill
that cannot beat the armor only clangs.

### The beds near the surface

The first ten minutes happen in the upper sixty rows, so these are the most varied ones. Under the humus lie
two of five beds and under those two of four of shale (`MineBeds`, `BedTable`), other ones in every mine; they
dip to one side, a fault lets one half hang lower, and one more bed lies as a lens in another. Each is thicker
than a screen is high, so a picture shows one bed or the border of two, never four at once. Mines begun with
0.17.0 keep their thin beds (`MineBeds.Plan`).
Every bed has its own rock, its own wall behind the tunnels,
its own plants or fossils, its own sound under the drill and its own small finds. Clay, sand,
chalk, coal and moss dig like dirt: the beds change what is seen and heard, not how long a trip takes, and no
ore of the mine moves.

**What is open and what is rock** must be told apart without any color. The wall is one dark, quiet
plane, almost grey, a little cool behind warm ground; the rock is lighter in every bed and lightest at its
edge; pictures on the wall are dimmed, so ore and dangers are the brightest things on it. The tour `ground_beds`
prints how much lighter the rock is than the wall, and the frames are looked at in greyscale and as
people with deuteranopia and tritanopia see them.

### The beds of the Living Rock

Three of five, other ones in every mine (`LivingGenerator`, `LivingDecor`). They give way to the drill like the
old bone did, with hollows of their own, and three of them hold something that answers it (`MineLiving.open_pocket`):

| Bed | What it is | In it |
| --- | --- | --- |
| Ossuary | old bone, ribs and skulls in the hollows, marrow | |
| Muscle | red bundles of flesh, marrow | |
| Gills | green scales, drops and fans | air sacs: a breath of air |
| Nerves | violet, a net of bright threads | knots: a flash that shows the rock around |
| Comb | wax in six-sided cells | resin: the cable runs smoothly over its bends for a while |

Blood in the vessels and drops from the roof have the color of the bed.

**Small finds** (`CurioTable`). Sixteen old things, two in most beds: a horseshoe, a marble, an ammonite. They
stick in the ground, pay 6 to 44 at the winch, and the first of each stays on the shelf in the ledger.

### One cable rule per layer

- **Layer 2 saws.** Reeling in pulls the cable through the shale corners it bends around.
  After enough pull the tile breaks: the route gets straighter by itself, but what lay on
  that tile comes down. Bending around shale on purpose is a tool.
- **Layer 3 burns.** Cable that lies beside glowing rock heats up, from 0 to 100 percent.
  At 100 it burns through. Four hot seams cross the whole Kiln, each with cool gaps, and
  the generator guarantees one column through every seam with no hot rock beside it. Reeling
  in, a cooler route or the winch cool the cable.

- **Layer 4 holds.** Every tile of cable beside magnet rock ties up more cable and makes the
  winch slower. The rock stands in long ribs with free lanes between them, and the generator
  guarantees a lane no magnet touches. Digging a rib out frees the cable too.

- **Layer 5 heals.** Every hole that was dug closes again after three heartbeats, except
  where the cable runs, around a set piton and around the miner. The cable is the only way
  home that stays open: a loop left behind closes, and after a cut the old way has to be dug
  again. Nothing ever grows into the cable or the miner.

### The heart

It hangs in the ribcage of something old, three times as large as on the cable, tied to every wall by
vessels that swell with each beat, among the lamps and the parted cables of those who came before.
The room is dark until somebody looks in, then the light runs out from the heart to the walls, and
when it is torn loose the room dies. The vessels stay behind the miner, whatever happens.

The finale has no enemy. The heart hangs in a chamber at the bottom and is hooked to the
cable. From then on the winch pulls five times slower and every tile it pulls strains the
cable. Letting go lets it rest, each bend adds strain, each heartbeat jerks at it, and the
heart beats twice as fast. At full strain the cable parts and the heart sinks back into its
chamber. A loaded cable saws through any rock it bends around. So the route the player laid
on the way down decides the ending: a straight one is short and quiet, a winding one has to
saw itself straight first. The last scene names the cable and tells how it went: straight,
held at the last strand, or only after the heart was lost. Rules: `MineHeart`, scene:
`HeartEnding`. Measured with a careful bot and full gear: a cable with 12 bends or fewer at the
hook holds at the first pull in 7 of 8 tries, one with 17 or more in 5 of 16.

**Every kind of mine has a heart of its own** once the first one hangs in the yard, seven in all, and each comes up in
its own way: swinging, broken in two, floating, clinging, with the lava awake behind it, listening. See [hearts.md](hearts.md).

**The Old Drum** is the last place, open once all seven hang: walls wound out of cable, a band of every layer in them, and a
heart that is another one every six metres. See [drum.md](drum.md).

### Endless depth

After the first heart the mine goes on (`EndlessRules`). Each round is the Kiln, the Vault and
the Living Rock again, newly dug, with some rock of one layer mixed into the others and one thing of two
that is different until its bottom, which he chooses himself (`TwistRules`, [drum.md](drum.md)). Depth goes on counting from the place of the
heart. A blackout ends it. The best tries are kept on this device and go to the board
`endless_depth` through the platform interface. Relics come along, and it can be started from
the choice of cable.

What keeps a round from being the round above it:

- **The tales go on** (`MineTales.deeper`). Every trip has one again, also those he knows from above,
  under new words of the keeper: down there he knows no names. They come along into the next round.
- **His own pack.** Where the last endless descent ended the lamp still burns, and beside it lies the pack
  with the ore of that bag, 400 at least (`EndlessRules.lay_pack`). The keeper speaks of it before
  the first trip. One nobody has fetched is only replaced by one worth more.
- **Bunkers and drums** for the runner and the tuning hammer in every round.
- **Relics for money.** At every winch down there the keeper sells a look into his own chest, one
  relic of two, for 3000, then 6000, 12000 and so on (`PaidHelp.relic_price`). It is what the money
  after the last upgrade is for: a deeper round is paid with the rounds before.

## Charts, natures and orders

The reason to play again. Measured before it existed, careers two to five of a bot were one
straight fall: a lift to the last hall, about 5 minutes, two to four rooms, no more than two relics. The
upgrades were bought, so nothing was left to choose.

- **Three charts.** From the first visit to layer 4 on the profile draws three charts
  before a mine, each with a real picture of the rock below (`Chart`, `ChartScreen`). The lift
  goes to the Ember Hall, so three layers are played; starts in the Iron Hall (4000) and the Living Hall (9000)
  are sold too, but a heart from there opens no shift (`ShiftTable`). Leaving and coming back
  shows the same three. Three others cost 1000, then 2000, 4000 and so on before the same mine.
  Every card has the same things in the same places: the drawing, the name, six bars (open rock,
  plates, water, heat, magnets, living rock, counted in the real mine by `ChartSignature`) and the
  order. The bar a mine is known for is bright, the others step back.
- **Seven natures** (`NatureTable`, `NatureGenerator`). A nature takes the cable rule of one layer
  into the others, or changes how open the rock is, so another cable fits.

| Nature | What it does to the way of the cable |
| --- | --- |
| Common | nothing; the mine everybody starts with |
| Hollow | caverns: long straight drops, few bends, rocks fall far |
| Faulted | plates no drill can bite, with gaps that never lie under one another: the way swings from side to side |
| Drowned | lakes cool the cable and eat the air; ore on their beds |
| Iron | magnet ribs and sparks from the Shale Deeps on |
| Burning | hot seams above and below the Kiln too: the short way burns |
| Living | the rock heals from the Shale Deeps on |

- **Orders** (`OrderTable`, `OrderRules`). Each chart carries one goal for the whole mine that is
  about how the cable lies: hang 34 m plumb, have 14 bends at once, open two halls below 50 percent heat, let
  magnets hold 9 m. It pays, and it opens one of the ten closed relics.
- **Relics are a choice of two.** A chest shows two that fit this cable, one is taken. Both can be
  had for money, see "Money".

Every nature keeps a way down: no plate, seam or rib closes a mine (`chart_test.gd`).

### Rooms (60)

Handmade rooms are stamped into each layer, different ones in every mine (15 to 19 in all):
old camp, lost cargo (strongbox), flooded pocket, broken winch (spare cable), rockfall
vault, crystal cave, relic shrine, old furnace, and in layer 4 the magnet chamber (rich
walls that hold the cable), the coil gallery (two pairs of pulse stones pull in turn), the
spark cage (a relic behind live veins) and the forgotten depot. The newest four: the bellows (Kiln,
a cool breath between two fires), the compass room (Vault, one free lane between ribs), the
ribcage (Living Rock, pearls between bones) and the valve gate.

Nine more are added by `NatureGenerator` to every mine but the old contracts, and each asks
something of the cable: the old shaft (a plumb way down), the pin works (three turns and two
pitons behind them), the cable workshop (makes the cable whole again, with a nest at the door), the
chimney (the straight way is the hot one), the cooling basin (a cable in water cools), the
magnet slalom (swing around or pay), the pulse lift (the stone pulls up on every beat), the gland
garden and the throat (two valves in turn). Fourteen more belong to the tales of the later trips and are laid by `LateRoom` when
their trip begins. Near the surface lie eight more, two to four in a mine (`TopsoilGenerator`): the spring,
the heading of an old mine, the geode, the mushroom cave, the well with daylight in it, the hull of a boat, the
glowworm grotto and the whale. The last five belong to the two tools (bunker, drum, hoist room, bone
bells) and to the endless mine (the last lamp). Shapes and contents: `RoomTable`. A contract can
ask the generator for certain rooms.

## Cables (6)

Chosen on a screen before a new mine as soon as there is something to choose: enough money for
the second cable, or layer 2 reached (`Profile.has_a_choice`). The first is free, the others are
bought once. They replace "one character".

| Cable | Good | How it fails | What it changes |
| --- | --- | --- | --- |
| Splice line | full length, a cut can be tied again at the broken end | one falling rock cuts it | a cut is a climb, not the end of the dive |
| Spring line | stretches almost a third past its end and snaps back | snapping back from a far stretch spills a fifth of the bag, the best ore first | reach for one more ore, but with an empty bag |
| Anchor chain | a cut per trip bounces off, saws twice as fast, stays cool | the winch lifts it slowly and magnets hold it harder: the air runs out | straight, brutal routes |
| Hemp rope | a fast winch at bends, no magnet or spark shock touches it | every bend it runs over frays it, down and up, a full bag twice as fast, until it parts; sparks and heat burn it, it cannot saw, and after a cut there is no stump to climb on | plumb straight shafts, small bags, fresh rope at every winch |

| Root line | a bend that stands for two and a half seconds takes root and lets out 3 m, nine roots at most | a fifth shorter, every root slows the winch until it is torn loose, grubs eat it twice as fast | winding is the plan: bends are planted where they can stay |
| Glass line | lights the rock along its whole way and shows ore beside it, never hot, no magnet holds it, a piton to begin with | five bends since the last piton crack it, a spark too | few bends, or a piton before the fifth |

The longer the way and the fuller the bag, the slower the winch. A white mark on the air
gauge shows the air the way home needs right now.

## Two tools for the cable

Up to 0.16.0 everything a player could do was there after the first hour: dig, reel, pin, blast.
What came later were rules of the ground and numbers. Two finds change that, both in
layer 2 (the hammer may come in layer 3). Both work only through the cable, so a straight, whole cable is worth more than
before, and both are useful until the end.

**How others do it.** Dome Keeper gives its second hour to machines that carry for the player
(the lift, the teleporter): the trip changes, not the drill. SteamWorld Dig 2 hands out tools (the
hookshot, the bombs, the jet engine) and has shown the player places they open long before. Wall
World puts a clock on the way home, so when to stop digging is the choice. Spelunky has few verbs,
but each meets every other thing in the level: a rope is a way down, a way back and a trigger.
Taken from them: something that works while the player digs on, closed places seen before the tool,
and a tool that does something with nearly everything it meets.

| Candidate | For | Against | |
| --- | --- | --- | --- |
| **Runner**: the bag climbs the cable alone | changes the length of a trip and what a good cable is; bends, valves, saws, hemp and cuts all act on it | must not become a second bag for free, so it has few hooks per trip | **built, found in layer 2** |
| **Tuning hammer**: strike the cable and a tone runs up it | makes the cable an instrument for finding, opening and defending; straight cable carries further | needs a target in the level: skins; must not replace the scanner, so it only reaches two tiles | **built, found in layer 2 or 3** |
| **Free walk**: unhook the cable, walk on, hook it up again | tension, strong picture | says the cable can be left behind, which is the one thing the game must not say | rejected |
| **Drop weight**: let the plumb fall down a shaft to open it | fits the name | a second dynamite, and only downwards | rejected |
| **Swing**: leave the wall and swing to the other side | fun in the hand | needs real physics where the game counts tiles; no use in a tunnel one tile wide | rejected |
| **Heave**: pull the cable taut so that it saws | close to the hook of the game | the winch does that already, holding a key longer is no new choice | rejected |

**Nobody may miss them.** The keeper speaks of the runner as soon as the cable reaches 54 m or he comes to
layer 3, and of the hammer once a bag went up with the runner, or in layer 3 (`TaleRules.is_due`). The room lies there
on every trip until he has been in it, and after two trips in vain the keeper goes himself and brings the tool
(`MineTales`, `TaleTable.PATIENCE`). Each lies where it is the answer: the hoist room is full of more ore than a bag
holds, and next to the hammer the best ore of the layer lies behind a skin.

**Runner** (R, LB). It sends everything in the bag up the cable at 70 percent of the speed of the winch, slower
with every bend. It saws at the bends it passes and wears hemp there, a shut valve holds it, a cut
drops the ore where it hangs. What arrives is paid at once and is safe from a blackout. One, two or
three times per trip (900, 4000, 9000). **Bunkers** from layer 2 on hold about two bags of ore.

**Tuning hammer** (F, RT). The tone runs from the miner up the
cable for 45, 80 or 130 m; every bend swallows 8 m. Within two tiles of the cable ore and chests
ring back, skins tear open for 15 seconds (never closing over the cable), buds burst, glands,
valves and grubs hold still for 10 seconds, and a hunter runs off, while a sleeping one wakes. With
the heart on the cable the next beat does not jerk. Magnet rock lets go of a ringing cable for 15 seconds. Glass takes stress from it. Seven seconds
between two strikes. **Drums**, hollows with good ore behind a skin, lie from layer 2 on, most of
them in layer 5.

The shop sells the first step too from layer 3 and 4 on (`UpgradeTable.FOUND`). Contracts and the daily dig are made without them; the weekly dig lends one runner. Rules:
`MineRunner`, `MineFork`; places: `VerbGenerator`.

## Rigging

The cable can stay in the mine: two presses on a piton tie it off as a **fixed line**. Along it he
slides down at double speed and is pulled up past every bend; the length stays off his drum until he
unties it. The **hoist** sends one bag at a time up a line without a hook, a **weight** of eight
pieces makes riders and bags faster and saws the line straight. Every rule of every layer meets a
line, every cable makes another line of it. The reason to build one are the **lodes** that glow beside
the shaft from layer 2 on: lumps no cable carries, which only a line brings up, and side galleries worth
several trips. Hunters go for a line while something climbs it. The irons come from the old line of an
earlier miner, the hoist and the weight from the first two lumps. All of it is in `docs/rigging.md`.

## Hazards

- **Boulders and gravel** fall when the tile under them is opened, after a short wobble.
  On the miner they cost air. On the cable they cut it.
- **Gas pockets** (layer 2) flood nearby tunnels for a few seconds. Air drains five times
  faster in the cloud.
- **Water** (flooded pockets) finds its level like water does, slows the miner, uses more air, drains when opened from below
  and turns lava into slag.
- **Crystal** shatters as a whole cluster when one tile breaks.
- **Magma** (layer 3) runs down every open tunnel when its pocket is opened, burns the
  cable and sets into slag after a while.
- **Steam vents** (layer 3) blow on a fixed beat, with a hiss before every blast. The jet
  costs air and heats the cable.
- **Spark veins** (layer 4) send a shock down a cable that lies beside them, every five
  seconds. Each one costs air.
- **Pulse stones** (layer 4) hum, then drag a miner who stands in their line towards them.
  The winch does not turn meanwhile, and the blow at the end costs air.
- **Glands** (layer 5) swell while the cable touches them and then burst: the acid burns the
  cable through. Dig them out early or pull the cable away. Away from it they shrink again.
- **Valves** (layer 5) sit across the open vessels and shut on a steady beat. A shut valve
  holds the cable, so the winch stops, and it hurts a miner who stands in it.
- **Grubs** (from layer 2, in nests) come to a cable that lies still beside their nest and bite off
  2 m for the rest of the dive. Keep the cable moving, lay it elsewhere or dig the nest out.
- **Dynamite** is the player's own hazard: a 3 by 3 blast on a fuse, which loosens
  everything above it.

## Upgrades (10 lines)

The last level of the drill, the tank, the bag and the winch costs 7000 to 12000 and is meant
for the money of layer 4. The cable has no such level on purpose.

Five groups of two: cable and pitons, drill and dynamite, tank and winch, bag and runner, lamp and
tuning hammer. Values and prices: `UpgradeTable`. The shop sells only what everybody needs; what
makes one mine different from the next hangs in the halls, see [patents.md](patents.md).

Each group has a board of its own. A lit board can be paid, a dark one shows how much of its price is
saved, a full row of pips is done. One part is named with the reason (`ShopAdvice`): what helps
against the thing that held the last trip back (air, bag, cable, rock, heat, bends; `TripLog`), else
the biggest useful step the purse pays for, else what to save for. The goal panel names the same part.

- **Pitons** pin the cable where the miner stands: bends above the piton stop counting for
  winch friction. They are picked up again when the miner reels past them.
- **Cable** and **winch** do two things each: a longer cable also stands more heat, a stronger winch
  is slowed less by bends.
- **Runner** and **tuning hammer** are found, see above, and sold only to who went past them.

## Patents (6)

Two machines hang in each of the three halls, one of them for the rest of this mine: Long drum or Twin
hook, Rivet gun or Plumb drill, Breather line or Fuse line. Whoever walks up to one has it, and may
change his mind for three trips. Rules, numbers and reasons: [patents.md](patents.md).

## Money

Money must stay a question until the heart, and after it. Five things ask for it besides the shop
(`PaidHelp`), and each gets dearer the more it is used:

| What | Price |
| --- | --- |
| Both relics of a chest | 1500, twice as much at every further chest of the mine |
| A relic from the keeper, at every winch below the surface | 3000, twice as much every time in the same descent |
| The harness for the heart: it pulls and brakes about half as much. In the last hall, or let down the cable to who already hangs there with the heart: that is where the money of the last bags is at hand | 9000, once a mine |
| Three other charts | 1000, twice as much every time before the same mine |
| The cable made whole again at a winch (cuts, worn drum) | 250 for each metre |

The ores of the layers are closer together than before: the deepest is worth 40 copper, not
200. One full bag of the Living Rock used to pay for everything left in the shop.

## The yard grows

Coming home must be a reward, and coins that are left over must have a use that is not a better drill.

**By itself** the yard shows what was done: the winch house starts with holes in the roof and is mended as money
is earned and parts are bought (`YardPlan.care`), gets paint, an attic with a light and window boxes; those who were
met below (stoker, hermit, clockmaker, gardener) move in and sit by the fire at night; every hunter that was
shaken off hangs as a plaque on the smithy; rain leaves puddles, snow a snowman. This comes on top of the
parts, cables, relics, hearts, the depth and the town that were there before.

**For coins** the keeper has eight things built (`HomeTable`, "The yard" in the winch house): a fire 250, paint for
the roof 450 (then any of five colors for nothing), a garden 800, an orchard 1300, a windmill 2000, a clock
tower 2800, a dome for the stars 4000 and a balloon 6000, 17600 in all. They open with the layers 2 to 5. Garden and orchard grow with
the trips. **None of them helps in the mine**, and the page says so.

The left end of the yard is the place of the Great Winch: a wheel with seven hooks, one for each heart
([hearts.md](hearts.md)).

## Relics (25)

Found in chests, one effect each for the rest of that mine. Every one changes a rule:

| Relic | Effect |
| --- | --- |
| Wire saw | the cable saws ordinary rock in every layer |
| Splicing knife | every piton in the cable holds 1 m of spliced-in spare cable, so pinning well also means more cable; with no piton left, one is knotted from 1.5 m of the cable (until the next winch); any cable can be tied again after a cut, and a cut does not cost the bag |
| Drag hook | ore right and left of every tile the drill breaks, across the way it digs, is hooked out of the rock into the bag (the rock stays), and ore lying within three tiles jumps in: a plumb shaft reaps three columns |
| Breathing pin | no air is used within three tiles of a set piton |
| Counterweight | the fuller the bag, the faster the winch |
| Geode heart | falling boulders burst into six pieces of ore |
| Guardian bell | the first blackout brings the miner home without the bag |
| Ember coil | the hotter the cable, the faster the winch |
| Shaped charge | dynamite blasts a shaft five tiles down |
| Brass canary | gas and steam do no harm, and gas fills the tank |
| Plumb bob | a third of the air while the cable has two bends at most |
| Green lung | every bud that is dug gives air |
| Iron shoe | the more cable the magnets hold, the harder the drill hits |
| Echo stone | every room entered for the first time fills the tank and shows the next two below |
| Spark eater | shocks along the cable give air instead of taking it |
| Pulley | every set piton gives 10 m of cable, up to four |
| Worm gear | from the fourth bend on, the drill is one step stronger; the same bends slow the winch |
| Ore trolley | the winch feels 40 percent of the load; ore that a full bag has no room for hangs on the cable, a cut drops it |
| Shear pin | a set piton tears out in place of a cut; comes with three pitons |
| Air hose | half the air on a short cable, half as much again at full length |
| Knotted string | every bend of a trip raises the price of its ore, up to eight |
| Long fuse | dynamite goes off at the last bend and spares the cable |
| Harvest wire | the cable saws ore out where it bends around it |
| Hot wire | from 30 percent heat the cable cuts every ordinary rock |
| Reversed pole | magnets no longer hold the cable, they pull more of it off the drum |

The last ten are closed at first. The first heart opens two, and every chart names the one that its
order opens. What each needs, changes and when it is dealt is a record in `RelicTable`; what it does in
the mine is in `PerkRules`. Five that only changed a number are no longer in chests. A relic that would
do nothing (a knife on the splice line, the coil above the Kiln) is not offered.
Fixed, known effects; nothing is sold as a random reward.

## Contracts (30)

Handmade goals on fixed seeds, opened from the main menu. The client lends the kit and the
cable, so a contract tests the player, not the shop. Ore sold in a contract is not paid out;
the reward is paid in full once and a quarter of it on repeats. They unlock with the deepest
layer reached. Goals: copper in four dives, depth with one bend, a fast sale, a strongbox,
silver without a cut, sawing, visiting rooms, gold on the smallest tank, opals below 60
percent heat, the gate, hemp that may hardly fray, a sale without spilling, sunstones against
the clock, star iron on a cable the magnets hardly hold, aurorite with few shocks, the lock on
hemp, pearls against the clock, the heart with one cut at most. The
newer twelve lie in mines of a nature, and six of them lend a relic the player has to understand:
depth between plates, metres from the pulley, roots, glass, a lake bed, paid bends, the trolley, the hot
wire, rooms among grubs, the reversed pole, holes that close and the heart on glass. Contracts for layer 3 and
below start at the winch above it. Data: `ContractTable`.

## Shifts (difficulty 1 to 8)

Bringing up the heart opens the next shift. Each one keeps the rules of those before it and adds
exactly one; ore pays 10 percent more per step. Data: `ShiftTable`, rules: `MineShift`.

| Shift | Rule |
| --- | --- |
| 1 Loose rock | loose rock falls twice as soon |
| 2 Short cable | every cut costs 4 m of cable for the rest of the mine, 16 m at most |
| 3 Heavy bag | with more than half a bag the miner uses half as much air again |
| 4 Quakes | every 90 seconds, 3 seconds after a rumble, the ceiling over the cable comes down wherever it is one tile thick |
| 5 Rusty winch | every bend slows the winch twice as much |
| 6 Worn drum | every dive costs 1 m of cable until the next hall |
| 7 Brittle cable | more than ten bends since the last piton crack any cable (glass: from five) |
| 8 Closing rock | every hole away from the cable closes again, in the whole mine |

**Starts below.** Who has seen a lower hall can pay for a lift down to it when a
new mine is opened (prices: `ShiftTable`). It saves the way and skips the chests above. Together with
the shifts and the last upgrade levels this is what late money is for.

## Controls

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Move and dig | WASD or arrows | left stick or D-pad | wheel under the left thumb |
| Reel in (hold) | Space | A | cable drum under the right thumb (hold) |
| Set piton | Shift | X | Piton button |
| Dynamite | Q | Y | Dynamite button |
| Send the bag up | R | LB | Send button |
| Strike the cable | F | RT | Strike button |
| Shop (at a winch) | E | RB | Shop button |
| Pause | Escape | Start | Pause button |

All game actions can be rebound in the settings, keys and pad buttons each on their own; a key
taken from another action hands that action the old key. The button names follow the pad: A B X
Y on the Steam Deck and Xbox pads, shapes on PlayStation pads, the swapped letters on Nintendo
pads.

## Accessibility and comfort

Asked once at the first launch (language, text and interface size, reduced motion,
fewer flashes, color-safe palette) and always in the settings. Fewer flashes dims every flash of
the screen to a sixth and stops fast blinking. The color-safe palette changes the signal colors
and draws a sign over every hazard in the mine (waves for heat and lava, dots for gas, a zigzag
for sparks, rings for glands and pulse stones, arrows for vents, a cross for nests, bars for
magnet rock), so no danger is told only by its color. A running descent is written to disk every
32 seconds and when the game is closed or put to sleep.

The touch controls are things of the mine: a wooden wheel with a knob that follows the thumb
anywhere on it, and a drum with the player's own cable wound on it, which turns while it reels and gets emptier
as the cable runs out. Piton, dynamite and shop are lids of a tool box in an arc the right thumb
reaches. A finger keeps what it took hold of, so moving and reeling work together.

## Feel and look

Darkness, a warm headlamp, ore that glints. All art is drawn in code: a 28 px tile atlas
with a matching normal and glow atlas (`TileAtlas`), lit per pixel by a shader that reads
the sim's light field (`MineView`). The cable is a smooth polyline with sag and sway that
tightens and turns from mint to amber to red as it runs out. Dust on every hit, crack
stages on tiles, rising pitch on ore streaks, one soft swing of the picture on a cut, a cave-in or a near blast (it stands still else),
a red edge and a beeping tank when the air is low. Two diegetic gauges arc around the
miner (air left, cable right); the same numbers are in the HUD on brass
instruments (an air clock with a white hand for the way home, a drum of cable, a bag behind
glass, a flame for the heat), which grow, ring and beat when they alarm. On the first descent
each has its word below, and short notes explain them one after the other. The bends that slow the winch grind
while it pulls, louder with every bend.

Each layer has its own ambience loop, back wall and tint. The back wall lies deeper than
the rock and moves a little slower with the camera; on it hang things of the layer (props and
lanterns, fossils, glowing cracks, iron plates and runes, veins and tendrils). Dust, embers,
sparks or spores float in the open tunnels. Rock is worn round at its outer corners and two
kinds of rock meet at a joint. Ore that breaks jumps out and flies into the bag. The Kiln glows from the seams
themselves, the Vault from the field around magnet rock. Every rock has its own dig and
break sound. The six cables are drawn
differently (twisted rope, coils, links, laid hemp that loses threads, a vine with leaves, glass with light in it) and glow when they are hot.

Palette: umber black, bone white text, verdigris accent, lamp amber and coin gold.
Fonts: Big Shoulders (display) and Outfit (text), both OFL.

## Mastery: the ledger and achievements

After the first heart the game asks for the other six ([hearts.md](hearts.md)): the last screen names the next one, one of the
three charts leads to a heart that is missing, and the Great Winch hangs in the main menu with the empty hooks. Beside that:

- **Seals.** The ledger (main menu) keeps the hardest shift each cable brought a heart up on:
  six cables by nine shifts, 54 seals, a page for collectors. A new seal is named on the last screen of the mine. A
  harder shift therefore matters for each cable on its own, and the cable screen is a choice of
  which seal to go for next.
- **Natures.** The ledger marks the natures a heart came out of; the charts are the way to the
  missing ones.
- **Achievements** (31, `AchievementTable`, rules in `AchievementRules`): the halls, the heart,
  a quiet pull and a heart without a cut, shifts 2, 4 and 8, all cables and a heart with each,
  three cables with the seal of shift 4, every nature, orders, relics, contracts, the endless
  depth, seeded digs, and skills of one mine (nine roots, a splice, 40 tiles sawn, 40 m plumb, a
  strongbox, three knots). They are kept in the profile on this device and shown in the ledger.
  While the Steam app id is the test id 480 nothing is written to Steam; with an own id
  `FeatKeeper` sends every earned one, also the ones from before.

## Retention

- Depth record in the HUD and the menu, toast on a new record.
- Layer reveal banner on first entry into a layer.
- The goal panel in the HUD counts the ore in the bag. It names the best thing the money
  buys right now, else the nearest thing to save for, else a cable, else the next depth.
  When the money is only there with the bag sold, it says so.
- Every last screen ends with a next goal (`NextGoal`): before the first heart the same as the
  goal panel; after it the next missing heart, then a shift still closed, then the owned cable with the weakest seal, then
  the endless depth to beat. Contracts name the next open one, the daily and weekly digs say
  when they come again. Best lists on the last screen show the top three and this attempt.
- Daily dig: the same mine for everybody on a UTC day, a fixed kit, one descent. Score is
  sold value plus five per meter of depth, sent to a per day leaderboard through
  `Platform.backend`.

- Weekly dig (full game, after the Ember Hall was reached once): one mine from Monday to
  Sunday UTC with a lent kit, from the Ember Hall down. Cable and shift change every week.
  Every try goes on a list on this device, the best one to the board of the platform.
  Rules: `WeeklyRules`.

## Demo and money

Premium game with a demo. The demo is the whole first mine: it ends when the first heart is up.
Its last page shows the seven hearts, says what the full game has on top (counted from the tables,
`DemoOutlook`) and has the "wishlist the full game" button, which also stands in its main menu
under "Descend". The first heart, the money and the gear are kept, and the full game goes on with
the same save (same folder, same file). Whoever keeps playing the demo gets paid for more hearts,
but none is added. It has two of the six cables and the first four contracts, no charts, no harder
shifts, no endless depth, no weekly dig and no starts below. All limits are in one place:
`DemoRules`. No in-game purchases are planned for
the PC version. On mobile the model is free to try with one unlock (`Entitlements`); the
same wall offers the unlock there.

## 1.0 roadmap

What "finished" means. Own designs only: no content, names or art from other games.

| | Now | 1.0 |
| --- | --- | --- |
| Layers | 5 and a finale | 5 and a finale |
| Cable types | 6 | 6 |
| Relics | 30 | 30 |
| Contracts | 30 | 30 |
| Set-piece rooms | 60 | 60 |
| Hazards | 12 | 12 |
| Difficulty steps | 8 | 8 |
| Seeded modes | daily and weekly | daily and weekly |
| After the ending | charts with natures and orders, a harder shift, endless depth | the same |
| Price | | 12.99 to 14.99 USD |

Why: players of comparable games praise the loop, the digging, the pixel art and the music.
They complain about doing the same thing all the time, runs that look alike, a single
character, no save during a run, an abrupt ending, money without use at the end and upgrades
that make digging itself irrelevant. Each layer therefore adds one new rule for the cable,
cables stand in for characters, rooms and contracts make mines differ, a descent is always
saved, and no upgrade goes around the cable.

**Not planned:** waves of enemies against a base, co-op at 1.0, paid random rewards.
