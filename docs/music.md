# Music

All music is composed for this game, written as data and rendered by code. There are no audio
files in the repository. `src/music/` is a module that does not know the game (it came from our
own Formic and got layers of different lengths, themes that rest where they were, a second
theme on top and four voices here). `MusicBook` and `MineScore` (`src/data/`) hold the
compositions, `MineMusic` (`src/game/`) turns a descent into a theme and layer levels.

```
MusicBook -> MusicTheme -> MusicRenderer -> MusicStem -> AudioStreamWAV (QOA) -> MusicCache
 (notes)     (layers,       (MusicVoices,    (samples)    one per layer         user://music
              parts)         room, balance)                    |
                                                    MusicDeck (AudioStreamSynchronized)
                                                               |
                          MineMusic levels ----------> MusicPlayer ---> Music bus
```

One tune, `PLUMB`, goes through everything: a line that is let down a long way and wound up two
steps. The yard plays it whole, each layer of the mine bends it further, at the heart it comes
very slowly, and the ending has found its major key.

| Theme | Where | Layers | Length | All layers meet again after |
| --- | --- | --- | --- | --- |
| `yard` | menu, yard | bed, tune, answer | 51 s | 28 min |
| `topsoil` | layer 1 | bed, tune, answer, home | 53 s | 173 min |
| `shale` | layer 2 | the same four | 48 s | 62 min |
| `kiln` | layer 3, phrygian | the same four | 42 s | 31 min |
| `vault` | layer 4, locrian, iron and breath | the same four | 49 s | 213 min |
| `living` | layer 5 | the same four | 42 s | 185 min |
| `heart` | the heart in sight or on the cable | bed, tune, pull | 40 s | 3 min |
| `ending` | after the win | bed, tune, strings | 64 s | 10 min |
| `danger` | over any of them | air, strain, hunter | 22 s | 2.5 min |

## How it plays

- `MineMusic.theme_of` names the theme of the place he is in. It changes after 1.2 seconds
  there, over 4.5 seconds, and a theme he comes back to goes on where it was.
- **It is not there all the time.** `MineMusic.PLAN` is thirteen stretches of 41 seconds: the
  tune is heard in four of them (31 percent), a few far tones in four, the bed alone in four,
  and in two there is nothing but the air of the layer. In an hour a tune comes
  back about 27 times if a player never leaves a layer, never twice at the same bar of its bed.
- The way home: the winch pulls with ore in the bag for 0.8 seconds, `home` comes and the tune
  goes.
- `MineMusic.danger` says how much of `danger` lies on top: air under 30 percent, a cable that
  is hot, frayed or taut, a hunter that seeks or lunges. The tune goes down to 15 percent then.
- A blackout is five seconds of silence, then the yard without its tune.
- `Audio.DUCKS` lists the loud or important sounds the music steps back for. The ambience of the
  layers is on the SFX bus, so the music slider moves the music and nothing else.
- While the tree is paused the music goes on at 40 percent.
- Fades use real time and streams ignore `Engine.time_scale`: game speed changes nothing.

## Rendering

The first `play()` starts an own low priority thread (not the `WorkerThreadPool`, the game needs
that). It reads the theme from `user://music` or renders it, up to four layers at once but never
more than a quarter of the processor threads, then does the rest of the book. The theme fades
in when it is ready: on the first start the menu is silent for a few seconds.

A loop is rendered as a circle: notes and reverb that run over the end continue at the start, so
nothing is faded at the seam. `MusicRenderer` scales the stems so that the full mix has the
loudness the theme asks for and no mix of layers can exceed 0.9 of full scale.

Without a sound device (`Dummy` driver: headless runs, tests, CI) `Audio` gives the player no
themes and nothing is rendered. So the CI playtest does not cover music inside the game; run
`tools\autoplay.cmd` on a computer with sound for that.

The cache key holds the whole composition and `MusicCache.VERSION`. **Raise `VERSION` after
changing a voice, the reverb or the mixing.** Wrong or damaged files are rendered again.

Measured on the development machine (16 threads, shared with other work): all nine themes take
about 50 to 60 seconds in the background once, the first of them about 7; 24 MB of memory and
disk. A phone renders one layer at a time and needs several times longer. That was not measured.

## Writing music

```gdscript
var theme: MusicTheme = MusicTheme.create(&"name", 50, MusicTheme.DORIAN)  # root is a MIDI note
theme.tempo(76.0, 4.0)            # beats per minute, beats per bar
theme.steps_per_bar = 16
theme.bar_count = 16
theme.chords = [0, 0, 3, 3]       # scale step of the chord root per bar, repeats
var part: MusicPart = MusicPart.of(&"kalimba", 1, 0.4, ["0 . . 2 . . 4? . . 2 . . 3 . . ."])
part.chordal().placed(0.3).wet(0.45)
theme.layers = [MusicLayer.of(&"melody", [part])]
```

The notation is explained at the top of `music_part.gd`. Numbers are steps of the scale, so a
note outside of it cannot be written. Voices: `pluck`, `banjo`, `kalimba`, `marimba`,
`xylophone`, `bell`, `pad`, `reed`, `bass`, `tuba`, `drone`, `felt` (a soft piano), `bow`,
`breath`, `iron`, and the percussion `thump`, `tom`,
`wood`, `tick`, `shaker`, `brush`.

Write your own tunes. Do not copy or imitate an existing one.

```
tools\music_export.cmd [theme]     out\music: one WAV and one spectrogram per theme, layer by layer,
                                  loudness, peak, offset, quiet gaps and seam of every layer
```

## What is checked, and what is not

`music_engine_test.gd` (the module) and `music_book_test.gd` (the compositions) check: notation,
every note in the scale, tuning of the voices within six cents, no clipping at any layer mix,
loudness, no constant offset, no holes, a smooth loop point (also through the engine's own
mixer), the same result on every run, the cache, layers, ducking, pause, no restart.
`mine_music_test.gd` checks which theme and which layers a descent asks for.

**The click of 0.16.0.** The plucked string began with one period of noise at full loudness after
1.3 ms, and its filter started empty, which put one wrong sample at the start of the second period:
steps of 0.18 to 0.25 between neighbours in `living` and `topsoil`. Now the string is plucked from
its own overtones, the filter swings before the note begins, and every stroke rises along half a
cosine (`PLUCK_EDGE` and its neighbours). `music_engine_test.gd` looks at the start, the largest step
and the end of every voice, `music_book_test.gd` at the largest step of every layer.

**Colour.** Measured with A-weighting, half of what was heard lay between 250 and 500 Hz and nothing above
2 kHz: muddy. The strings, the felt piano, the bows, pads and drones are a little more open now, and the
dark themes ask for more loudness (`MineScore._theme`), so the median of all layers lies within
3 dB. Nothing is harsh: 2 to 5 kHz stay 26 dB under the whole.

Nobody has listened to the music while it was made. Numbers and spectrograms find clicks,
silence and wrong notes, they do not tell whether a tune is nice, whether an instrument sounds
cheap or whether a loop gets on your nerves. That needs ears.
