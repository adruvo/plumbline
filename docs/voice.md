# One voice

What is said over the mine goes through `MineVoice` (`src/game/mine_voice.gd`), and only one thing is said at a
time. Before 0.27.0 a tour of eleven minutes had 58 tips, 78 nameplates and about 200 rising words, 30 a minute,
and one tip in six was gone before anybody could read it.

## Ranks

| Rank | What | When | Places in a minute |
|---|---|---|---|
| Danger | the air ends, a beast holds the cable, the cable burns, cuts, strains | at once; it may stand beside a tip that is still being read, but never cuts it off | all 8 |
| Rule | tips, the rule of a heart, the name of a new layer | when nothing else is said | 7 |
| News | rooms, finds, jobs, what happened to the cable | the same; a word that finds somebody talking is dropped, it belonged to its moment | 6 |
| Praise | paid jobs, orders, medals, records | only at a winch | 5 |

## Rules

- A tip has the foot of the screen for the time it takes to read, 3 to 6 seconds, and goes after 7. Only after **3 seconds
  on the screen** it counts as told (`Profile.hints_seen`). One that went sooner comes again with the next occasion.
- Tips that would have no next occasion (`KEEPS`: the irons, a found tool, a map) wait for the winch, or for 14 quiet seconds
  below with air to spare. After 40 seconds they take the next free moment.
- Never more than **8 messages in any minute**, toasts of the mine included. The last places are kept for danger.
- A word is said **three times** in a career (`Profile.words_said`), then it is known. Warnings that cost him something each time
  (`ALWAYS`: it strains, frays, holds) are not counted, but no warning comes again within 20 seconds. A press that does nothing is always answered.
- With the heart on the cable only danger and the rules of the heart are said, and the panel under the purse shows the
  heart and the metres to the winch, not what to buy next. A chest or a man under him has the same panel.
- While something holds the cable of the heart, a line at the foot says what to do about it.
- No text lies on the miner: he is the first box `MineFx` puts down, every other finds its place beside him.
- Numbers (+6, 3 / 8) count something and are no messages. They keep off the miner like all others.
- The old keeper has the word first when he comes to a winch, if nobody else is being read. While he talks all but danger
  waits. His words have their own bubble and count among the eight.

## Tying off

Found irons are told at the winch. The lesson itself (`TIP_RIG_HERE`) comes at the moment it helps: a piton is in the
wall in front of him, a third of his cable is out, and the next press would tie it. Three times, or until he has done it.

## Tests

`voice_test.gd`: told after three seconds, no tip cut short, the order of ranks, the winch, the heart, the third time, eight a
minute, no text on the miner, the limiter. `layer_test.gd`: nobody but the voice calls the screen.
`--autoplay=first_en --minutes=30 --strip --no-shots` plays half an hour, counts (`VoiceCount`) and fails when a rule is broken.
