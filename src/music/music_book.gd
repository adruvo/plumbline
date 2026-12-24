class_name MusicBook
extends RefCounted
## The music of Plumbline, written for this game. See docs/music.md for the notation.
##
## One tune goes through all of it, a line that is let down and wound up again: a long way down,
## two steps back up (PLUMB). Every place plays it on the white keys from another one of them, so
## the deeper he digs the stranger it gets without a wrong note: from A over the yard and the
## topsoil, from D in the shale, from E in the fire, from B among the magnets, where the long
## way down becomes a tritone. The Living Rock leaves the white keys. The layers of the mine are
## in MineScore, here is what is not dug: the yard, the danger, the heart and the end.
##
## MineMusic decides what plays when.

const YARD: StringName = &"yard"
const DANGER: StringName = &"danger"
const HEART: StringName = &"heart"
const ENDING: StringName = &"ending"
## The themes of the layers, from the surface down.
const MINE: Array[StringName] = [&"topsoil", &"shale", &"kiln", &"vault", &"living"]
const MENU: StringName = YARD

## Two bars that answer two bars, eight times, with room to breathe. Steps of the scale.
const PLUMB: PackedStringArray = [
	"7 - - 4 - - 2 -",
	"3 - - - - - . .",
	"7 - - 4 - - 1 -",
	"2 - - - - - . .",
	"9 - - 7 - - 4 -",
	"6 - - - 5? - 4 -",
	"2 - - 3 - - 1 -",
	"0 - - - - - - -",
	"",
	". . 4? - 6 - - -",
	"7 - - - 6? - 4 -",
	"2 - - - - - . .",
	"",
	". . 4? - 6 - - -",
	"8 - - - 7? - 4 -",
	"3 - - - 2? - 1 -",
	"0 - - - - - - -",
	"",
]


## The theme of the first screen comes first: it is rendered first.
static func themes() -> Array[MusicTheme]:
	var all: Array[MusicTheme] = [yard()]
	all.append_array(MineScore.themes())
	all.append_array([danger(), heart(), ending()])
	return all


static func part(voice: StringName, octave: int, gain: float, bars: PackedStringArray) -> MusicPart:
	return MusicPart.of(voice, octave, gain, bars)


## Evening light: a soft piano that remembers a tune, long chords, a small bell far off.
static func yard() -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(YARD, 45, MusicTheme.MINOR)
	theme.tempo(56.0, 4.0)
	theme.bar_count = 12
	theme.chords = [0, 0, -2, -2, 2, 2, -1, -1, -2, -2, -4, -3]
	theme.loudness = 0.045
	theme.room = 2.6
	theme.layer_fade = 5.0
	var chords: MusicPart = (
		part(
			&"pad",
			0,
			0.2,
			[
				"0+4+9 -*",
				"- -*",
				"-2+2+7+11 -*",
				"- -*",
				"2+6+11 -*",
				"- -*",
				"-1+3+8 -*",
				"- -*",
				"-2+2+6 -*",
				"- -*",
				"-4+3+7 -*",
				"-3+1+6 -*",
			]
		)
		. placed(0.0, 1.0)
		. wet(0.4)
	)
	var low: MusicPart = (
		part(&"felt", 0, 0.42, ["0 - - - - - - -", ". . . . 2? - - -", "0 - - - - - - -", ""])
		. chordal()
		. placed(-0.2)
		. wet(0.35)
	)
	var tune: MusicPart = part(&"felt", 1, 0.62, PLUMB).placed(0.12).wet(0.5)
	var under: MusicPart = (
		part(&"felt", 1, 0.3, ["", "0? - - -4 - - . .", "", "", "", "-2? - - - - - . ."])
		. placed(-0.25)
		. wet(0.5)
	)
	var bells: MusicPart = (
		part(
			&"kalimba",
			2,
			0.5,
			[
				". . . . 4 - 2? -",
				"",
				". 6? - - 4 - - -",
				"",
				"",
				"7? - 4 - . . . .",
				"",
				". . 1? - 4 - - -",
				"",
				"",
				"",
			]
		)
		. placed(0.4)
		. wet(0.8)
	)
	var song: Array[MusicPart] = [tune, under]
	theme.layers = [
		MusicLayer.of(&"bed", [chords, low]),
		MusicLayer.of(&"tune", song, true, 0.0).lasting(PLUMB.size()),
		MusicLayer.of(&"answer", [bells], false, 0.0).lasting(11),
	]
	return theme


## Lies over whatever plays, so it only uses tones that every layer has: B, C and F, and the
## cracks between them. Air is a heart in the ears, strain a string that is wound too tight,
## what hunts him are claws that never come twice at the same time.
static func danger() -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(DANGER, 47, [0, 1, 6])
	theme.tempo(66.0, 4.0)
	theme.bar_count = 6
	theme.loudness = 0.05
	theme.room = 1.4
	theme.layer_fade = 1.6
	var pulse: MusicPart = (
		part(&"tom", 0, 0.8, ["-7 . -8? . . . . .", "-7 . -8? . . . -10? ."]).wet(0.3)
	)
	var ground: MusicPart = part(&"drone", 0, 0.3, ["0 -*", "- -*", "1 -*", "- -*"]).wet(0.25)
	var wire: MusicPart = (
		part(&"bow", 1, 0.3, ["-1+0 -*", "- -*", "1+2 -*", "- -*", "-1+1 -*", "- -*"]).wet(0.35)
	)
	var hum: MusicPart = part(&"reed", 0, 0.06, ["2 -*", "- - - - . . . ."]).wet(0.5)
	var claws: MusicPart = (
		part(
			&"wood",
			0,
			0.36,
			[
				". . -3? -2? . . . .",
				"",
				". . . . . -3? -1? -3?",
				". -2? . . . . . .",
				"",
				"-3? -3? . . . . -1? .",
				"",
			]
		)
		. wet(0.6)
	)
	var hunch: MusicPart = (
		part(&"marimba", -1, 0.5, ["1 - 0 - . . . .", "", ". . . . 2 - 1? -", "", ""]).wet(0.5)
	)
	theme.layers = [
		MusicLayer.of(&"air", [pulse, ground], false, 0.0),
		MusicLayer.of(&"strain", [wire, hum], false, 0.0),
		MusicLayer.of(&"hunter", [claws, hunch], false, 0.0).lasting(7),
	]
	return theme


## The chamber: the tune once more, very slow and whole, over the oldest chord there is. While
## the heart hangs on the cable the strings begin to climb with it.
static func heart() -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(HEART, 43, MusicTheme.DORIAN)
	theme.tempo(48.0, 4.0)
	theme.bar_count = 8
	theme.chords = [0, 0, -2, -2, 3, 3, -1, -1]
	theme.loudness = 0.05
	theme.room = 3.0
	theme.layer_fade = 4.0
	var chords: MusicPart = (
		part(
			&"pad",
			0,
			0.2,
			[
				"0+4+9 -*",
				"- -*",
				"-2+2+7 -*",
				"- -*",
				"-4+3+7+9 -*",
				"- -*",
				"-1+3+8 -*",
				"- -*",
			]
		)
		. placed(0.0, 1.0)
		. wet(0.5)
	)
	var ground: MusicPart = part(&"bow", -1, 0.3, ["0 -*", "- -*"]).chordal().wet(0.3)
	var tune: MusicPart = (
		part(
			&"felt",
			1,
			0.62,
			[
				"7 - - - 4 - - -",
				"2 - - - 3 - - -",
				"- - - - . . . .",
				"7 - - - 4 - - -",
				"1 - - - 2 - - -",
				"- - - - . . . .",
				"9 - - - 7 - - -",
				"8 - - - 4 - - -",
				"- - - - . . . .",
				"",
			]
		)
		. placed(0.1)
		. wet(0.6)
	)
	var glass: MusicPart = (
		part(&"bell", 2, 0.07, ["", ". . . . 7 - - -", "", "", ". . 4 - - - - -"])
		. placed(-0.4)
		. wet(0.9)
	)
	var climb: MusicPart = (
		part(
			&"bow",
			0,
			0.3,
			[
				"0 - - - 1 - - -",
				"2 - - - 3 - - -",
				"4 - - - 5 - - -",
				"6 - - - 4 - - -",
				"3 - - - 4 - - -",
				"5 - - - 6 - - -",
				"7 - - - 8 - - -",
				"7 - - - 4 - - -",
			]
		)
		. wet(0.4)
	)
	var steps: MusicPart = (
		part(&"pluck", 0, 0.42, ["0 . 2? . 0 . 2? .", "0 . 2? . 3 . 2? ."]).chordal().wet(0.3)
	)
	theme.layers = [
		MusicLayer.of(&"bed", [chords, ground]),
		MusicLayer.of(&"tune", [tune, glass], true, 0.0).lasting(10),
		MusicLayer.of(&"pull", [climb, steps], false, 0.0),
	]
	return theme


## Morning: the tune has found its major key and goes home. It begins with the ride up and
## stays for as long as somebody reads the last page.
static func ending() -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(ENDING, 48, MusicTheme.MAJOR)
	theme.tempo(60.0, 4.0)
	theme.bar_count = 16
	theme.chords = [0, 0, -2, -2, 3, 3, -3, -3, 0, 0, 5, 5, 1, 1, -3, -3]
	theme.loudness = 0.06
	theme.room = 2.6
	theme.layer_fade = 4.0
	var chords: MusicPart = (
		part(
			&"pad",
			0,
			0.2,
			[
				"0+4+9 -*",
				"- -*",
				"-2+2+7 -*",
				"- -*",
				"-4+3+7 -*",
				"- -*",
				"-3+4+8 -*",
				"- -*",
				"0+4+9 -*",
				"- -*",
				"-2+2+9 -*",
				"- -*",
				"1+3+8 -*",
				"- -*",
				"-3+3+6 -*",
				"-3+4+8 -*",
			]
		)
		. placed(0.0, 1.0)
		. wet(0.4)
	)
	var hands: MusicPart = (
		part(
			&"felt",
			0,
			0.34,
			["0 - 2 - 4? - 2 -", "3? - 2 - 4? - . .", "0 - 2 - 4? - 5? -", "4? - 2 - . . . ."]
		)
		. chordal()
		. placed(-0.2)
		. wet(0.4)
	)
	var tune: MusicPart = (
		part(
			&"felt",
			1,
			0.6,
			[
				"",
				"",
				"7 - - 4 - - 2 -",
				"3 - - - 4 - - -",
				"5 - - 7 - - 8 -",
				"9 - - - 8? - 7 -",
				"8 - - 6 - - 4 -",
				"4 - - - - - . .",
				"7 - - 4 - - 2 -",
				"3 - - - 4 - - -",
				"9 - - 11 - - 9 -",
				"7 - - - - - 6? -",
				"5 - - 7 - - 8 -",
				"9 - - - 8 - - -",
				"8 - - - 6? - 4 -",
				"- - - - - - . .",
				"7 -*",
				"",
			]
		)
		. placed(0.12)
		. wet(0.5)
	)
	var strings: MusicPart = (
		part(
			&"bow",
			1,
			0.26,
			[
				"2 -*",
				"- - - - 1 - - -",
				"0 -*",
				"- - - - 2 - - -",
				"3 -*",
				"- - - - 5 - - -",
				"4 -*",
				"- - - - 1 - - -",
				"2 -*",
				"- - - - 4 - - -",
				"5 -*",
				"- - - - 4 - - -",
				"3 -*",
				"- - - - 5 - - -",
				"6 -*",
				"4 - - - 1 - - -",
			]
		)
		. placed(-0.1, 0.6)
		. wet(0.45)
	)
	theme.layers = [
		MusicLayer.of(&"bed", [chords, hands]),
		MusicLayer.of(&"tune", [tune], true, 0.0).lasting(18),
		MusicLayer.of(&"strings", [strings]),
	]
	return theme
