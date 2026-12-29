# Languages

Fourteen for 1.0: English, Slovak, Czech, Polish, German, French, Spanish, Brazilian Portuguese, Italian, Russian, Turkish,
simplified Chinese, Japanese, Korean. English and Slovak are written by us. The others are translated once, when the texts stand
still, by a machine that works with [glossary.csv](glossary.csv) and the rules below. A language is offered when its column is
full: then its code goes from `Languages.NAMES` into `Languages.READY`.

## To add a language

1. Fill its column in `locale/strings.csv` (the head is the code of the engine: `pt_BR`, `zh_CN`). `?plural` stays the last column.
2. `python tools/fonts/build_fonts.py`, then import. It ends with 1 when a character is in no font.
3. Add `strings.<code>.translation` to `project.godot` and the code to `Languages.READY`.
4. `languages_test.gd` (every character, value and plural form) and `tools\pages.cmd --lang=<code>`.

## How it works

- **Which one a new player gets** (`Languages.first_choice`): the language Steam runs the game in, else the one of the system, else
  English. Steam has no name for Slovak, so a Slovak system goes before Steam. What the player chose in the settings goes before
  everything. There every language has its own name in its own letters.
- **Letters** (`WorldFonts`): Big Shoulders and Outfit first, behind them two fonts for each other script, one for titles and one for
  text, the script in use first, because Chinese and Japanese draw the same sign in two ways. Each is cut to the characters in use,
  stands in the line height of the house font and has its optical size, so a page does not move. Tips are heavier: there the letters are drawn on by `HEAVIER`.

  | Script | Titles | Text |
  |---|---|---|
  | Russian | Sofia Sans Extra Condensed 860, its Russian forms | Onest |
  | Chinese | Noto Sans SC 900, narrowed to 0.8 | Noto Sans SC |
  | Japanese | Noto Sans JP 900, narrowed to 0.8 | Rounded M+ |
  | Korean | Noto Sans KR 850, narrowed to 0.8 | Gothic A1 |

  All under the SIL Open Font License 1.1, the texts are in `assets/fonts/world` and on the page of licences.
- **Line breaks** in Chinese and Japanese need data of the engine (`include_text_server_data`, about 4 MB). Korean words are kept
  whole by an unseen joiner that the font tool writes into the table.
- **Capitals**: only `Label.uppercase` or `Phrase.upper`, never `to_upper()` on a text. Turkish has i and ı.
- **Numbers**: a text whose words change with the number has `?plural` filled and a row for every form, and is read with
  `Phrase.count`. Units, percent and the decimal point are texts too (`UNIT_*`, `NUMBER_POINT`): 50 %, %50, 50%.
- **No sentence out of pieces.** `{name}` may stand anywhere. Two finished texts are joined by `Phrase.named`, `next`, `stop` or
  `list`, because the colon and the full stop differ too.

## Rules for the translation

- A name that is put in (`{cable}`, `{upgrade}`, `{name}`, `{shift}`) comes in its basic form. Build the sentence so that it needs no
  case, article or gender: "Seil: {name}", not "mit dem {name}". In Korean no particle after `{key}` or `{name}` that depends on
  the last letter.
- Titles of pages have at most 16 letters: a longer one makes the whole page smaller. Names of parts at most 18, dials 10, tags on cards 18.
  The text of a part has at most 120 letters: a phone has two lines for it and the missing coins.
- The player is du, tu, ty, sen, você. The old keeper speaks in short sentences, dry, never funny on purpose, and never says "please".
  No exclamation marks but for danger.
- Relics: a name of one to three words, then one sentence that says what it does, with the number.
- French: a space that does not break before : ; ! ? and after the opening quotation mark. Chinese and Japanese: their own marks, no
  space between sentences. Nowhere a long dash.
- The row of the language in the settings also says "Language" in English, for whoever chose a wrong one.

## Places that were built out of pieces, repaired in 0.33.0

| Place | Was | Is |
|---|---|---|
| Shop: missing coins, patent on trial, stake lost, more in the pause list | one form for all numbers | `?plural`, `Phrase.count` |
| Shop, cable, chart, patents, end of a descent, settings | " m", " s", "x", "%" behind the number, point in 4.0 | `UNIT_*`, `NUMBER_POINT` |
| Shop buttons, chart, cables, orders, jobs, ledger, toast | name + ": " + value | `Phrase.named` or `{name}` in the text |
| Lists of finds and changes | ", " and ". " between | `Phrase.list`, `next`, `stop` |
| Names on cards, headings, banner | `to_upper()` | `Phrase.upper`, `Label.uppercase` |
| Keys and sticks in the tips | English names of the engine | `INPUT_*` |
| How long a tip stays, where a page may break | counted letters and spaces | `Phrase.reading_length`, `Phrase.pieces` |

## The trial

`tools/fonts/trial.csv` holds texts of every length in the twelve languages that are still to come. `tools\pages.cmd --lang=trial` shows
them on every page at every size, `--lang=ja` one of them. What is not in the trial stays English.

## Mistakes

The credits say that a machine translated, as soon as one such language is offered, and ask to report a wrong line on the page of
the game in the store: on Steam in the discussions, best one pinned thread for each language, on phones in the reviews. No account
or address is needed for it.
