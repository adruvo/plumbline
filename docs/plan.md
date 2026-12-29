# Plan

The goal is the 1.0 described in [gdd.md](gdd.md), "1.0 roadmap".

## Done: 0.35.0, words and pages of the third audit

1. **The rule of a place** hangs as long as it takes to read, stays in the panel under the purse until the place is solved, comes again after two
   failures and stands in the pause. Larger letters, written as a sentence.
2. **Patents are a page** with both cards, like the relics. Nothing rises under the bubble of the keeper.
3. **Tips** ask for their reason again before they speak. In a journey the goal is the next place. No layer says its name in the middle of a place.
4. **The page of the kit** names the keys by where the focus is.
5. **All texts read once** in English and Slovak: about 180 changed. One name for one thing (orders are *objednávka*, contracts *zákazka*), American
   spelling, commas, full stops after rules.
6. **Words two fifths longer** are checked on every page, on the rising words and on the touch buttons.

## Done: 0.34.0, a second try begins where he stopped

1. **The second try** (`JourneyTries.go_on`): he does not dig the way he knows again. He begins at the winch under the last place he solved, first
   chooses the patents of the halls he passed, and with all three places open he stands right over the hall of the heart. A second visit takes 2 to 5
   minutes in place of 7 to 10. No new system and no new text.
2. **Every week can be finished** (`WeeklyRules.start`, `CableWay`): the cable of a week is at least 15 percent longer than its longest way from winch to
   winch. All 1565 weeks of thirty years are checked (`tools\balance.cmd ways 1565 2970 weekly`), 3705 and 3789 with them.
3. **The worst frame** was not the blast but the moment he comes home: a room is laid out in the dark and a dozen blocks of rock were painted in the
   same frame. Blocks are 4 by 4 tiles now and at most six are painted again in one frame, the nearest first (`RockSheet`). Six runs each in turns, shared
   PC: worst 11.5 ms in the middle (16.1 before), 4 of 6 under 12; mean 3.8 ms (4.1).
4. **The outfit does not get dearer after the fourth heart** (`OutfitTable.MOST`): it cost more than anybody had, and the money lay about.
5. **Numbers**, twelve careers as in 0.32.0: purse at the end 2600 to 14900. Of two other careers one ended with 16400. The gap of 11.6 minutes after a lost
   heart is gone; one careful career had 11.8 minutes when it lost the same heart four times.
6. A bot could wait for ever where nothing takes its air (careers 11 and 24). After 45 seconds it goes home, as a person does (`Career.HANGS_ABOUT`).

## Done: 0.33.0, the ground for fourteen languages

Nothing new to read yet: the choice still shows English and Slovak (`Languages.READY`), the others are seen with `tools\pages.cmd --lang=`. They
are translated once, after the audit. What is ready is in [languages.md](languages.md): fonts for four more scripts (OFL,
cut to the signs in use), plural forms, units, capitals and joins without pieces, the first choice of language (Steam, then the system), 60 words of the
glossary, a trial of 50 texts in twelve languages on every page at ten sizes. The trial found the shop on a phone too small for eleven of
them: the plate on a card is measured by the phone's card now, and the words below fit themselves into two lines. It also found an older
fault: with reduced motion a nameplate whose title folds stayed one line high at some widths, in any language.

The package grows by 5.1 MB, of which 4 MB are the engine's data for line breaks. Whole texts will add about 1 MB of letters.

Checked: 6890 pages each in English, Slovak and the long words, 7836 to 8916 at each of ten sizes in the twelve languages of the trial, none wrong.

Open: the translation, and somebody who reads each language. Report of mistakes: the page of the game in the store.

## Done: 0.32.0, no mine is a dead end

1. **Every mine can be finished**, and a check says so (`WayCheck`, `tools\balance.cmd ways`): from every winch to the next one, to every place and
   to the heart, with the poorest kit a bot had there and with the twist that takes most from it. 9000 mines of all
   kinds with all hearts, the endless rounds, the daily and the weekly dig: none is shut. Two weekly digs, both after the year 2040, were
   tight: 69 and 74 m counted along the tiles for a cable of 72 m (repaired in 0.34.0).
   It found walls across the way from a place to the next winch, a weekly dig whose cable was too short, plates
   whose only gap led into the wall of a room (`PlateGap`), and the worst of all:
   **with "Sticks for a drill" a drill of the fourth level did not open the gate of the next hall, and no stick does**. At a door the drill
   bites as it always did now.
2. **Another try is not the same way twice** (`JourneyTries`): places he solved in a mine he lost are still open in the next of its kind.
3. **The changes of the endless rounds are in the mines** (`TwistRules.at_winch`): one from the third winch on, one under every winch in a kind
   of mine he knows.
4. **The Hollow mine asks for more**: lamps in the air, a lantern to keep in step with, a ball to bring to rest, the loose pendulum
   (`JourneySecond`, 41 kinds in all). 6 to 7 minutes of new action (2.8 before).
5. **Nobody is kept in one place for good**: a second half asks for less after a minute and a half.
6. **The dial warns in time** (`MineHeart.edge`): the mark stands where one more pull of this heart would part the cable.
7. **Signs and words**: the map of a mine shows a room as one dark chamber, its walls looked like letters. On a phone pages keep off the rim, no
   tip lies over the row he has to knock back, a banner hangs beside the miner, and the key of the Foundry stands clear of the dials.
8. **Numbers**, six careers each: careful 102 minutes in the middle, 5 of 56 hearts lost; mixed 113 minutes, 16 of 65. They are lost to the
   strain, to beasts, to acid and to falling rock. Longest time without news: careful under 4 to 11.6 minutes, mixed 5.8 to 10.3. Purse at the
   end 5900 to 17200, over 15000 in 2 of 12.
9. **Bench** against 0.29.0, six runs each in turns: mean 4.1 ms (3.9), p95 6.8 (6.4), worst 16.0 (16.1). The worst frame of both is the same
   blast, where the rock is drawn anew.
10. **Open:** time without news over six minutes in 2 of 6 careful careers and over eight in 4 of 6 mixed ones. No person has played it.

## Done: 0.31.0, hearts six and seven are journeys

1. **The Burning mine** (`JourneyForge`, `HeartKiln`): he digs a channel through clay, pulls the lever and the lava runs into a mould; lava that freezes on the
   way, a chain of moulds of which two of five are cracked, the Foundry with one pour for two moulds. The heart has lava behind it and he breaks plates beside the
   way to lead it off.
2. **The Living mine** (`JourneyEar`, `HeartHearing`): the mine knocks a row of beats and he knocks it back; three drums, a small heart that falters, the Ear.
   Every beat is seen on a strip as well as heard. The heart beats out of time and stops three times to knock with him.
3. **Sixteen new things** that the places ask for afterwards (`JourneySecond`, 37 kinds in all). New action for a bot that knows the answers, in a mine it
   finishes: Burning 5.5 to 6.1 minutes, Living 4.8 to 5.6.
4. **The picture looks where it matters**: down along the channel at a lever, over the whole place where he has to see all of it.
5. **Numbers**, eight careful careers of seven hearts: 83 minutes in the middle, purse at the end 3500 to 13600. Of 64 tries for the hearts two to seven 4 were
   lost. Six careers of careful, careless and greedy bots: 98 minutes, 10 of 46 lost. Together 13 of 100.
6. **Open:** hardest for a careful hand is still too easy (6 of 100). One careful bot (career 24) wound its cable round a pillar under the first winch of an Iron
   mine and never came out of it; a person pulls and is free. No person has played it.

## Done: 0.30.1, no word outside its card

1. **The page of a round** ("This round is different"): "Take this one" fell out below its card, and the HUD and the slips of the board could be read
   through the page. Cards grow with what is in them now (`Parts.into_card`, all of one page as tall as the tallest), picture and name stand at the top,
   the words begin on one line. All nine pages with such cards had the same trap; on the charts "Dig here" hung out by 31 pixels.
2. **What lies under an open page is not drawn** (`UiOverlay`), the buttons of a phone too.
3. **A page that does not fit is drawn smaller** on a desktop as well (`PhonePage`): with the largest text, in a small window, with long words.
   A nameplate, a tip and the slips of the board move out of the way of the instruments there.
4. **The check** (`PageLook`, `PageBook`, `tools\pages.cmd`): every page with the longest things it can hold, ten sizes, English, Slovak and words a
   third longer. See [testing.md](testing.md).
5. **Rock that looked like an error**: glowing rock and the coals are dark plates with the glow in the gaps, wide in the middle of a patch and closed at
   its edge; the nerves of the Living Rock taper and fork; gas is bubbles instead of something like writing. The drawings run on over the tiles
   (`GrownTiles`). `tools/rock_sheet.tscn` puts all rocks on one picture.
6. **Open:** with words a third longer the help text of a shop card loses its last line on a phone.

## Done: 0.30.0, hearts four and five are journeys

1. **No place is shut** (`JourneyGround.open_ways`): in 0.29.0 rooms of the mine could lay bedrock across the way into a place. 16 of 100 Hollow and 17 of
   100 Faulted mines could not be finished. Now 0 of 100, also in a mine from an older save; a test digs into every place of 160 mines.
2. **The Drowned mine** (`JourneyLocks`, `HeartTowing`): tubs, wheels, a tide, the Locks. **The Iron mine** (`JourneyPoles`, `JourneyCrane`, `HeartLeaning`):
   lanes between magnets, an anvil that turns his pole, the Crane. A clamp opens wherever in the lane he passes.
3. **Every place asks for three things** (`JourneySecond`, 21 kinds) in Faulted, Drowned and Iron. New action for a bot that knows the answers, in a mine
   it finishes: Faulted 5.1 minutes (1.0 before), Drowned 5.6, Iron 4.8, Hollow 2.8.
4. **What the mine says now**: how much cable is missing to the heart, and that a straighter way down is the answer.
5. **Less lost by one mistake**: air lasts four times as long in a place that is not solved, the men at the winch pull him up once, a heart that sank back is
   tired. The guide takes an eighth, not a third.
6. **Money**: half of the ore pays the crew in these mines, the bonus for a heart is a quarter.
7. **One painted arrow** (`PixelSign`) for all signs, rings and frames of the mines.
8. **Numbers**, eight careful careers of seven hearts: 84 minutes in the middle, heart on the cable 7.8 percent, purse at the end 3900 to 24800, 10000 in the
   middle, longest time without news 3.4 to 12.0. Of 77 tries for the hearts two to seven 13 were lost
   (17 of 100). Careful, careless and greedy bots mixed: 114 minutes, 38 of 103 tries lost, purse 3900 to 26600, longest gap 3.3 to 25.4.
9. **Bench** against 0.29.0, six runs each in turns: mean 4.1 ms (3.9), p95 6.8 (6.4), worst 16.0 (16.1). The worst frame of both is the same
   blast, where the rock is drawn anew.
10. **Open:** hearts six and seven, Hollow has no second things yet, gaps over six minutes where a mine is lost or has no places. No person has played it.

## Done: 0.29.0, hearts two and three are journeys

1. **The design of all six** ([journeys.md](journeys.md)): what is different on the way down, what he does nowhere else, the last hall, the surprise.
2. **The Hollow mine is swung** (`JourneySwing`, `JourneyBells`, `JourneyBob`): three gulfs in which left and right in time make the miner swing.
   He breaks walls, rings plates off walls, and drives an iron ball. The Clock is the last hall, and its pendulum comes loose with the last stroke.
3. **The Faulted mine is weighed** (`JourneyScales`, `JourneyStones`, `HeartWeighed`): ore, a pan with a hole, stones with their weight on them.
   Both halves of the heart lie in the pans of a great beam, and he rides up on it as the weight that keeps it level.
4. **An outfit for one mine** (`OutfitTable`, `OutfitRules`, `OutfitScreen`): second line, lamp crew, digger, guide, gone with the mine.
5. **Topsoil and shale are lighter**: 27 and 25 percent of a picture under 40 of 255 (64 to 68 before).
6. **Who stays long in one mine** gets the star after 20 trips and the lamps after 28. Bots, 32 careers: 21.6 minutes to the heart, longest time
   without news in the first ten minutes 4.9 at worst (8.3).
7. **Numbers**, eight careers of seven hearts: 66 minutes in the middle, as before; heart on the cable 5.4 percent of it (4.4), purse at the end
   17900 to 56300, 32000 in the middle (55600 to 91400), a heart lost in 7 of 8. New action is 2.4 minutes in a Hollow mine and 1.0 in a Faulted one.
8. **Open:** the way to 120 minutes and to a purse under 15000 is the work of the other four mines. A bot in a Drowned mine now and then loses the
   heart many times, that is up to 34 minutes without anything new. No person has played it.

## Done: 0.28.0, the shop window

1. **Shop pictures** ([shop-page.md](shop-page.md); `tools\build_store_art.cmd`): three ideas side by side, the chosen one (cable, corner, heart) in every size Steam asks for.
2. **The trailer** (`tools\trailer.cmd`): forty seconds of real play, filmed at 1920x1080 and 60 frames and cut to music of its own. The cutter refuses a shot of another size.
   **Open:** film it again when the journeys are done.
3. **Eight screenshots** (`tools\shop_shots.cmd`), English and Slovak, and the texts and tags of the page.
4. **The demo** ends when the first heart is up (`DemoRules`). Its save goes on in the full game, and its last page says what waits there.
5. **Release checklist** ([release-checklist.md](release-checklist.md)): what is ready, and what only the owner can do. The wording on AI-made content is theirs to confirm.
6. **Open:** nobody has heard the music of the trailer yet, it was only measured.

## Done: 0.27.0, one voice and a fair heart

1. **One voice** ([voice.md](voice.md); `MineVoice`): tips, plates, words and medals go through one place with ranks and one line. A tour of
   the first career says 167 messages in 25 minutes, 22 of them the keeper's, 8 in its busiest minute (about 30 a minute before), no tip stands under 3 seconds
   (9 of 54 before), nothing lies on the miner. Rising numbers of ore and coins are not counted as messages.
2. **The heart is lost by pulling, not by resting.** What sat on the cable before the hook lets go after five seconds too, a rest gives back
   40 percent while something holds (`MineHeart.HELD_REST`), a bend costs twice as much (`HeartRule.BEND`), and the screen says what to do.
   Careful bots lose it in 3 of 32 careers (13 of 32 before), a mix of careful, careless and greedy ones in 18 of 60: 1, 12 and 5.
   **Open:** 15 to 25 percent were wanted, careful ones are under it and the mix is over it.
3. **News later.** Star, lamps and mill wheel wait for hearts, trap, bit and the lamp out for their layer (as a second slip they may come before,
   the lamp out does), the irons for the hammer. Marked stone and rope way are gone; the Clinging Heart gives a cable that holds once.
   Without those errands the way to the Ember Hall was a quarter shorter, so the second drill costs 1800 (1050), the first dynamite 260 (110) and
   the first runner 1400 (900). Bots on the splice line, 32 careers: 22.9 minutes to the heart as before, layer 3 at 7.2 (4.8), nine new rules
   in the minutes 2 to 5 instead of twelve, longest time without news 2.2 minutes in the middle and 8.3 at worst (5.0).
4. **No screen shake** any more, and a limiter on the master bus: no clipped second in a film of eleven minutes (68 of 675 before).
5. **A deeper start or another shift** is dug, painted and shown in frames of their own, like a chart (57 ms in one frame before).
   **The lobby of the template** is gone. **A bot** that found the wall of a room under its winch stood there for ever: it goes in beside it.
6. **Open:** no person has played it.

## Done: 0.26.0, light in the deep

1. **Rock, hollow and rim have a hue each** from the Kiln down (`DeepLook`): grey ash round dark red, blue steel round brass, the beds of the Living
   Rock round deep blue. Every nature has a hollow of its own in the Kiln, never in the color of water. Pixels under 40 of 255 in a normal picture:
   Kiln 78 to 42 percent, Vault 80 to 45, Living Rock 74 to 34 (`tools\darkness.cmd`). Topsoil and shale are as they were, 64 to 66 percent.
2. **Seven chambers** (`ChamberLook`, `HeartLandmarkArt`, [hearts.md](hearts.md)): colors of their own and one great thing in each, art only.
3. **The shop on a phone** uses the whole height: larger names and prices, words on two lines, long names set smaller and not cut.
4. **Taking a chart** is spread over four frames (`GameChoices`): the colors of the tiles are painted in one of their own.
5. **Open:** no person and no real phone has seen it. The chambers differ only to the eye, their shapes and rules come later.

## Done: 0.25.0, the Old Drum and rounds that differ

1. **The Old Drum** ([drum.md](drum.md); `DrumRules`, `DrumGenerator`): the last place, free to start at once all seven hearts hang. Its walls are cable
   that unwinds and makes his own longer, a band of every layer lies in it, and its heart is another one every six metres. It hangs on the axle
   of the Great Winch in the yard and in the menu.
2. **An endless round is different, not shorter** (`TwistRules`, `TwistTable`): one change of two until its bottom, of three with the drum up. Seven
   changes; upside-down gravity, two cables and a round without any winch were dropped.
3. **Numbers**, eight mines each, full kit. The drum: 6 of 8 for a bot that knows the hearts, 4 of 8 and three times as long for one that plays them all like
   the heavy one. Rounds without a change 6 of 8 to the bottom; pairs 8, thin cable 7, air, night and sticks 6, roof 5, counterweight 3, which the bot does not
   know to fill its bag for.
4. **Open:** a drum takes a bot five minutes, so the way to everything is still far from 3.5 hours. No person has played it.

## Done: 0.24.0, seven hearts

1. **A heart of its own for every kind of mine** ([hearts.md](hearts.md); `HeartRule` and one file each, `HeartTable`, `HeartCraft`,
   `HeartPlay`, `HeartMarks`). Six of them only wake once the first, heavy one hangs in the yard. What each asks for is said on its chart,
   in its chamber, on the cable and on the page of the Great Winch.
2. **The Great Winch** (`GreatWinch`, `GreatWinchArt`, `WinchSign`, `GreatWinchScreen`): a wheel with seven hooks in the yard and in the
   main menu. Each heart opens one thing with a use: both patents of the Ember Hall, the whole map, another cable at every
   hall, the rope way on the board, a free relic of the keeper, an heirloom. Older saves find their hearts in it.
3. **Hearts are the goal after the first one**, no longer the 54 seals (`NextGoal`); one of three charts always leads to a missing heart.
4. **Pace to the first heart.** The boots and seven firsts were gone since 0.23.0, so trips were slower and less was new. A step takes 7 ticks
   (9), the first winch pulls 10 m/s (8), the fourth drill costs 6500 (11200). Bots on the splice line, 32 careers: all won, 22.9 minutes in the
   middle (26.0), 37 at most, the longest time without anything new 2.3 minutes in the middle and 5.0 at worst (3.2 and 8.8), 0.53 blackouts, 18
   different ends. The heart was lost in 13 of 32 careers, more than the 15 to 25 percent that were wanted: open.
5. **A lump under four metres from the winch** is rolled home by hand. **Plates of the patents** have larger letters on a phone.
6. **Numbers of the hearts.** Eight mines each, full kit, from the last winch. A bot with the plan of the heart brings up 8, 8, 7, 7, 6, 8 and 8 of 8. One that plays the
   heavy heart everywhere: 8, 4, 1, 1, 0, 6 and 0; the waking one it gets by force, after 87 parted cables in eight mines.
7. **A lode is laid in half the time** (7 ms to under 4, in the frame he comes home in), with the same result: only rooms in the way are asked,
   and the cells around a place are sorted once for all.
8. **Not reached:** all seven hearts take a bot 54 to 102 minutes (eight careers, 60 in the middle), not the 3.5 hours that were wanted. In two of the eight nothing new came for 11 and 13 minutes while one heart sank again and again. Only a grind
   for money would stretch them, so the time has to come from the Old Drum and the twists of the endless mine.

## Done: 0.23.0, patents instead of price lists

1. **Two patents in each hall, one of them for this mine** ([patents.md](patents.md); `PatentTable`, `PatentRules`, `PatentCraft`,
   `PatentView`). They hang beside the winch, are taken by walking up to them, and can be changed for three trips.
2. **A shop of ten lines instead of seventeen.** Grease, jacket, boots, scanner, sheath, beacon and map are gone. What
   they did is in the lines that stay, and an old save gets its money back (`SaveMigrations`, version 14).
3. **Relics and patents are records with hooks in one place** (`PerkRules`). Each chart opens a relic of its own and shows it.
4. **Every hunter has an answer of its own.** Tying off frees him from the mole only. A tone of the hammer gives five
   seconds with crab, salamander and warden, and never drives them away. Badges stand clear of gauges, lines and beasts, the view
   goes up slowly when something holds the cable over him.
5. **A bot that never came home**: a lump less than four cells below the winch, where no line can be tied. It was in 0.22.0 too.
   Since 0.24.0 a miner rolls a lump that near to the winch himself.
6. **Contracts and cables without the seven lines**: Cold hands allows 70 % heat (60), the beads get a bag more and the heart
   a tank more. The chain is shorter and shrugs off one cut (two), the glass line is shorter and brings one piton (two), the
   root line is longer.
7. **The late frame at the lower winches** was a lode being laid: 4 ms went into asking every cell for its rooms. The worst frame
   of the bench is 12.7 ms (15.9 to 19.7 before), the mean 2.9 ms.
8. **Numbers.** Bots on the splice line, 32 careers: all won, 45 trips, 26.0 minutes to the heart in the middle (0.22.0: 38 and
   20.0) and 48 at most, 0.53 blackouts (0.22). No set of patents in more than 28 of 100 careers. The heart was lost in 11 of 32 careers, more
   than the 10 to 25 percent that were wanted. 18 different ends by parts and patents, 20 were wanted, 32 with relics. The longest time without
   anything new is 3.2 minutes in the middle and 8.8 at worst (2.0 and 5.4), which is worse. Six cables with eight sets, three
   mines each, before the last change to the cables: at least four sets lie within 15 percent of the best for five cables, three for glass.

## Done: 0.22.0, lines that stay in the mine

1. **Fixed lines** ([rigging.md](rigging.md); `MineRigging`, `FixedLine`, `RigHands`). A second press of the piton button
   ties the cable off. The miner rides and slides along the line, hangs a bag on its hoist or a weight that saws the
   line straight. Each layer, hunter and falling rock does something of its own to a line.
2. **Lodes** (`LodeTable`, `RigLodes`): lumps too heavy for any miner, which only a line brings up, and seams worth several trips. They
   come on top of the ore of a mine. The irons lie at the end of an old line in layer 2, hoist and weight come after them.
3. **The big one** (`RigJobs`), a twelfth kind of slip that asks for a line, dealt to whoever ties lines. A second one, the rope way,
   is built and not dealt: bots did it in 20 of 100 tries.
4. **The late frame at the first tie** was the shader of the line being compiled: 84 ms in the exported game with an empty
   shader cache, none since `RigView` draws one line out of sight while the mine opens.
5. **Lines and the five hunters**: tying off shakes off what holds the cable, and three of the five go for a line that carries
   something, see [rigging.md](rigging.md).
6. **Bots that never came home** (3 careers of 128): they hammered where no ring fits, and wanted to tear a skin so near the winch that the
   hammer does not sound. The second was in 0.20.0 too.
7. **Numbers.** Bots, 32 careers: all won, 38 trips and 20.0 minutes to the heart in the middle, 25.5 at most (0.21.0: 39 and 21.2),
   0.22 blackouts (0.56). From layer 2 to layer 3 2.7 minutes in the middle and 5.0 at worst (2.9 and 6.2), the longest time
   without anything new 2.0 and 5.4 (2.1 and 5.0). The plumb line and the stone are 37 of 100 slips (39). The big one was taken in 48 of 100 cases and
   done in 27 of those, the least of all kinds. Over 64 careers before the hunters the rigging made a career 8 percent shorter (20.4 to
   22.1 minutes), which was not the aim. 955 tests.
## Done: 0.21.0, five hunters that read the cable, and something to lose

1. **Five beasts that take hold of the cable** ([hunters.md](hunters.md); `HunterHabit` and one file each, `CableHold`): the mole
   hauls it into its tunnel, the eel winds it up, the salamander runs down it, the crab sits on a bend, the warden sews
   the way home shut. The bite out of the bag and the bite of air are gone: they were only damage.
2. **Two at once** (`HunterPack`): they mind each other, so the second one may be the answer to the first.
3. **The heart can be lost and won back.** Something comes for it on the way up, and what holds the cable strains it.
4. **A blackout costs a third of what this mine paid** (`StakeRules`). It lies with his pack in the next mine. Never an upgrade.
5. **They are seen**: five frames each, a sign of its own before each one comes, a plate at the edge of the screen for the one
   that works farther up the cable (`HunterBadge`).
6. **From the rest of 0.20.0**: the two jobs that fit anywhere hang less often (39 of 100 slips, was 46), jobs that are nearly
   always done pay a little less. Not changed: the wheel is as rare as before, the bots finish the stone in one of three.
7. **Numbers.** Bots, 32 careers: all won, 39 trips and 21.2 minutes to the heart (0.20.0: 40 and 22.6, so a little shorter,
   which was not the aim), 0.56 blackouts (0.44). The heart was lost at least once in 6 of 32 careers (0). From layer 2 to layer 3
   2.9 minutes in the middle and 6.2 at worst (3.4 and 8.6), the longest time without anything new 2.1 and 5.0 (2.5 and 7.7).
   Every beast was beaten in three ways or more, the crab, the warden and the salamander mostly with the hammer.
   The eel was met in 20 of 32 careers, the others in 30 or more. 865 tests.

## Done: 0.20.0, the board at the winch

1. **Two slips before every trip** ([board.md](board.md); `JobTable`, `JobRules`, `JobPlaces`, `BoardCards`). Eleven kinds of
   jobs, each asks for another way down. What used to be a tale with a prize (smith, star, scholar, old machine) is a slip
   now, three bets are gone: they changed the pay and not the dig.
2. **One dealer** (`TripDealer`) for openings, tales, tools and slips, all of them rows of a table. `FirstDives` and most of `MineTales` are gone.
3. **Slate Landing**, a winch 30 m down, and a common mine that borrows two pieces from the natures in its shale (`CareerGenerator`).
4. **The layers of the code hold** and `layer_test.gd` watches them, see [architecture.md](architecture.md).
5. **The beast of the trap finds its way** round lava, wood and boulders (`HunterRoad`). It used to run on the spot.
6. **Numbers.** Bots, 32 careers: all won, 40 trips and 22.6 minutes to the heart (0.19.0: 46 and 20.5), 0.44 blackouts (0.22).
   From layer 2 to layer 3 it takes 3.4 minutes in the middle and 8.6 at worst (10.9 and 14.7); the aim was 4.5 and 8. The
   longest time without anything new is 2.5 minutes in the middle (2.4) and 7.7 at worst, 1.3 in the first ten. No kind of
   job came twice in a row, every kind was taken at least 33 times in a hundred when it hung there. Bots that choose blindly need
   21.6 minutes, those that take the dearer slip 25.2, those that take none 24.6 (16 careers each). 844 tests.

## Done: 0.19.0, a yard that grows, a kit for testers

An audit of 0.18.0 by somebody who had not worked on it said it plainly: a lot of content, few things to do.
The last new action comes a third of the way into a career, layer 2 is too long, the shop is a queue. So this version is short,
and the next ones are about what the player does (see "Next").

1. **The yard grows** ([gdd.md](gdd.md), "The yard grows"; `Homestead`, `HomePainter`). The winch house starts with holes
   in the roof and is mended with what was earned, those who were met below move in, hunters that were shaken off
   hang as plaques, the weather leaves puddles and a snowman. Coins that are left over build eight things, 17600 in all, none of them of use in the mine.
2. **A playtest kit** ([playtest.md](playtest.md)): a switch in the settings, off by default, writes a log into a file on the
   device and nowhere else; ten questions in English and Slovak, a zip for Windows, a summary of the logs. It
   knows no game, so the next games can take it. Tried with five bots that play badly on purpose (`PoorMiner`).
3. **The lost pack** of the endless mine had no line in the table of words for items. The player never saw that: the pack
   has a banner of its own and the table was not asked. Now the words come from the name of the item, and a
   test goes through the tables that are read with a number (`parallel_tables_test.gd`): no other gap.
4. **Three claims in the docs were not true** and are corrected: the charts come with layer 4 and not with the first heart, the rule of
   the layers is broken in the places named in [architecture.md](architecture.md), both tools lie in layer 2.
5. **Numbers**. Careers of the bots (32): all won, 46 trips and 19.5 minutes (0.18.0: 44 and 18.5), 0.22 blackouts, both tools
   met in all. They build 4 of the 8 things on the way to the heart. That does not empty the purse: 17300 coins at the heart, with the
   8000 it pays (16800), since the last bags are earned after the last visit to a shop. Frames, five rounds in turns with
   0.18.0 at 1600x900, uncapped, with music, on a PC that was 25 to 91 percent busy: mean 4.97 ms (5.37), p95 7.83
   (8.51), worst 17.8 (22.7). Read it only as "not slower". 819 tests.

**Left for later:** easing the places where bad players give up (the bots are there, the measuring is not done), store
texts and pictures (a local branch).

## Done: 0.18.0, calm ground, tools in time, one device from start to end

1. **The two tools come in time.** The runner lies in layer 2 as soon as the cable is worth it, the hammer once a bag went up
   on it. The keeper speaks of a tool until it is found, and after two trips in vain he has it himself. Hoist rooms beside
   the runner and belfries for the hammer are places where it is plainly the best answer. Bots met both in 32 of 32 careers: the runner with 71 percent of the game left (at least 49), the hammer with 63 (at least 35), and used them 12 and 17 times in the middle, never not at all.
2. **The Living Rock** (`LivingGenerator`, `LivingTiles`, `LivingDecor`): muscle, gills, nerves, a comb and old bone, three of
   them in a mine, each with hollows, a wall and, but for two, something in the rock that answers the drill: a sac of air,
   a knot of nerves that lights up the ore, resin that lets the cable slide over its bends.
3. **Money.** Deep ore pays less, the last parts cost more, and a harness for the heart (9000) can be bought at the winch
   or sent down while the heart hangs on the cable. Coins at the heart, with the 8000 it pays: 16800 in the middle (9000 to 29300), 33900 in 0.17.0. The harness is bought in 20 of 32 careers.
4. **Readability** (`MineBeds.Plan.THICK`). Four beds over the Kiln instead of nine, each higher than a screen, with one calm
   border. Walls are dark and almost grey, rock is lighter than the hole in it in every bed: rock to wall in 27 places of three
   mines 1.02 to 2.47, in the middle 1.54 (0.17.0: 0.73 to 1.51, 1.04). Looked at in grey and for two kinds of color
   blindness. A mine of 0.17.0 keeps its thin beds.
5. **The 65 ms after the settings** never came back in a dozen walks, so this is a conclusion and no recording: it was the
   graphics card. In every late frame of the drawing call since then the engine worked for 1 to 2 ms and
   the card for 0 to 1, the rest was waiting for a card that another program held. Proof: with a program that keeps the card
   busy on purpose the same walk has 329 late frames of 160 ms, without it 2 to 5 of 20 to 50 ms at places that change
   from run to run. `FrameWatch` now says both numbers. If so, the game can not fix it.
6. **One device alone** (`career_pad`, `career_touch`, see [testing.md](testing.md)): with a pad alone the heart is up after 17.8 minutes, 10 bags and 21 strikes; with fingers alone at 1600x720 after 17.4 minutes, 8 bags and 20 strikes. No frame over the limit in either.
7. **Frames**: five rounds in turns with 0.17.0, 1600x900, uncapped, with music: mean 3.32 ms (3.29), p95 5.24 (5.44), worst 13.3 (15.1). The step into the next round of the endless mine has one more frame for itself: 24 ms instead of 55.
8. **Careers of the bots** (32 each): all of them won, 44 trips, 18.5 minutes (0.17.0: 45 trips, 19.1 minutes), 0.22 blackouts in each.

### Ten worst things of a film of the first fourteen minutes and a play to the heart

1. A white square flashed at every broken tile. *Fixed: it shrinks in its own color.*
2. Water that ran out of a room came to rest as a hill or a slope. *Fixed: it runs on until it is level.*
3. A cable cut in lava was spliced and cut again three times a second, with a star each time. *Fixed.*
4. With a relic, a repair and the harness on offer the shop was taller than the screen. *Fixed.*
5. The healed rock of the last layer was a wall of pink spirals, the loudest thing in the picture. *Fixed: quiet folds.*
6. On a phone an empty little frame hung under the miner at every winch. *Fixed.*
7. The healed holes make the way back to the heart look dug by nobody: nothing shows an old tunnel.
8. About 8800 coins are still in the purse before the heart is paid: less than half of 0.17.0, but not none.
9. The touch buttons stayed on the picture of the ending, and between the choice of the chart and of the cable the yard
   flashed up for two pictures. *Fixed, both.*
10. The yard is the same picture on every one of forty returns, but for the light and the guests.

## Done: 0.17.0, what the ten worst things of 0.16.0 asked for

1. **Sound.** The click was one voice, the plucked string: it began with a period of raw noise at full loudness and put one
   wrong sample at the start of the second. Every voice now has an attack and an end, tests look at both. The largest
   step in the exported themes fell from 0.25 to 0.055. The themes were muddy, not harsh, and the dark ones too quiet
   under the effects: more open, about 2 dB louder. See [music.md](music.md).
2. **The ground over the Kiln** (`MineBeds`, `BedTable`, `TopsoilGenerator`, `GroundArt`, `SoilTiles`). Six kinds of ground in the
   topsoil, four in the shale, in another order in every mine, bent, broken by a fault, each with its own color, relief, walls,
   plants, dust and sound of the drill. Eight new rooms, sixteen small finds for a shelf in the ledger.
3. **Two new things to do** (`MineRunner`, `MineFork`): the runner sends the bag home alone along the cable, the tuning hammer
   makes the cable ring. Found in layers 3 and 5, sold to who went past them. Bunkers and drums are places made for them.
   The candidates and the comparison are in [gdd.md](gdd.md), "Two tools for the cable".
4. **Endless**: a tale on every trip there too, told in other words for who knows it, tales that wait only down there, the
   pack of the run before lying where he fell, a relic for money at every winch whose price doubles. A new round costs
   20 ms in its worst frame (45).
5. **Balance test** for all three mines. The 45 seconds had only been checked for the first. Ten mines with every cable gave
   120 stays in layers 3 and 4: one was shorter, by 0.7 s. The bounds are now 55 s in the mean of three
   mines, one stay of 36 under 45 s, none under the time the best drill needs straight down.
6. **Frames**, 0.16.0 and 0.17.0 in turns at 1600x900, uncapped, music on, on a PC that others used, Godot held to 8 of
   16 threads: 0.16.0 3.9 ms in the middle, 95 % under 6.2, worst 14.5; 0.17.0 3.7, 6.3 and 15.4. The two cannot be told apart.
7. **Careers of the bots** (32 each): 45.2 trips and 19.1 minutes to the heart (0.16.0: 44.4 and 19.9), 0.31 blackouts
   (0.22), all 32 won, 21.3 of 34 tales met. The runner is sent five times, the hammer struck six times in a career.
   Who buys only what the shop recommends needs 46.3 trips and 18.4 minutes (16 careers). The new things make a career
   no longer: they save trips as much as they ask for.

### Ten worst things of a play from the first launch to the heart

1. The keeper said "Nothing?" to a full bag, and after two steps out of the winch the shop said that the mine was
   empty: a step counted as an empty dive. *Fixed.*
2. He said the same sentence after every lost bet, cut and empty trip. *Fixed: three ways each, never the same twice in a row.*
3. "Bag was full" lay over the price of the runner. *Fixed.*
4. Long hints ran under the dials of the tools. *Fixed: two lines.*
5. The giant mushrooms hung in the air when the floor under them was dug away, and the ledger was taller than the screen.
   *Fixed.*
6. The first three meters under the yard were the same brown in every mine. *Fixed: five colors of earth.*
7. The living rock is rich at its rooms and dull between them: a minute of violet and brown on the way to the heart.
8. The tuning hammer comes so late that the first career strikes it a few times only.
9. The heart is brought up with 16000 coins in the purse: money runs out of use before the end.
10. The bot found the first tool, a person may walk past it: only the keeper points at it.

## Done: 0.16.0, release candidate for 1.0

Music, people one can read, a deep part as full as the top, honest advice in the shop, a mouse that is enough,
and a checklist walked from the first launch to the heart. Before and after at the same moments at 1920x1080,
1280x800 and 1600x720.

1. **Music** (`MineScore`, `MusicBook`, `MineMusic`, `src/music`, see [music.md](music.md)). Nine own themes, rendered by
   code: yard, five layers, danger, heart, ending. One tune (PLUMB) runs through all of them and gets slower, lower and
   stranger with the depth. It plays in about a third of the time, two stretches of thirteen are silent. Measured, never
   heard by a person.
2. **People and creatures** (`FolkRig`, `FolkArt`, `HunterArt`). About a quarter taller, with hats, beards and colors of their
   own and a rim against the rock, the hunters about a third larger and lighter.
3. **Tales** (`TaleTable`): 32, six of them new for the vault and the living rock, up to three things on one trip, and what
   he heard but never went down for is told again.
4. **Advice** (`ShopAdvice`): worth against price, more for what stopped the last trip, a part he can pay today
   before one he has to save for. The card says which of the three it was.
5. **A mouse is enough** (`MouseHand`): left leads, right reels, middle sets a piton, the dials and the prompt can be clicked.
6. **The first launch** opens over the whole screen and asks for language, window and comfort. F11 and Alt+Enter switch. A
   window larger than the screen is made smaller.
7. **Licences** of the engine and its parts under Credits.
8. **Frames**: the choice of cable was the longest frame of the game's own (46 ms), its cards now fill one a frame. The hunters
   are painted by a worker. The field of the magnets goes out in one call. **The mean did not fall**: five rounds in
   turns at 1600x900, uncapped, music on, on a PC that others used (8 to 72 % busy, Godot held to 8 of 16 threads): 0.15.0
   4.2 ms in the middle, 95 % under 7.0, worst 16.4; 0.16.0 4.4, 7.1 and 18.3. The two cannot be told apart.
9. **Careers of the bots** (32 each): 44.4 trips and 19.9 minutes to the heart (0.15.0: 44.1 and 20.3), 23.3 of 32 tales met
   (13.8 of 26), in layers 4 and 5 four and four and a half (1.4 and 1.8). Part of that is a bot that now goes
   to a light it sees. Who buys only what the shop recommends needs 43.6 trips and 19.9 minutes; with the advice of
   0.15.0 it was 69.8 and 27.3 (8 careers).

### Ten things a demanding buyer would put down, worst first

1. No music in a game about loneliness. *Fixed.*
2. People and hunters were dark dolls of a dozen pixels. *Fixed.*
3. The deeper, the emptier: three tales each in layers 4 and 5. *Fixed.*
4. The shop recommended a dear part without saying why. *Fixed.*
5. A small window at the first launch, and a mouse that could not even dig. *Fixed.*
6. The first shop, of all screens, had bars that stuck out of the cards. *Fixed.*
7. After the first hour hardly a new verb: pitons and dynamite, then numbers that grow.
8. The first ten minutes are brown: one rock, one ore, few rooms.
9. The endless mine has no tales, and each new round costs a frame of about 45 ms.
10. Money has no use after a few careers.

Also found on the way and fixed: names in the endless list kept the language of the day they were made in, the first tip
on a pad named the d-pad, no licence texts anywhere, a tale could be marked as told that nobody had heard.

### Next to the games it is compared with

- **Dome Keeper** has a clock everybody understands, the next wave, and two games in one, digging and defending. Plumbline
  has air and cable instead, which are richer to think about and slower to explain. It has no second game beside the digging.
- **SteamWorld Dig 2** gives a new way to move every half hour and rooms made by hand. Plumbline is behind in both; its
  rooms are placed by rules, its movement is the same at the end as at the start. The hanging cable is what the other lacks.
- **Wall World** shows a machine that grows with every purchase. Plumbline answers with the yard, which fills up with
  what was bought, but it is seen for seconds between two trips.

## Done: 0.15.0, every trip has something to tell

Rules, sounds and pictures for the trips after the fifth, a shop that says what to buy, a calmer
picture and lighter frames. Before and after at the same moments at 1920x1080, 1280x800 and 1600x720.

1. **Trips 6 to 25** (`TaleTable`, `MineTales`, `TaleRules`, `MineHunter`, `TaleView`, `HunterView`). 26
   tales in five layers: six people or what they left, five hunters that hear the drill, six moods of the
   ground, six rooms and three bets, see gdd.md, "The trips after that". The keeper speaks before and after
   every trip, in the lower halls through a tube. The save goes to version 12; an old career goes on
   with the tales from its next trip and loses nothing.
2. **The shop** (`ShopCard`, `ShelfBox`, `ShopAdvice`, `TripLog`): five groups with boards of their own, lit when the purse
   pays, dark with a bar of savings when it does not, and one part named with its reason ("air ran low").
3. **A still picture.** Nothing large beats or flickers any more: the lamp only dims with the air, the
   edge of danger stands, a blow colors only the rim, waves of light have a third of the power, the taut
   cable and the heart room no longer blink. Filmed at 30 frames a second in both versions (dig, sale, cut,
   blackout, every layer): moments in which more than a quarter of the picture goes bright and back fell
   from 23 frames to 10 (while waves still had half the power), all of them in the cut of the cable and in
   the wave of light at a new layer.
4. **Overlaps.** Toasts keep off the tool dials, the keys and the bubble of the keeper, the note under a
   gauge takes the place of the words of the row. The keeper leaves room
   for the goal before it is there. The tours look for overlaps themselves now
   (`tools/overlap_check.gd`): none in the parts `look`, `extras`, `career`, `finale`, `moments` and `tales`
   at the sizes and languages they were played in (1280 and 1920 Slovak, 1280 and 1600 English, 1600 Slovak).
5. **Frame times: the peaks, not the mean.** The worst frame of all was the sale at a winch: the
   backend without a store wrote its file, best lists and all, before the picture went on. Every phone has
   that backend. It writes in the background now and the lists are only turned into text when one changed.
   Pieces of rock that lie still are neither moved nor drawn again, a blast hands the halo of
   the ore and the glow of hot rock to the next frame, the yard, the magnets and the hazard signs are hidden where
   nothing of them shows. An ordinary frame costs what it did: 3 percent went to the hunters and the
   people, and as much was won back. No single layer costs more than 0.25 ms, there is no large one left.
6. **As a buyer, from the first launch to the heart.** The ten worst things: (1) after five trips nothing
   new happens and nobody speaks; (2) fifteen cards that look alike; (3) the whole picture beats and
   stutters exactly when the player has to look closely; (4) coming home with the last second of air is
   worth nothing, the most exciting moment has no answer; (5) words lie over instruments; (6) no
   music; (7) layers 4 and 5 have three tales each and four rooms that come back; (8) people and creatures are
   small and dark on a wide screen; (9) the endless mine has no tales at all; (10) a blackout costs
   little once the bag is empty. Dome Keeper lives from its attacks and its wall of upgrades that shows
   what is next, SteamWorld Dig 2 from caves that are each made by hand, Wall World from the moment of the
   dash home. The comparison is from knowledge of the games, they were not played for it. The first five
   are done: a narrow escape is now named with its seconds, and the keeper has heard the gasp.

- Bench at 1600x900, no frame limit, old and new in turns, ten runs each with `--fixed-fps 60`, so frame N
  does the same work in every run, and for every frame its best time: mean 4.20 ms before and 4.26 after,
  p95 6.24 and 6.33, **worst 22.2 and 13.2**. The PC was 65 to 99 percent busy with other work, single
  runs lay between 4.9 and 8.1 ms on both sides. The mean is not better than in 0.14.0.
- 32 bot careers (line, careful): 45.3 trips and 20.3 minutes to the heart (47.8 and 21.5 in 0.14.0), 0.22
  blackouts each (0.19), 32 of 32 won.
- Open: nobody has heard the new sounds, no person has played the tales or been hunted, and no real
  phone has run this version.
- Version 0.15.0.

## Done: 0.14.0, five first trips and the room of the heart

The first version since 0.10.0 that changes rules, only for the first five trips of a new
player. Before and after at the same moments at 1920x1080, 1280x800 and on a phone (1600x720), a new
tour for the first trips (`trips`), and the miner, a bot career, the heart and the endless mine
again after the camera of 0.13.0.

1. **Each of the first five trips brings something new** (`FirstDives`, `FirstView`, `KeeperSays`): a
   map, a heavy chest, a tremor, a man who knocks, a vein that beats. See gdd.md, "The first five
   trips". The save goes to version 11; whoever has dug before is past them and keeps the porter.
2. **The room of the heart** (`HeartRoom`, `HeartRoomArt`). A ribcage, vessels to every wall behind the
   miner, the heart three times as large, lamps and cables of those before; it lights up at the first
   look and dies when the heart is gone.
3. **Ore is the brightest thing again** (`OreGlow`, `RockShader.LOUD`). A halo in its own color from
   the shale down; hot rock, lava, crystals, magnets and sparks are held back.
4. **The yard steps back behind the winch** (`HeadFrame`, `YardPlan.fullness`): goods, people and
   flowers dim and leave the shaft free the more of them there are.
5. **Frame times.** What the frame spent its time on was light and lines computed anew though
   nothing had changed: the light texture of the whole mine, the survey of the ore, the cables at
   rest, the props, the motes. All of them now draw only what moves (`MineLight`, `LooseLine`).
   The shop was built a second time in the middle of a career, when it got more lines (22 ms in one
   frame); its cards now only change their size.
6. **As a buyer, from the first launch to endless.** The ten worst things: (1) the first five trips
   are the same trip; (2) the heart waits in an empty room; (3) lava, magnets and crystals are
   brighter than ore; (4) the miner and the winch drown in the full yard; (5) advice outlives its
   moment: the tip for the way up still stands there when he is up, over the shop hint; (6) no
   music; (7) after the fifth trip
   the keeper has nothing more to say, so the voice of the first trips stops; (8) rooms come back within
   one career and little down there hunts him, SteamWorld Dig 2 builds its caves by hand and Dome
   Keeper lives from its attacks; (9) all fifteen lines of the shop are open after about five trips and
   the cards look alike; (10) the last seconds of air are an edge of the screen and a sound, not a
   scene. The comparison is from knowledge of the two games, they were not played for it. The first five are done.

- Bench, 0.13.0 and 0.14.0 in turns, five runs each at 1600x900 uncapped, while other programs held
  the processor at 56 to 100 %: mean 7.52 before and 4.78 ms after, p95 6.4 to 13.3 before and 4.9
  to 8.0 after, worst frame of a run 13.4 to 30.6 before and 12.4 to 18.2 ms after. An earlier set at
  27 to 96 % gave 6.58 and 4.42. Over both sets the ten runs of 0.14.0 have means of 2.6 to
  6.2 ms and three of them are under 4: the target of 4 ms is not reached for sure on a busy machine.
- First opening of a page, before and after: contracts 19 and 17 ms, ledger 14 and 14, settings 11
  and 12, credits 15 and 12, shop 10 and 8, relics 13 and 12, pause 14 and 16. One run each.
- 32 bot careers (`tools\balance_dives.gd`, line, careful), money, depth in m and seconds a trip:

| Trip | 0.13.0 | 0.14.0 |
|---|---|---|
| 1 | 43, 9.8, 11.4 | 46, 12.6, 15.6 |
| 2 | 47, 12.5, 12.7 | 67, 11.3, 12.6 |
| 3 | 59, 15.3, 16.0 | 45, 14.8, 15.8 |
| 4 | 76, 15.6, 18.1 | 80, 15.1, 16.3 |
| 5 | 83, 16.3, 16.5 | 83, 18.3, 17.1 |
| 6 | 77, 15.2, 12.7 | 89, 17.0, 13.6 |
| To the first heart | 49.8 trips, 22.1 min | 47.8 trips, 21.5 min |

- Open: nobody has heard the new sounds, no person has played the first five trips, and no real
  phone has run this version. Points 6 to 10 of the list above are not touched.
- Version 0.14.0.

## Done: 0.13.0, the yard lives

Views and sounds only again: no rule, number or save changed. Before and after at the same
moments at 1920x1080, 1280x800 and on a phone (1600x720), a new tour for the yard (`yard`), a
bot career, the heart and an endless mine watched to the end.

1. **The yard grows with the player** (`YardPlan`, `YardView`, `YardArt`, `YardTools`,
   `TownArt`). Every line of the shop puts its tool or goods there, the relics fill a glass case in
   their own hall, every heart hangs in the engine house, the post of the depths gets a plate per
   layer, and the town behind the hill grows with the ore sold. What is new rises with dust and a
   hammer. People, a dog, a cat, hens and birds live there (`YardFolk`, `FolkArt`), every trip
   turns the hour from morning to night (`SkyHour`), and there is rain, wind, mist and snow
   (`YardWeather`). The menu shows the yard of the profile it would continue.
2. **The yard is heard** (`YardSound`): birds, crickets with an owl, rain. It fades on the way down.
3. **Nothing covers the miner.** The name of a layer or a room and CABLE CUT hang on a plate at the
   top edge between the dials and the purse, also on a phone.
4. **Achievements are a plate with a medal** that looks for a free place: beside a page, never over
   its words, its lists or its buttons.
5. **The cable is back in the menu**, down the shaft and to the miner who waits at the winch.
6. **Hitches.** The worst frame of a bench run was two: the first blast, whose smoke was painted
   and whose glyphs were drawn the moment they were needed, and the first nameplate, which drew
   its letters at every size it tried. Both are ready behind the black screen now
   (`LettersAhead`), and rows of rock below the screen are painted two chunks a frame. The pages
   of the menu build their rows over several frames.
7. **The picture stands still** (owner). No shake, nudge, zoom or hit-stop on digging, ore,
   landing, reeling, chests or new layers any more, and the dials no longer rattle. A cut, a near
   blast, a quake, a boulder on his head and the heart may ask for one soft swing of at most 5 px
   in half a second, with 20 s of rest after it (`ScreenShake`, `still_camera_test.gd`).
8. **As a buyer, from the first launch to endless.** The ten worst things: (1) his boots make no
   sound, neither walking nor landing; (2) at a blackout the last tip and the shopping goal stay
   over the dying miner, and the card shows a tunnel cut from rectangles; (3) all eight cables
   shout alike though the purse pays for one or two; (4) the lower winch and the finds are flat
   colored boxes; (5) the yard is silent; (6) no music; (7) the first five dives are the same dive;
   (8) "now" and "one level up" of the longer cable look the same; (9) the heart waits in an empty
   room behind vessels that cross the miner; (10) the deep layers are so rich in color that ore is
   no longer the brightest thing. The first five are done (`MinerFeet`, `GameHud.go_dark`,
   `EndPicture`, `CableScreen`, `FindArt`, `YardSound`).

- Bench, 0.12.0 and 0.13.0 in turns, five runs each at 1600x900 uncapped, while other programs
  held the processor at 51 to 85 %: mean 5.10 before and 5.18 ms after, p95 6.4 to 7.1 before and
  6.2 to 7.2 after, worst frame of a run 17.0 to 25.8 before and 14.1 to 15.8 ms after. The mean
  under 4 ms was seen only with less load (3.9 to 4.4 ms at 17 to 57 %) and is not proven for
  this version. First opening of a page, before and after: contracts 31 and 14 ms, ledger 23 and
  11, settings 20 and 11, relics 9 and 16.
- Open: points six to ten; the mean of the bench on a free machine; the new sounds were made and
  measured by numbers and never heard by a person; no real phone.
- Version 0.13.0.

## Done: 0.12.0, the miner, the loose cable and the last hitches

Views only again: no rule, number or save changed. Before and after at the same moments at
1920x1080, 1280x800 and on a phone (1600x720, 1680x720), film strips of every state of the miner
(`miner`), beside SteamWorld Dig 2 and Dome Keeper.

1. **A new miner** (`MinerFrames`, `MinerRig`, `MinerPainter`, `MinerSenses`). Bigger head and
   helmet, scarf, drill and a bag that fills, painted from joints. He draws back before a bite
   and is pushed by it, in every direction; he walks heavier with a full bag, hangs with both
   hands on the line and never over his face, reels, climbs, falls, lands, guards his head under a
   loose boulder, gasps, faints and throws his arms up at a relic. Same tile, same rules.
2. **A cut cable is a cable** (`LooseCable`). Both ends whip, fall over the rock and come to
   rest. When the cable can be tied again the game says so and marks the place.
3. **Phones.** Dials 1.5 times larger, purse and tips 1.25 times, long tips in two lines, toasts
   never over the key hints in the footer of a page.
4. **Hitches, measured without a camera** (`--no-shots`). Real: the winch house was built anew at
   every visit (23 to 52 ms), now once behind the black screen; the save after a sale shared the
   frame with the sale (12 to 16 ms), now it has the next one. Not the game: the frames after a
   saved picture, and mines staged by the tool. Left: a page of the menu takes 20 to 30 ms the
   first time it is opened.
5. **As a buyer, from the first launch to endless.** The ten worst things: the shop stuttered at
   every visit; "climb out" was the advice for a cable that could be tied; a sale was only a
   number; the light of a chest hid the miner; water was a flat blue box; no hero on the first
   screen; achievements are a bare line of text; the yard never changes with the player's wealth;
   the name of a layer covers the first seconds in it; nothing but the shop to do at the top. The
   first six are done: ore flies into the cart and comes back as coins (`SaleShow`), he stands
   before the light, the water has a skin, depth and light (`MineWater`), and he waits at the winch
   behind the menu.
6. **The icon** is the new miner, on the exe and the window too (`application/modify_resources`,
   guarded by `app_icon_test.gd`).

- Bench (1600x900, 900 frames, four runs each in turns), 0.11.0 / 0.12.0: average 3.51 / 3.74 ms,
  p95 4.49 / 4.72 ms, worst frame 23.0 / 24.1 ms. With many other games running on the same PC:
  5.22 / 5.80 ms.
- Open: the four last points of the list; no sound was judged by ear; no real phone.
- Version 0.12.0.

## Done: 0.11.0, instruments, moments and the shop window

Views only again: no rule, number or save changed. Before and after shots at the same moments
(`look`, and the new `moments`) at 1920x1080, 1280x800 and a phone (1600x720, 1680x720), also in
Slovak and with simple effects, beside Dome Keeper, SteamWorld Dig 2 and Spelunky 2.

1. **The HUD is brass and enamel** (`HudDial`, `DepthCounter`). Air is a clock with a white hand
   for the way home, the cable a drum that empties, the bag fills with ore behind glass, heat is a
   flame, depth rolls on drums. Low air and a hot cable make their dial grow, turn red, ring and
   shake, and red arcs beat around the miner. The notes of the first dive come one at a time under
   their own dial, 2.2 s each, and never over a banner.
2. **Layer 5 lives without shouting.** Wine colored flesh, bone colored rock and dark blue green
   tunnels; the blood runs in thin vessels with the beat. Coal and hard rock lost their square
   seams.
3. **The shop shows what a part does.** Larger cards while there is little for sale, and two moving
   pictures of the selected part, now and one level up (`PartDemo`). Contracts show their cable;
   contracts, ledger and credits lie on the table of the winch house.
4. **Moments** (`MineMoments`): the yard opens up at the first arrival and the instruments come on
   one by one; every new layer sends a wave of light through the rock; a chest opens with rays; a
   cut cable whips away and its end dangles from the harness; short of air he pants and the camera
   closes in; at a blackout the lamp flares twice and dies, instruments and messages go dark
   first; the heart tears from its vessels; after the ride the meadow blooms.
5. **The frame of 55 ms before the cable screen** was three jobs in the one frame that handled the
   press on a chart: the new mine and its view (7 ms), the cable screen with twelve wrapped
   texts (10 ms) and its first layout. Now one job a frame (`Game.do_later`). The slowest frame of
   the `look` and `moments` tours fell from 57 to 85 ms to 25 to 36 ms; the longer tours still
   show single frames of 40 to 48 ms where they save a picture.

- Bench (900 frames, three runs each in turns), 0.10.0 / 0.11.0: average 2.93 / 3.25 ms, p95
  3.57 / 3.97 ms, worst frame 19.0 / 21.5 ms.
- Open: a dial is small on a phone; the sounds of the moments were made by numbers and never heard
  by a person; the last seconds of air on a phone were never seen on a real screen.
- Version 0.11.0.

## Done: 0.10.0, the look of a top game

Views only: no rule, number or save changed. Compared with Dome Keeper, SteamWorld Dig 2, Wall
World and Spelunky 2, and with our own shots of 0.9.7 at the same moments (`tools\autoplay.cmd WxH
look`) at 1920x1080, 1280x800 and 1600x720.

1. **Every layer reads in one glance.** Plain rock is calm inside and detailed at its edge, the
   tunnels are dark and cool with two depths of caves behind them, ore and danger keep the strong
   colors. Veins have grown borders instead of squares, boulders are faceted pixel stones, lava
   flows and heaves, the miner has a light edge.
2. **Digging has weight.** Pieces of the very tile fly, bounce and lie on the floor; sparks on
   hard rock, dust in the beam, a press of the body on landing, a cable that hums when the winch
   pulls, a headlamp that fails with the air. All of it follows reduced motion, screen shake and
   fewer flashes.
3. **The menus are the mine.** A hanging board over the yard in the evening, the workshop with
   the drum and the parts you own, paper charts on a table, iron plates and planks, one enamel
   button for the main action, cage doors between scenes, a picture over the results.
4. **Every relic, cable and part has its own picture** (`Emblem`).
5. **Simple effects** in the settings, for weak machines and phones: no debris or dust clouds,
   a plain back wall, fewer motes.

- Bench at 1600x900 (900 frames, four runs each, in turns, on a busy PC), 0.9.7 / 0.10.0 / simple
  effects: average 3.58 / 3.66 / 3.23 ms, p95 5.34 / 4.92 / 4.52 ms.
- A long best list hides the picture of the results, and its two buttons share one line.
- Open: hard rock and coal still have square seams; layer 5 is loud red on red; the panels of the
  HUD are plain dark glass beside the wood and iron of the menus. Not seen on a real phone yet.
- Version 0.10.0.

## Done: 0.9.7, pages for a phone and the demo's way to the store

The two things 0.9.6 left open. Before and after shots of the same tours at a phone (1600x720,
cut corners 90 / 90 / 40) and a longer phone (1680x720, the shape of 2520x1080, corners 100 /
100 / 40), all looked at; the before shots of the longer phone came from a checkout of 0.9.6.
1920x1080 and 1280x800 were compared pixel by pixel with the 0.9.6 shots: every page, overlay
and last screen is the same (0.0 percent changed); only the live mine behind the menu, the
ending's animation and the local best lists differ.

1. **Pages on a phone are drawn larger** (`PhonePage`). A page fills the safe area and is laid
   out at its size divided by a zoom of up to 1.4: the smallest text (24) becomes about 34 px
   on a phone 1080 px high, about 13 sp; every button is at least 88 units before the zoom,
   about 48 dp. The zoom only shrinks as far as the page needs to fit, so nothing runs off the
   screen any more: the endless last screen at 1600x720 cut its "Main menu" button off before.
2. **Lists take the height, back moves up.** Contracts, ledger and credits fill the phone; the
   list takes the height that is left and shows a cut row, so it is plain that it scrolls, the
   back button stands beside the title. Contract cards share the width two by two. The page
   scrolls the focused row into sight itself: the follow of a `ScrollContainer` scrolls by the
   wrong amount on a zoomed page (a probe at zoom 2 scrolled 623 instead of about 280). The
   follow stays switched on all the same: without it keys and pads skip every row out of sight
   and the lower half of the settings could not be reached (a test walks all rows).
3. **Cable and chart cards on a phone** hold the picture, the name and the price (cable) or the
   map, the six bars and "no heart yet" (chart). What the chosen card does, or its nature and
   order, stands under the row with one big "Take it" / "Dig here". A tap chooses a card, a
   second tap or the button takes it; keys and pads choose by moving the focus as before.
4. **Last screens on a phone** put the best list and the buttons beside the texts, so the win,
   endless, daily and weekly screens are drawn larger and never leave the screen.
5. Settings, pause, the shop, the question, the relic choice and the first launch use the same
   page, drawn at up to 1.4 where they were at 1.0. The shop has five cards a row; with all 15
   on offer they are wider, so no change ("-27% > -50%") is cut, and a test reads every level.
   The arrows of a settings row are twice as wide as before.
6. **The main menu of a phone** has its buttons two by two under "Descend", 88 units high
   before the zoom instead of 58, with the title over them; before it was the desktop column,
   drawn small, and in the demo its badge was cut off by the top of the screen.
7. **The demo's menu leads to the store.** "Wishlist the full game" stands under "Descend",
   only in a demo build, with the rule of the demo's last screen: it opens the store page once
   `GameConfig.STEAM_APP_ID` is the game's own id; on 480 a toast says the page is not there
   yet. It takes the place of the weekly dig, which a demo cannot play: one more locked button
   ran the column into the hints at 1920x1080. The demo's hints stand on the right.

- The charts tours at 1280x800 and on the phone, cut last round, ran to the end: 26 and 27 shots,
  no hitch; average frame, slowest frame, slowest scene change 4.95 / 36.6 / 20 ms (1280x800)
  and 5.13 / 41.6 / 22 ms (phone).
- Tours after (average, slowest, slowest scene change in ms): phone extras 4.16 / 32.5 / 16,
  start 4.17 / 25.6 / 17, finale 4.21 / 19.7 / 22, modes 4.21 / 31.6 / 24, career 4.60 / 37.0 /
  15; longer phone extras 4.19 / 24.5 / 15 (4.37 / 22.4 / 13 before), start 4.17 / 22.7 / 16
  (4.17 / 22.1 / 16), finale 4.19 / 19.8 / 17 (4.19 / 20.9 / 20), modes 4.17 / 29.0 / 20 (4.20 /
  27.7 / 23). No hitch in any.
- Bench at 1920x1080 (900 frames, three runs each, in turns), 0.9.6 / 0.9.7: average 2.70, 2.73,
  2.83 / 2.70, 2.43, 2.92 ms (mean 2.76 / 2.68), p95 3.49, 3.58, 3.89 / 3.53, 3.40, 4.16 ms; no
  frame over 16.7 ms.
- Version 0.9.7.

## Done: 0.9.6, the ending, the charts and the pages around the game

A fresh look at the parts no round had looked at yet: the heart, the ride up and the last
screens, the shifts and starts, the charts, contracts, the ledger and the achievements, settings
and pause, the end of the demo, ultrawide (2560x1080) and the phone. Before and after shots of the
same tours (`finale`, `modes`, `charts`, `extras`, `start`) at 1920x1080, 1280x800 and a phone
(1600x720 with cut corners), `finale` and `extras` also at 2560x1080, all looked at; the before
shots came from a separate checkout of 0.9.5. The ten worst things found, in order:

1. **Chart cards ran into each other.** "Dig here - no heart from here yet" was one line wider
   than the card, so every card grew past its frame: the bars and the text of one card lay on the
   next, worst in Slovak. "No heart from such a mine yet" now wraps beside "Dig here", and a test
   keeps the words of every card inside it for all natures and orders in both languages.
2. **Achievements popped up over the ending.** "Achievement: First coin" stood over the ride up
   with the heart. The ride is now a place no toast may lie on, so they wait for the last screen;
   the big words of the HUD (their dark band) and the tip line are such places too.
3. **The demo's wishlist button opened nothing** and said "Search for Plumbline in your store".
   It now opens the store page of the full game, but only once `GameConfig.STEAM_APP_ID` is the
   game's own id (`GameConfig.has_store_page`); on 480, or without a platform, a toast says the
   page is not there yet. Spacewar's page is never opened.
4. **The menu title showed through every page.** "LEDGER", "CREDITS", "CONTRACTS" and the
   settings stood on a ghost of the big "PLUMBLINE" behind them. The menu steps out while a page
   that fills the screen is open and comes back when it closes.
5. **Rising words lay on the HUD.** "+3 m" of a root line, said at a bend off screen, was moved
   onto the screen and landed on the depth or the order panel. A rising word now moves off every
   HUD panel toward the middle (`MineFx.off_panels`).
6. **The attempt just made was missing from the best lists.** The endless and weekly last screens
   showed the top three and promised this attempt under them, but read only five rows: with a tie
   the new row was far down and not shown, and ties were shuffled at every save. Ties now keep the
   older row first, as on Steam, and the last screen reads the whole local list.
7. **The shift and start buttons did not look like choices.** Two flat lines of text; nothing
   said that a press steps on. Each now shows where it stands ("2 / 9") and "Change".
8. Not fixed: on a phone the pages (cable cards, contracts, ledger, last screens) keep the desktop
   layout and their text is small; the HUD and the settings rows were made for fingers, the pages
   were not.
9. Not fixed: a demo player back in the menu has no way to the store; only the wall offers it.
10. Looked at and left: the heart chamber, the ride up and the surface at dawn read well at every
    size; ultrawide fills the width with the mine and keeps every page centred; pause, settings,
    credits and the first launch had nothing worse than the above.

- Tours before and after (average frame, slowest frame, slowest scene change, in ms): finale at
  1920x1080 4.38 / 24.7 / 22 and 4.38 / 29.2 / 19, at 1280x800 4.48 / 23.6 / 23 and 4.38 /
  26.5 / 22, phone 4.61 / 34.9 / 24 and 4.33 / 23.2 / 16; extras at 1920x1080 4.44 / 21.9 / 18
  and 4.39 / 19.9 / 17; charts at 1920x1080 5.11 / 39.1 / 23 with 449 frames over one refresh
  and 4.85 / 30.8 / 23 with 116 (the charts tours at 1280x800 and on the phone were cut after the
  chart and cable screens);
  2560x1080 finale 4.36 / 20.8 / 26 and 4.22 / 34.5 / 19, extras 4.53 / 35.5 / 24 and 4.45 /
  24.2 / 18. No hitch in any. Other Godot processes shared the machine during both runs.
- Bench at 1920x1080 (900 frames), 0.9.5 / 0.9.6 on the same machine the same day: average
  3.44 and 2.87 / 2.77 and 2.81 ms, p95 4.97 and 4.10 / 3.62 and 3.81 ms, one frame of 17.4 ms
  in the first 0.9.5 run, none over 16.7 ms after.
- Version 0.9.6.

## Done: 0.9.5, gauges that say what they count, quieter warnings, grinding bends

The weak points left by the 0.9.4 look, then the whole first half hour in Slovak played again
(`--minutes=30`): the tour bot opened a second mine, chose a cable, and in 32 dives of
the second mine brought the heart up; the tour now ends on that screen instead of pressing
keys at it forever. Before and after shots of the same
tours at 1920x1080, 1280x800 and a phone (1600x720 with cut corners), all looked at; the
before shots came from a separate checkout of 0.9.4.

1. **Gauges with words.** Every gauge has a small word over its bar in the color of the bar
   (Air, Cable left, Bag, Cable heat, Fraying or Bends; Stretched for a spring line past its
   length, Strain while the heart hangs on it) and a unit after its number (`HudGauges.row`).
   The word sits above the bar, so the panel is no wider; it is about 20 px taller per row.
   "15 m" under "Zostáva lana" no longer reads as a second depth.
2. **The first look explains them.** A few metres into the first dive a note under the
   gauges says, once, what each one counts: seconds of air and the white mark as the price of
   the way up, metres still on the drum "not the depth", ore in the bag and how much fits. It
   stays 9 s, is a blocker like every panel (the camera keeps the miner out from under it) and
   is kept in the profile as a seen hint, so older saves see it once too.
3. **Pulse rings no longer show through the HUD.** A pulse stone whose rings would lie under a
   panel only glows faintly; the streaks that pull the miner are still drawn
   (`VaultView.under_panel`, `MineView.covered`).
4. **Warnings in words are smaller than numbers.** "The gland swells" was 60 px tall over the
   busiest rock of the game; a said word is now drawn at 20 instead of 34 (35 px at
   1920x1080), numbers like "+240" keep their size (`MineFx.WORDS_SIZE`).
5. **The bends grind.** A new loop in `MineSounds` (`grind`) plays while the winch pulls over
   bends that count, 2.5 dB louder for each up to five, as loud as the motor at five, pitched
   with the winch speed. Not listened to; its wave was measured instead (and is tested): 0.5 s
   holding 9 catches (18 a second, every third one harder), each a short rise and a long fall
   to silence, rough noise through two low passes plus a falling creak at 310 Hz. Peak 0.74,
   RMS 0.12, about 1020 zero crossings a second (a dull scrape at about 500 Hz; the gas hiss
   is above 5000), first and last sample 0, so it loops without a click.
6. **Found in the 30 minute tour: a price off its card.** Late in the shop "18 m/s > 23 m/s
   5000" pushed the price of the winch motor past the edge of its card ("500("). A change now
   says its unit once ("18 > 23 m/s", `ShopScreen.change_text`) and is cut with an ellipsis
   before the price would be; a test fills the shop one level below the top and checks every
   price lies on its card.
7. Read and left as they are: the blackout card's "next goal" (the map for 150) differs from
   the goal panel a moment before (the sheath for 900) because the bag that paid for the sheath
   fell with the miner; both follow `GoalRules`.

- Tours before and after (average frame, slowest frame, slowest scene change, in ms): first
  minutes in Slovak at 1920x1080 4.20 / 32.6 / 16 and 4.27 / 37.9 / 22, at 1280x800 4.19 /
  26.2 / 14 and 4.23 / 28.3 / 17, phone 4.25 / 27.0 / 13 and 4.22 / 27.0 / 16; Vault 4.56 /
  34.0 / 22 and 4.28 / 16.2 / 17; deep 4.96 / 30.6 / 26 and 4.42 / 21.4 / 19. No hitch in any.
  The 30 minute tour: 4.79 / 36.4 / 19. The `walls` part (the miner never under a panel, the
  new note included) passes at 1920x1080, 1280x800 and on the phone.
- Bench at 1920x1080 (900 frames), 0.9.4 / 0.9.5 on the same machine the same day: average
  2.99 / 2.98 and 2.91 ms, p95 4.23 / 4.22 and 4.25 ms, no frame over 16.7 ms.
- Version 0.9.5.

## Done: 0.9.4, a fresh look at the first half hour and the deep layers

The first minutes in Slovak, a late dive through the Vault and the Living Rock and the
ultrawide shots, looked at like a new player. Before and after shots of the same tours at
1920x1080, 1280x800, a phone (1600x720 with cut corners) and 2560x1080, all looked at. The ten
worst things found, in order:

1. **Rising words stood on each other.** Two words moved under the same banner were drawn in
   one place ("Ruda +10" over "prepadla" read "Ruda+10adla"). Every rising word now finds a
   free place under the ones drawn before it, or above them when the screen ends
   (`MineFx.stacked`).
2. **Cracks looked like spiders.** A hit tile showed a dark star of seven legs from its
   middle; in the first minutes they sat at every tunnel like insects. A crack now runs in from
   the edge of the tile and forks as the damage grows.
3. **The bend rule had no picture.** Every bend slows the winch, but a bend was a dot of one
   pixel and nothing tied it to the slow winch. The bends under the last piton, the ones that
   count, are now warm knuckles that grind while the winch pulls; bends above a piton stay
   small. The tip says "every marked bend".
4. **The change of scene after a last screen** went to 35 to 43 ms. The first choice and the
   reopened chest were deferred calls that ran in the same frame as the new scene, and both
   mine shaders were parsed again for every scene. `Game` now opens them one per frame after
   the HUD is shown (`Game._later`), and the shaders are made once a launch. Worst scene
   change of each tour, before and after: first minutes in Slovak 38 to 20 ms at 1920x1080,
   19 to 18 ms at 1280x800, 35 to 19 ms on the phone; deep 27 to 20 ms; Vault 43 to 23 ms;
   2560x1080 deep 18 ms. A deferred call after a scene change is noted as "deferred".
5. **Goal lines.** The Slovak last screen said "Ďalší cieľ: Ďalej šetri na ..." (next twice);
   the goal panel said "Sell the bag for" / "Predaj vak a máš na", which reads as selling the
   bag. Now "Šetri na ..." and "Sell the ore to buy" / "Predaj rudu a kúpiš".
6. **The Living Rock was louder than the miner.** The stripes of sinew had hard grooves and
   shine on every tile; they are softer, so tunnels and the miner stand out.
7. **Ultrawide menu.** At 2560x1080 the side walls of the mine behind the menu stood at the
   screen edges like bars; the menu mine now comes closer on wide screens. The game itself
   already filled 2560x1080 well.
8. Not fixed then (0.9.5 did): the gauges had pictures, no words. "20 m" of cable beside
   "0 m" of depth could read as a second depth to a newcomer.
9. Not fixed then (0.9.5 did): pulse rings of the Vault showed through the HUD panels, and
   the hazard words of the Living Rock ("The gland swells") were large over busy rock.
10. Not judged: sound. A scripted tour cannot listen; the grinding bends had no sound of
    their own (0.9.5 added one), and there is still no music.

- Bench at 1920x1080 (900 frames, two runs): average 3.02 and 3.14 ms (3.49 and 3.65 before),
  p95 4.2 and 4.5 ms; one frame of 16.9 ms in one run while other Godot processes ran.
- The first-minutes tour takes `--minutes=N` to play longer than ten minutes.
- Version 0.9.4.

## Done: 0.9.3, toasts out of the way, scene changes in three frames, shop, pause and town

Before and after shots of the same scenes at 1920x1080, 1280x800 and a phone (1600x720 with
cut corners), all looked at.

- **Toasts never cover a panel.** They come one after another (never the same twice) and
  stand at the top, else at the bottom, else beside the open panel; with no room they wait
  (`Toast.spot`). The achievement toast lay over the head of the phone's last screen.
- **A change of scene is spread over three hidden frames** (`SceneRouter._swap`): build the new
  scene, free the old one, start the new one; the HUD is laid out a frame later and the touch
  controls after it. Slowest scene change per tour, before and after: first minutes Slovak 41
  to 20 ms (1920x1080) and 29 ms (1280x800, 40 in one run), start 31 to 28, quick 20 to 19,
  finale 26 to 28, the rest 21 to 29. The slowest frame outside a change is now named in the
  tour report: a 39 ms draw while a screenshot was taken.
- **Shop.** Every card has a picture of its upgrade (`HudIcon.UPGRADES`, 9 new pictures),
  a level bar with "3 / 5", the change and the price on one line; what the purse cannot pay
  is dimmed. The detail line shows the picture too.
- **Pause menu.** Two columns: the buttons, and beside them this mine (cable, shift, relics)
  and the controls of the device in hand.
- **Surface.** A mining town behind the yard: rows of houses with lit windows, a chapel, water
  towers and a stack, with parallax and a dawn tint; birds over the hills.
- **Pad only.** A new tour part `pad` plays the menu, two whole dives, the shop (d-pad over the
  cards, buying with A) and the pause menu with a pad alone and checks that every hint names a
  pad button. The three moves show as one key, `LS`, instead of three d-pad keys.
- Version 0.9.3.

## Done: 0.9.2, depth in the picture and a goal on every last screen

Looked at like a Steam buyer and a new player, before and after shots of the same scenes at
1920x1080, 1280x800 and a phone (1600x720 with cut corners).

- **The mine has depth.** The rock behind the tunnels is one layer under the tile chunks that
  moves at 0.88 of the camera (`BackWall`), darker and greyer than any rock in front: in the
  shale and the living rock a dug tunnel used to look almost like solid rock.
- **Every layer hangs its own things on that wall** (`BackDecor`, 18 pictures): props and
  lanterns near the surface, fossils and drips in the shale, glowing cracks and charred props
  in the Ember Hall, lava veins, glassy drips and broken columns in the Kiln, iron plates, blue
  runes and standing filings in the Vault, veins, pores and tendrils in the living rock. Props
  only stand between floor and ceiling, roots and lanterns only hang from rock.
- **Air you can see** (`MineMotes`): lamp-lit dust near the surface and in the shale, embers
  rising in the hot layers, sparks drifting along the field in the Vault, spores in the living
  rock, in two depths. Fewer and slower with reduced motion.
- **Rock reads as shapes, not squares.** Outer corners of rock are worn round and two kinds of
  rock meet at a thin joint, so a vein or a stone block has an outline.
- **Ore flies into the bag.** Gems jump out of the broken tile and home in on the miner's bag,
  more on a streak. The drill kicks the body back on every bite; a blow throws the miner back
  with stars round the helmet.
- **First minutes (English and Slovak).** The goal panel said "Enough for" while the purse was
  short and only the bag would pay: it now says to sell first. The shop opens on the card the
  goal panel names (it opened on the cheapest one) and says how many coins are missing. The
  relic chest no longer offers "both for 1500" to a player with 36 coins; it shows up once the
  purse can pay. "Lasts until this mine is finished" became "Yours until you leave this mine".
- **A next goal on every last screen** (`NextGoal`): before the first heart what the goal panel
  says; after it a shift still closed, then the owned cable with the weakest seal, then the
  endless depth. Contracts name the next open one; daily and weekly say when they come again.
  Best lists on the last screen show the top three and this attempt, so the goal still fits.
- **Scene changes.** A new mine paints at most 10 chunks a frame, nearest first, behind the
  black screen. Slowest scene change per tour, before and after: quick 29 to 20 ms, poses 28
  to 21, finale 32 to 26, first minutes English 42 to 24 and Slovak 28 to 41, vault 32 to 31,
  extras 34 to 33. The worst cases are the first frame after a last screen ("to draw"), and
  the numbers move by 10 ms between runs while other Godot processes share the machine.
- **Bench** (1920x1080, 900 frames under blasts): average 2.99 to 3.37 ms, p95 3.94 to 4.57,
  worst 12.3 to 12.1, no frame over 16.7 ms. The back wall and the motes cost 0.4 ms a frame.
- Version 0.9.2.

## Done: 0.9.1, feel and the knife

- **Digging has weight.** Every bite of the drill leaves a short bright mark on the face of the
  rock, and a tile that breaks swells, flashes and sends out a ring (`MineFx.pop`, dimmed by
  fewer flashes).
- **The blackout is a moment.** The lamp goes out: darkness closes in on the miner in 0.9 s,
  before the end card comes (`GameMood`, `lamp_out`).
- **Banners read on any rock.** The band behind the big words is darker, the words have a
  dark rim and the banner folds shut instead of fading, so it never looks as if it lay behind
  the cable. A word that rises while a banner is up stands under it, never across it.
- **Rising words stay on the screen.** A warning said at the top or side of the view comes down
  into the safe part of the screen (`MineFx.on_screen`), also on phones with cut corners.
- **Splicing knife, a reason on every cable.** Every piton in the cable holds 1 m of
  spliced-in spare cable, and a knot costs 1.5 m instead of 2. Pinning well now also means more
  cable, on any cable (bot worth +1 before, +11 now, 42 mines; the bot knots only while 30
  percent of its cable is left).

## Done: 0.9.0, release candidate

A release-readiness audit for a Steam buyer at 12.99 to 14.99 USD. No new layers or cables; the
content table of the roadmap was already complete.

- **Length, measured and estimated.** Bots reach the heart from no gear in 20 to 27 minutes (the
  matrix below). A first-time player reads tips, dies, shops slowly and learns six cable rules,
  so we count 2.5 to 4 times the bot: **the first heart after about 1 to 2 hours.** After it, the
  game is a choice of mine, cable and shift: careers of three layers (bot median 10 minutes,
  person 25 to 40), eight shifts to open, six cables, 30 contracts of 5 to 15 minutes each, the
  endless depth and the seeded digs. Opening shift 8 takes **5 to 8 hours**, the ledger and the
  achievements **15 to 20**. That is in the range of comparable games at this price, so the
  first ending was not stretched: no price went up and no layer got longer.
- **Depth after the ending: the ledger.** The hardest shift each cable brought a heart up on is
  a seal (6 cables by 9 shifts); a new seal is named on the last screen, each owned cable card
  shows its seal, and charts of a nature no heart came out of yet say so. A harder shift now
  matters per cable, which gives the shifts a reason beyond better pay.
- **31 achievements** (`AchievementTable`, `AchievementRules`), earned and kept on the device,
  listed in the ledger with a toast when earned. Steam writes stay off on app id 480; with an
  own id `FeatKeeper` sends every earned one, also old ones. A save from before earns what it
  already did at the first look.
- **The weak relics.** Each now pays on every dive and is about the cable (42 mines from the
  Ember Hall with and without it, bot worth before / now): Splicing knife knots a piton from 2 m
  of cable when none is left (-2 / +1; the bot uses it only on brittle cables, people who get
  cut get more from the old half), Drag hook takes the ore right and left of every broken tile
  out of the rock, so a plumb shaft reaps three columns (-2 / +20), Ore trolley makes the winch
  feel 40 percent of the load (-1 / +12).
- **Root line at shift 0.** The careless bot was faster because the careful one stalled in the
  Kiln: a root line that heated 1.7 times as fast as a plain one could not be pulled out of the
  seams in time over its roots, and the careful bot turned back again and again at 62 percent
  heat. It now heats 1.35 times as fast (32 careers per style): careful 20.0, careless 20.3
  minutes, with 0.09 and 0.47 blackouts per career (before: 21.9 and 20.0). The bot also counts the roots the winch
  will tear on the way home.
- **Release basics.**
  - Gamepad and Steam Deck: every screen has a first focus and closes with B; the new ledger and
    credits too. Button names follow the pad (A B X Y on the Deck and Xbox pads, shapes on
    PlayStation, swapped letters on Nintendo) and every hint changes with the device.
  - Rebinding: keys and pad buttons apart, a pad button no longer drops the stick, and a key
    taken from another action hands that action the old key.
  - Accessibility: text and interface size, screen shake, reduced motion, **fewer flashes** (new),
    a color-safe palette that now also draws a **sign over every hazard** (new). The music slider
    is gone while there is no music.
  - First launch: language, size and the comfort options, once, all changeable later.
  - Credits screen with the licenses (Godot, the two OFL fonts, GodotSteam).
  - Saves: a running descent is written every 32 seconds and when the game is closed or put to
    sleep; damaged, old and newer files were already handled and are tested again. Save
    version 10.
  - English and Slovak complete (a test checks every key in both).
- Version 0.9.0.

Minutes to the heart from no gear at shift 0, 16 careers per cell, careful / careless,
with blackouts per career:

| | Line | Spring | Chain | Hemp | Root | Glass |
| --- | --- | --- | --- | --- | --- | --- |
| Minutes | 22.0 / 23.8 | 23.4 / 23.6 | 24.4 / 27.3 | 22.7 / 25.4 | 19.8 / 19.9 | 20.9 / 23.9 |
| Blackouts | 0.31 / 0.63 | 0.44 / 0.69 | 0.25 / 0.31 | 0.38 / 0.63 | 0.00 / 0.38 | 0.06 / 0.69 |

All 192 careers won. Careful play is now as fast or faster in every cell, with fewer blackouts.

## Done: 0.5.1, balance and polish

No new content. Every number below is from bots (`tools\balance.cmd matrix 16`, `again 12`,
`relics 42`).

- Money stays a question until the heart. Late ore is worth less (gold seams of layers 4 and 5
  from 330 to 1200 down to 175 to 320), and late money has places to go that are choices, not
  prices: a chest gives both relics for 1500 (doubling in the same mine), the shop mends a cable
  shortened by cuts for 250 per metre, other charts cost 1000 and double until the next descent.
  Purse of a profile at the Shale Deeps, Kiln, Vault, Living Rock and the end (12 profiles):

  | | L2 | L3 | L4 | L5 | End | Spent |
  | --- | --- | --- | --- | --- | --- | --- |
  | Career 1 before | 61 | 391 | 1200 | 5383 | 77274 | 57961 |
  | Career 1 now | 83 | 202 | 1000 | 1457 | 17105 | 47720 |
  | Career 6 end before | | | | | 937517 | 1900 |
  | Career 6 end now | | | | | 213281 | 24766 |

- Minutes to the heart from no gear, 16 careers per cell, careful / careless, with blackouts per
  career:

  | Shift | Line | Spring | Chain | Hemp | Root | Glass |
  | --- | --- | --- | --- | --- | --- | --- |
  | 0 | 21.2 / 23.2 | 22.8 / 24.8 | 25.5 / 30.3 | 22.8 / 27.8 | 21.9 / 20.0 | 22.3 / 25.0 |
  | 0 blackouts | 0.25 / 0.44 | 0.25 / 0.63 | 0.31 / 0.38 | 0.06 / 0.63 | 0.00 / 0.25 | 0.06 / 0.63 |
  | 4 | 20.6 / 24.6 | 23.8 / 25.9 | 24.4 / 28.0 | 22.7 / 27.2 | 19.2 / 20.8 | 22.3 / 25.9 |
  | 4 blackouts | 0.25 / 1.19 | 0.56 / 1.63 | 0.75 / 1.13 | 0.44 / 2.13 | 0.25 / 0.75 | 0.56 / 0.81 |
  | 8 | 22.9 / 26.1 | 24.4 / 31.4 | 25.4 / 32.7 | 23.3 / 30.1 | 21.5 / 22.8 | 22.2 / 26.9 |
  | 8 blackouts | 0.13 / 0.56 | 0.13 / 1.63 | 0.31 / 1.69 | 0.13 / 1.56 | 0.13 / 0.81 | 0.19 / 0.50 |

  All 576 careers won. Careful play is faster with fewer blackouts in every cell but one: on the
  root line at shift 0 the careless bot is two minutes faster, with four times the blackouts.
- Relics: the bot now uses pitons, dynamite, full bags and the trolley, so every relic was
  measured (42 mines from the Ember Hall, with and without it, base wins 50 percent). The
  strongest are Lodestone (+21), Hungry bit (+19) and Long fuse (+18); Counterweight went from 100
  percent of mines won to 64. Worm gear (+37), Knotted string (+26) and Pulley, Drag hook,
  Splicing knife, Shear pin, Last inch, Geode heart, Ore trolley were retuned. The weakest for the
  bot are Splicing knife (-2), Drag hook (-2) and Ore trolley (-1): they pay off in mishaps the
  bot rarely has. `MineBot.RELIC_TASTE` is set from these numbers and `RelicTaste` adds what the
  kit, the cable and the mine make of each.
- The bot timeouts were the bot, not a rule: on a chain the next step needed more cable than was
  left and the bot kept trying instead of reeling; and it turned back on the doorstep of a hall.
- Chart cards: six bars with icons for the same six things on every card, the map beside them.
- Scene changes: the mine is dug while the screen fades and the lights come row by row. The
  slowest change went from 75 to about 30 ms; the phone tour had one 53 ms frame, now none.
- Save version 9.

## Done: 0.5.0, reasons to play again

- Measured first: after the first win a bot took the lift to the last hall, five minutes, no choice
  left. Now three charts lie on the table after a win, three layers are played, and a chart has one
  of seven natures that let the cable rule of one layer into the others, and an order.
- Six profiles, five careers each, careful bot, a new cable and shift every time
  (`tools\balance.cmd again 6`):

  | | Career 1 | Careers 2 to 5 |
  | --- | --- | --- |
  | Minutes | 19 to 35 | 5 to 24, median 10 |
  | Layers played | 5 | 3 |
  | Relics taken | 8 to 19 | 2 to 14, median 6 |
  | Orders filled | none yet | one per career |
  | Bends on the cable | 4.6 to 6.2 | 6.1 to 9.7 |

- Root line and glass line, ten relics that orders open, nine rooms, nests of grubs, twelve
  contracts, shifts 7 and 8. A chest shows two relics, one is taken.
- The touch controls are painted: a wheel, a drum with the player's own cable, tool lids. Every
  finger is followed on its own.
- A new ambience of eight seconds per layer and sounds for everything new, limited below the peak.
- Found by the bots and fixed: a miner who set a piton and held reel at once hung on it forever.
- Save version 8.
- Minutes to the heart from no gear, two careers per cell (careful / careless). All of them won:

  | Shift | Line | Spring | Chain | Hemp | Root | Glass |
  | --- | --- | --- | --- | --- | --- | --- |
  | 0 | 25 / 33 | 22 / 22 | 23 / 25 | 26 / 22 | 25 / 25 | 20 / 22 |
  | 1 | 19 | 21 | 24 | 25 | 28 | 22 |
  | 2 | 24 | 23 | 21 | 21 | 27 | 21 |
  | 3 | 23 | 22 | 21 | 27 | 26 | 23 |
  | 4 | 23 / 23 | 25 / 27 | 24 / 26 | 30 / 26 | 21 / 20 | 21 / 23 |
  | 5 | 24 | 32 | 29 | 22 | 22 | 23 |
  | 6 | 26 | 25 | 31 | 24 | 27 | 22 |
  | 7 | 25 / 31 | 30 / 23 | 25 / 26 | 26 / 24 | 23 / 32 | 22 / 24 |
  | 8 | 28 / 32 | 24 / 23 | 23 / 33 | 30 / 33 | 21 / 28 | 23 / 27 |

  Blackouts per career in the cells with both: careful 0.3, careless 0.8.
- No relic wins a mine alone (`tools\balance.cmd relics 7 0`, the same seven mines from the Ember
  Hall with and without it). Time: from 32 percent less (Ember coil) to 6 percent more. Money: from 9
  percent less (Geode heart) to 49 percent more (Knotted string, which wins fewer mines). The
  Worm gear was too strong and now needs three bends for a step. Eight relics change nothing for
  the bot, because it does not use pitons, dynamite or full bags on purpose.

## Done: 0.4.1, quality round

No new content. The first ten minutes were looked at like a new player would, then:

- The surface and the heart are painted on the pixel grid of the tiles, with light, dithered sky
  and small motion. The heart hangs in a sling on the cable and rides up to the headframe.
- The first tips name the key and say the next step. The shop starts with five cards, the cable
  is asked for when there is a choice, the goal and shop hints wait for the first ore, the cable
  cards lost a paragraph each. Slovak was read through on every screen.
- Found and fixed: a cable along a right-hand wall did not count as "in the hole", so the Living
  Rock grew over it and jammed the winch for good. This, not the strain, lost the heart for careful
  players. They now bring it up in 24 of 24 tries (5 before) and lose it 0.6 times on the way,
  careless ones 3.2 times.
- Found and fixed: a miner held next to an air pin could stay there forever. The pause menu can
  end a dive, the bot goes home when it has dug nothing for 30 seconds. A winch no longer reaches through the floor.
- Cable on the right and under a ceiling now counts for heat and magnets like cable on the left.
  The Kiln heats 15 percent slower in return, and the gate contract has 8 dives.
- Shift 2 takes 4 m per cut and stops at 16 m, shift 6 takes 1 m per dive. Hemp frays a little
  slower, climbs faster after a cut and strains less at a bend under the heart.
- Three hitches found by the full tour are gone: the bot behind the main menu plans in the
  background, the heart is painted when the mine opens, leaving a mine saves in the background.
- Bot careers from no gear to the heart, 4 to 8 per cell, minutes (careful / careless):

  | Shift | Line | Spring | Chain | Hemp |
  | --- | --- | --- | --- | --- |
  | 0 | 24 / 28 | 28 / 26 | 28 / 29 | 27 / 34 |
  | 4 | 22 / 28 | 30 / 28 | 27 / 31 | 25 / 33 |
  | 5 | 25 / 32 | 29 / 28 | 31 / 37 | 31 / 45 |
  | 6 | 32 / 37 | 33 / 35 | 29 / 43 | 29 / 36 |

  Every one of them finished. Before, shift 4 on hemp took a careless bot 51 minutes and shift 5
  66, with one career in three not finished.
- Code: `Loose`, `Parts`, `HudBanner`, `TileOverlays` replace copies; dead texts and constants gone.

## Done: 0.4.0, the bottom

- Layer 5, the Living Rock: dug holes heal shut except along the cable. Two ores, glands and
  valves as hazards, its own look and sound, a fourth winch.
- The finale: the heart comes up on the cable the player laid, or it does not. An ending scene
  that names the cable. Endless depth below it with a local best list.
- 18 contracts (one at least in every layer), 20 relics, 16 rooms, shifts 5 and 6.
- Hemp is no longer both the fastest and the safest cable: it frays both ways, burns, and a
  parted rope means a slow climb. Glowing rock heats the cable faster in the Kiln. Quakes of shift 4
  look for the ceiling over the cable.
- The hitches are measured and gone: `FrameWatch` fails the autoplay tour when a frame is late.
- Warnings that repeat are one text; the goal panel names a goal worth having (`GoalRules`).
- Save version 7, snapshot format 4: old descents go on above the new layer.

## Done: 0.3.0, reasons to go again

- The HUD never covers the miner: narrow gauges, and the camera keeps him clear of every
  panel (checked in every frame by the `walls` part of the autoplay).
- The miner has ten poses, painted in code (`MinerPainter`), and swings on the cable.
- Layer 4, the Magnet Vault: rock that holds the cable, spark veins, pulse stones, two ores,
  four rooms, a third winch, the lock as the new ending.
- Hemp rope as the fourth cable. Every cable has its own way to fail; a full bag slows the
  winch; the air gauge shows what the way home costs.
- Four shifts, paid starts in the lower halls, one more level for four upgrades.
- Weekly dig with a local best list.
- Careless and greedy bots next to the careful one (`MineBot.Style`).
- Save version 6, snapshot format 3: old descents go on above the new layer.

## Done: 0.2.0, three layers

- Layer 2 rule: the cable saws through shale. Layer 3 (the Kiln) with the heat rule, magma,
  steam vents, two ores, a lower winch in the Ember Hall and the gate as the new ending.
- Three cable types with a choice before each mine. Ten contracts. Eight rooms. Fourteen
  relics. Fifteen upgrade lines.
- Save version 5; old descents go on in the deeper mine (`MineSnapshot.upgrade_v1`).
- Ambience per layer, dig and break sounds per rock.
- The demo still ends at layer 3, limits in `DemoRules`.
- Fixed: a hit between the end of a hit-stop and the next frame left the game in slow motion.

## Done: 0.1.0, vertical slice

- Deterministic sim, taut cable around corners, digging, air, cargo, boulders, gas,
  dynamite, pitons, cut cable, surface sale, blackout, resumable descent.
- Bot and career runner, code drawn view, HUD, shop, menu, touch controls, procedural
  sounds, daily dig, English and Slovak, Steam adapter without writes while the app id is 480.

## Known weak spots (honest list)

1. **Nobody has heard the music.** It was made and judged by numbers and spectrograms.
2. Balance is tuned against bots, not people. The natures, orders, shifts and the endless depth
   were only played by bots.
3. From the second career on a profile still saves about 40000 per career on top of what it
   spends. The sinks are choices (both relics, mending, other charts), a player who skips them
   gets rich.
4. Every contract is finished by a script or a bot in the tests, which proves that it is
   possible, not that it is fun or fair for a person.
5. The touch controls were tried on an emulator, never with real thumbs.
6. The daily and weekly boards show only local scores until the game has its own app id.
   The demo's wishlist buttons (last screen and menu) open nothing until then either (a toast
   says so).
7. The bot picks relics by measured worth. Which relic people like is not known. The Drag hook
   (+20) and the Ore trolley (+12) now rank with the strongest, the Splicing knife is close
   behind (+11).
8. Achievements are defined and earned locally, but their Steam names, icons and the own app id
   do not exist yet; nothing was written to Steam.
9. The human length estimate (first heart after 1 to 2 hours) is a factor on bot times, not a
   measurement with people.
10. Screenshots in the tours cost a 35 to 40 ms draw now and then, and the numbers of a tour move
    by several ms while other Godot processes share the machine. The grinding of the bends
    was made by its numbers and never heard by a person.
11. The contracts and the digs of the day and the week have no tales.
12. The two tools for the cable were only used by bots. Whether people understand them from the find, one hint and
    the keeper is not known, nor whether the runner makes the way home too harmless.

## Next

Content first, in this order: (1) patents instead of price lists; (2) seven hearts and the Great Winch in the yard.

From 0.20.0: rooms of the slips that fit more often in the shale, where only every fourth trip has a place for one.

## What else blocks 1.0

1. Playtest with people (at least five who never saw it): the real time to the first heart,
   where they stop, whether they read the charts and the ledger. Retune from their runs.
2. Own Steam app id: create the 31 achievements, the stats and the boards, run
   `tools\steam_check.cmd`, check that `FeatKeeper` sends what was earned.
3. A real Steam Deck: controls, text size at 1280x800 in handheld, suspend and resume.
4. A pair of ears for the music and the effects together.
5. People who play the endless mine: whether a relic at a doubling price is worth late money to them.
6. Real phones: Android frame times in layer 5, and the phone pages (0.9.7) read and tapped by
   a real hand; the zoom of 1.4 was chosen by numbers (about 13 sp text, 48 dp buttons on a
   2400x1080 phone), not by people.

## Later

Own Steam app id with achievements, stats, boards and the demo app; Android on real devices; tales for
the contracts and the digs of the day.
