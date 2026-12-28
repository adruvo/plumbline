# Seven hearts and the Great Winch

Every kind of mine has a heart of its own. It lies in the same chamber at the bottom, but it comes up in its own way: what
saved the last one is no help with the next. The first is the one of [gdd.md](gdd.md), "The heart". Table: `HeartTable`, rules: `HeartRule`
and one file each, bot: `HeartCraft`.

## The rule

One sentence for each heart, said by the keeper before the mine (on the chart) and by a plate when the miner looks into
the chamber. The strain dial is the same for all of them: at 100 percent the cable parts and the heart sinks back.

| Mine | Heart | What strains the cable | What is of use | Tool |
|---|---|---|---|---|
| Common | the Heavy heart | every pull, every bend, every beat | a straight way, rests | winch |
| Hollow | the Swinging heart | the length that hangs free under the last bend or piton; it does not calm down while it hangs long | a piton every few tiles, or a winding way | pitons |
| Faulted | the Broken heart | its two halves, one at a time, each as heavy as a lump | carrying them to the two pans of the great beam (0.29.0, [journeys.md](journeys.md)); in contracts, digs of the day and older mines a tied line to each half | the scales |
| Drowned | the Floating heart | in a mine with a journey (`HeartTowing`): it swims up by itself and takes him along, and every five and a half seconds it tugs, half as hard with a full bag; in an older one (`HeartFloating`): every tile up, resting does not help | holding it back with down, above all when the ring shows that it is about to tug; step aside for a side way. In an older one: ore in the bag, without ore a piton every five rows | the bag |
| Iron | the Clinging heart | in a mine with a journey (`HeartLeaning`): one wall draws it every four seconds, and a ring shows which; in an older one (`HeartClinging`): rock beside it, left and right | leaning to the other side until it lets go; in the older one digging the walls away | drill |
| Burning | the Waking heart | in a mine with a journey (`HeartKiln`): lava that climbs after it, and pulling while the heart flares; in an older one (`HeartWaking`): bends, and the lava | breaking the thin plates beside the way, the lava runs off there; a stick that goes off under him holds it for a while | dynamite |
| Living | the Listening heart | moving while it beats; in a mine with a journey (`HeartHearing`) it beats out of time, and a wrong answer to its row strains too; in an older one (`HeartListening`) it is steady | standing still on every beat, and knocking its row back | patience |

- **Every further heart is stronger** (`HeartTable.WEIGHT`): the second pulls at 85 percent of the first, the seventh at 125.
  Each time it sank back in a mine it is 20 percent weaker there, three times at most: nobody loses it ten times in a row.
- **The Floating and the Clinging heart take hold of the rock three times** on the way up (`HeartSnags`) and let go after six pulls he stood well.
- **A heart that sinks back keeps nothing.** The lava falls, the halves lie where the line let go of them.
- **Hunters still come for it.** What holds the cable strains it as before.
- **Contracts, the dig of the day and of the week** keep the heavy heart in every mine: their texts promise it.

## The Great Winch

It stands at the left end of the yard, seven hooks on one wheel. The first heart hangs in it with six empty hooks beside
it. It hangs in the sky of the main menu, and its page (`GreatWinchScreen`) opens from there and from the yard: for every hook
the mine, how its heart comes up, and what it opens. Each opens one thing with a use, for good:

| Heart | Opens |
|---|---|
| Heavy | the mine under the heart (as before) |
| Swinging | both patents of the Ember Hall in one mine |
| Broken | the whole map: any kind of mine can be picked, not one of three |
| Floating | another cable at every hall, from those he owns |
| Clinging | the cable holds once in every mine where it would have parted (cut, frayed, burnt, torn), like a sheath for nothing |
| Waking | the first relic of the keeper costs nothing in every mine |
| Listening | an heirloom: one of two relics of the last mine comes along into the next |

Hearts of older saves hang in it already: the profile has kept the natures a heart came out of since 0.6.

## How it is measured

- `tools\balance.cmd hearts`: every heart with a bot that knows its plan and with one that plays the heavy heart everywhere.
  Wanted: the first brings each up in most tries, the second at most two of the seven.
- `tools\balance.cmd timeline` with seven hearts: at least 3.5 bot hours to the last one, no gap over 10 minutes in the first three.

## What each chamber looks like

Art only, no rule hangs on it (`ChamberLook`, `HeartLandmarkArt`). The skin, the wall and the vessels have colors of
their own, and one great thing stands behind the heart.

| Nature | Skin | Wall | What stands there |
| --- | --- | --- | --- |
| Common | red | plum | the ribs of something that was here first |
| Hollow | pale blue | indigo | a plumb bob as large as a man, and the arc it draws |
| Faulted | sand | slate green | a fault with light in it, the beds stand off on both sides |
| Drowned | sea green | deep blue | the shell of an animal from the old sea, and weed |
| Iron | violet | grey steel | a horseshoe magnet that spans the chamber |
| Burning | orange | dark red | two falls of lava between black pillars |
| Living | leaf green | violet dusk | mushrooms as high as houses |
