class_name MineScore
extends RefCounted
## The music of the five layers, see MusicBook. Every one has the same four layers of sound:
## bed (the air of the place, always), tune (what is left of the tune down there), answer (a few
## tones far away) and home (the line that is wound up: it climbs while the winch pulls a loaded
## miner). They have lengths of their own, so the same moment hardly comes back.
##
## Deeper is slower, lower and emptier. MineMusic brings them in and lets them rest.

const FADE: float = 5.0
const PHRYGIAN: PackedInt32Array = [0, 1, 3, 5, 7, 8, 10]
const LOCRIAN: PackedInt32Array = [0, 1, 3, 5, 6, 8, 10]
## G, A flat, B, C, D, E flat, F: a third that is too wide over a second that is too narrow.
const LIVING: PackedInt32Array = [0, 1, 4, 5, 7, 8, 10]


static func themes() -> Array[MusicTheme]:
	return [topsoil(), shale(), kiln(), vault(), living()]


static func _theme(
	at: int, root: int, scale: PackedInt32Array, beats: float, room: float, loud: float = 0.045
) -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(MusicBook.MINE[at], root, scale)
	theme.tempo(beats, 4.0)
	# Deep and dark tones are heard less than they measure, so the lower themes ask for more.
	theme.loudness = loud
	theme.room = room
	theme.layer_fade = FADE
	return theme


static func _layers(
	bed: Array[MusicPart],
	tune: Array[MusicPart],
	tune_bars: int,
	answer: Array[MusicPart],
	answer_bars: int,
	home: MusicPart,
	home_bars: int
) -> Array[MusicLayer]:
	return [
		MusicLayer.of(&"bed", bed),
		MusicLayer.of(&"tune", tune, true, 0.0).lasting(tune_bars),
		MusicLayer.of(&"answer", answer, false, 0.0).lasting(answer_bars),
		MusicLayer.of(&"home", [home], false, 0.0).lasting(home_bars),
	]


## Topsoil: wood and gut. The yard is still near, the tune is whole and plucked by one hand.
static func topsoil() -> MusicTheme:
	var theme: MusicTheme = _theme(0, 45, MusicTheme.MINOR, 54.0, 1.8)
	theme.bar_count = 12
	theme.chords = [0, 0, 3, 3, -2, -2, -1, -1, 0, 0, -4, -3]
	var ground: MusicPart = (
		MusicBook
		. part(
			&"bow",
			0,
			0.26,
			[
				"0+4 -*",
				"- -*",
				"-4+3 -*",
				"- -*",
				"-2+2 -*",
				"- -*",
				"-1+3 -*",
				"- -*",
				"0+4 -*",
				"- -*",
				"-4+3 -*",
				"-3+1 -*",
			]
		)
		. placed(0.0, 0.8)
		. wet(0.35)
	)
	var line: MusicPart = (
		MusicBook
		. part(&"pluck", 0, 0.4, ["0 . . 2? . . 4? .", ". . 2? . . . . .", "0 . . 2? . . 3? .", ""])
		. chordal()
		. placed(0.3)
		. wet(0.3)
	)
	var tune: MusicPart = MusicBook.part(&"pluck", 1, 1.0, MusicBook.PLUMB).placed(-0.2).wet(0.45)
	var answer: MusicPart = (
		MusicBook
		. part(
			&"felt",
			2,
			0.34,
			["", ". . 4? - 2 - - -", "", "", ". . . . 1? - 0 -", "", ". 2? - - 4? - - -", ""]
		)
		. wet(0.7)
	)
	var home: MusicPart = (
		MusicBook
		. part(
			&"pluck",
			1,
			0.7,
			[
				"0 . 2? . 4 . 7? .",
				"4 . 7? . 9 . 7? .",
				"-1 . 2? . 4 . 6? .",
				"4 . 6? . 8 . 7? .",
				"0 . 2? . 4 . 7? .",
			]
		)
		. wet(0.35)
	)
	theme.layers = _layers([ground, line], [tune], 18, [answer], 13, home, 5)
	return theme


## Shale: wet slate. The tune falls in drops and takes its time between them.
static func shale() -> MusicTheme:
	var theme: MusicTheme = _theme(1, 38, MusicTheme.DORIAN, 50.0, 2.8, 0.048)
	theme.bar_count = 10
	theme.chords = [0, 0, 0, -1, -1, 3, 3, -3, -3, 0]
	var ground: MusicPart = (
		MusicBook
		. part(
			&"pad",
			0,
			0.22,
			[
				"0+4+8 -*",
				"- -*",
				"0+4+9 -*",
				"-1+3+8 -*",
				"- -*",
				"3+7+12 -*",
				"- -*",
				"-3+4+8 -*",
				"- -*",
				"0+4+7 -*",
			]
		)
		. placed(0.0, 1.0)
		. wet(0.45)
	)
	var low: MusicPart = (
		MusicBook.part(&"bow", 0, 0.24, ["0 -*", "- - - - . . . .", ""]).chordal().wet(0.3)
	)
	var tune: MusicPart = (
		MusicBook
		. part(
			&"kalimba",
			2,
			0.52,
			[
				"7 - - 4 - - - -",
				"2 - - - 3 - - -",
				"",
				"7 - - 4 - - - -",
				"1 - - - 2 - - -",
				"",
				"",
				"9 - - 7 - - - -",
				"5? - - - 4 - - -",
				"",
				". . 2 - 1 - - -",
				"0 - - - - - - -",
				"",
				"",
			]
		)
		. placed(0.2)
		. wet(0.75)
	)
	var answer: MusicPart = (
		MusicBook
		. part(
			&"bell",
			2,
			0.4,
			[
				"",
				"",
				". . . . 4 - - -",
				"",
				"",
				"8? - - - 7 - - -",
				"",
				"",
				"",
				"2? - - - - - - -",
				""
			]
		)
		. wet(0.9)
	)
	var home: MusicPart = (
		MusicBook
		. part(
			&"kalimba",
			1,
			0.4,
			[
				"0 . 4? . 7 . 4? .",
				"2 . 4? . 8 . 4? .",
				"3 . 7? . 9 . 7? .",
				"4 . 7? . 8 . 9? .",
				"7 . 4? . 2 . 4? .",
				"1 . 4? . 6 . 4? .",
				"0 . 4? . 7 . . .",
			]
		)
		. wet(0.5)
	)
	theme.layers = _layers([ground, low], [tune], 14, [answer], 11, home, 7)
	return theme


## Kiln: something heavy works far away. The tune is low now, bowed, and leans on a half tone.
static func kiln() -> MusicTheme:
	var theme: MusicTheme = _theme(2, 40, PHRYGIAN, 46.0, 2.2, 0.054)
	theme.bar_count = 8
	theme.chords = [0, 0, 1, 1, 0, 0, -1, -2]
	var ground: MusicPart = (
		MusicBook
		. part(
			&"drone",
			0,
			0.3,
			["0+4 -*", "- -*", "1+5 -*", "- -*", "0+4 -*", "- -*", "-1+3 -*", "-2+1 -*"]
		)
		. placed(0.0, 0.7)
		. wet(0.3)
	)
	var hammer: MusicPart = (
		MusicBook
		. part(&"thump", 0, 0.34, ["0 . . . . . . .", "", "", "0 . . . -4? . . .", ""])
		. placed(-0.3)
		. wet(0.8)
	)
	var tune: MusicPart = (
		MusicBook
		. part(
			&"bow",
			1,
			0.4,
			[
				"7 - - - - - 4 -",
				"- - - - 2 - - -",
				"1 - - - - - - -",
				"- - - - . . . .",
				"",
				"4 - - - - - 5 -",
				"4 - - - 1 - - -",
				"0 - - - - - - -",
				"- - - - . . . .",
				"",
				"",
				"",
			]
		)
		. placed(0.15, 0.5)
		. wet(0.5)
	)
	var answer: MusicPart = (
		MusicBook
		. part(
			&"felt",
			1,
			0.4,
			["", "1 - 0 - - - - -", "", "", "", ". . . . 5? - 4 -", "- - - - . . . .", "", ""]
		)
		. wet(0.7)
	)
	var home: MusicPart = (
		MusicBook
		. part(
			&"marimba",
			1,
			0.5,
			[
				"0 . 4? . 7 . 4? .",
				"1 . 5? . 8 . 5? .",
				"2 . 4? . 7 . 9? .",
				"1 . 4? . 6 . 4? .",
				"0 . 4? . 7 . . .",
			]
		)
		. wet(0.5)
	)
	theme.layers = _layers([ground, hammer], [tune], 12, [answer], 9, home, 5)
	return theme


## Vault: iron that remembers being struck. From B the long way down of the tune is a tritone,
## and nobody can say any more where home is.
static func vault() -> MusicTheme:
	var theme: MusicTheme = _theme(3, 35, LOCRIAN, 44.0, 3.4, 0.052)
	theme.bar_count = 9
	theme.chords = [0, 0, 0, 1, 1, 1, -2, -2, -2]
	var ground: MusicPart = (
		MusicBook
		. part(
			&"drone",
			0,
			0.26,
			[
				"0+4 -*",
				"- -*",
				"- -*",
				"1+5 -*",
				"- -*",
				"- -*",
				"-2+2 -*",
				"- -*",
				"- -*",
			]
		)
		. placed(0.0, 1.0)
		. wet(0.35)
	)
	var air: MusicPart = (
		MusicBook
		. part(&"breath", 2, 0.02, ["", "4 -*", "- - - - . . . .", "", "2 -*", "- - - - . . . ."])
		. placed(-0.2, 0.8)
		. wet(0.6)
	)
	var tune: MusicPart = (
		MusicBook
		. part(
			&"iron",
			2,
			0.4,
			[
				"7 - - - 4 - - -",
				"- - - - - - - -",
				"2 - - - 3 - - -",
				"",
				"",
				"7 - - - 4 - - -",
				"1 - - - - - - -",
				"",
				"",
				"5? - - - 3 - - -",
				"0 - - - - - - -",
				"",
				"",
			]
		)
		. placed(0.25)
		. wet(0.8)
	)
	var answer: MusicPart = (
		MusicBook
		. part(
			&"iron",
			3,
			0.7,
			["", "", ". . . 3? - - - -", "", "", "", ". 1? - - - 4? - -", "", "", ""]
		)
		. wet(0.9)
	)
	var home: MusicPart = (
		MusicBook
		. part(
			&"felt",
			1,
			0.34,
			[
				"0 - 4? - 7 - 4? -",
				"1 - 5? - 8 - 5? -",
				"3 - 5? - 9 - 7? -",
				"2 - 4? - 7 - . .",
			]
		)
		. wet(0.5)
	)
	theme.layers = _layers([ground, air], [tune], 13, [answer], 10, home, 4)
	return theme


## Living Rock: no longer a place but somebody. Breath, one long low string, and a tune that
## knows every tone of the old one and puts none of them where it was.
static func living() -> MusicTheme:
	var theme: MusicTheme = _theme(4, 31, LIVING, 40.0, 3.4, 0.052)
	theme.bar_count = 7
	theme.chords = [0, 0, -2, 1, 1, 0, 0]
	var ground: MusicPart = (
		MusicBook
		. part(
			&"bow",
			0,
			0.3,
			["0+4 -*", "- -*", "-2+1 -*", "1+5 -*", "- -*", "0+7 -*", "- - - - - - . ."]
		)
		. placed(0.0, 0.9)
		. wet(0.4)
	)
	var air: MusicPart = (
		MusicBook
		. part(
			&"breath",
			3,
			0.02,
			["0 - - - - . . .", "4 - - - - . . .", "", "1 - - - . . . .", ". . 5 - - - . ."]
		)
		. placed(0.1, 1.0)
		. wet(0.6)
	)
	var tune: MusicPart = (
		MusicBook
		. part(
			&"felt",
			2,
			0.42,
			[
				"7 - - - - - - -",
				"4 - - - - - - -",
				"1 - - - 2 - - -",
				"- - - - . . . .",
				"",
				"",
				"8 - - - 7 - - -",
				"5 - - - 4 - - -",
				"0 - - - - - - -",
				"",
				"",
			]
		)
		. placed(-0.15)
		. wet(0.8)
	)
	var answer: MusicPart = (
		MusicBook
		. part(&"bow", 2, 0.32, ["", "", "1 - - - 0 - - -", "- - - - . . . .", "", "", "", ""])
		. wet(0.8)
	)
	var home: MusicPart = (
		MusicBook
		. part(
			&"pluck",
			2,
			1.5,
			[
				"0 . 4? . 7 . 4? .",
				"1 . 4? . 8 . 7? .",
				"3 . 4? . 7 . 5? .",
				"-2 . 1? . 5 . 8? .",
				"1 . 4? . 7 . . .",
				"0 . 4? . 7 . . .",
			]
		)
		. wet(0.5)
	)
	theme.layers = _layers([ground, air], [tune], 11, [answer], 8, home, 6)
	return theme
