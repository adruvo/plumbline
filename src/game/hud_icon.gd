class_name HudIcon
extends Control
## Small pictograms for the HUD and the shop, drawn in code on an 8x8 grid of chunky
## pixels so they match the world.

enum Kind {
	COIN,
	AIR,
	CABLE,
	BAG,
	PITON,
	DYNAMITE,
	RELIC,
	HEAT,
	CHECK,
	LOCK,
	FRAY,
	SHIFT,
	CAVERN,
	PLATE,
	WATER,
	MAGNET,
	LIVING,
	DRILL,
	LAMP,
	WINCH,
	GREASE,
	BOOTS,
	SCANNER,
	SHEATH,
	BEACON,
	SURVEY,
	RUNNER,
	FORK
}

const ROWS: Dictionary[int, Array] = {
	Kind.COIN:
	[
		".aaaa...",
		"aabbaa..",
		"abaaba..",
		"abaaba..",
		"abaaba..",
		"aabbaa..",
		".aaaa...",
		"........"
	],
	Kind.AIR:
	[
		"..bb....",
		".aaaa...",
		".abba...",
		".abba...",
		".aaaa...",
		".aaaa...",
		".aaaa...",
		"........"
	],
	Kind.CABLE:
	[
		"...a....",
		"...a....",
		"..aba...",
		".ab.ba..",
		".a...a..",
		".ab.ba..",
		"..aaa...",
		"........"
	],
	Kind.BAG:
	[
		"..b.b...",
		"...b....",
		"..aaa...",
		".aaaaa..",
		".aabaa..",
		".aaaaa..",
		"..aaa...",
		"........"
	],
	Kind.PITON:
	[
		".bbbbb..",
		"...a....",
		"...a....",
		"...a....",
		"...a....",
		"...a....",
		"...a....",
		"........"
	],
	Kind.DYNAMITE:
	[
		"....b...",
		"...b....",
		"..aaa...",
		"..aaa...",
		"..bbb...",
		"..aaa...",
		"..aaa...",
		"........"
	],
	Kind.RELIC:
	[
		"...b....",
		"..bab...",
		".baaab..",
		"baaaaab.",
		".baaab..",
		"..bab...",
		"...b....",
		"........"
	],
	Kind.HEAT:
	[
		"...a....",
		"..aa....",
		"..aba...",
		".aabaa..",
		".abbba..",
		".abbba..",
		"..aaa...",
		"........"
	],
	Kind.FRAY:
	[
		"..a.....",
		"..ab....",
		"...a....",
		".b.a.b..",
		"..bab...",
		"...a....",
		"...a....",
		"........"
	],
	Kind.SHIFT:
	[
		"...a....",
		"..aaa...",
		".aabaa..",
		"aab.baa.",
		"ab...ba.",
		"........",
		"........",
		"........"
	],
	Kind.CAVERN:
	[
		"aaaaaaa.",
		"aa...aa.",
		"a..b..a.",
		"a..b..a.",
		"a.bbb.a.",
		"aa.b.aa.",
		"aaaaaaa.",
		"........"
	],
	Kind.PLATE:
	[
		"aaaa..a.",
		"bbbb..b.",
		"........",
		"a..aaaa.",
		"b..bbbb.",
		"........",
		"aaa..aa.",
		"........"
	],
	Kind.WATER:
	[
		"...a....",
		"...a....",
		"..aaa...",
		".aabaa..",
		".abaaa..",
		".aaaaa..",
		"..aaa...",
		"........"
	],
	Kind.MAGNET:
	[
		".aa.aa..",
		".bb.bb..",
		".aa.aa..",
		".aa.aa..",
		".aaaaa..",
		"..aaa...",
		"........",
		"........"
	],
	Kind.LIVING:
	[
		"........",
		".aa.aa..",
		"abaaaaa.",
		"aaaaaaa.",
		".aaaaa..",
		"..aaa...",
		"...a....",
		"........"
	],
	Kind.CHECK:
	[
		"........",
		".....aa.",
		"....aa..",
		"aa.aa...",
		"aaaa....",
		".aa.....",
		"........",
		"........"
	],
	Kind.LOCK:
	[
		"..aaa...",
		".a...a..",
		".a...a..",
		".bbbbb..",
		".bbabb..",
		".bbabb..",
		".bbbbb..",
		"........"
	],
	Kind.DRILL:
	[
		"..bbb...",
		"..bbb...",
		".aaaaa..",
		".abaaa..",
		"..abaa..",
		"..aaba..",
		"...aa...",
		"...a...."
	],
	Kind.LAMP:
	[
		"........",
		"...b....",
		"..aba...",
		".aaaaa..",
		".aaaaa..",
		"aaaaaaa.",
		"........",
		"........"
	],
	Kind.WINCH:
	[
		"aaaaaaa.",
		"abbbbba.",
		"aaaaaaa.",
		"abbbbba.",
		"aaaaaaa.",
		"a.....a.",
		"a.....a.",
		"........"
	],
	Kind.GREASE:
	[
		"...a....",
		"...a....",
		"..aaa...",
		".aaaaa..",
		".abaaa..",
		".aabaa..",
		"..aaa...",
		"........"
	],
	Kind.BOOTS:
	[
		".aaa....",
		".aaa....",
		".aaa....",
		".aaaaa..",
		"aaaaaaa.",
		"b.b.b.b.",
		"........",
		"........"
	],
	Kind.SCANNER:
	[
		".aaaaa..",
		"a.....a.",
		"a..b..a.",
		"a.bbb.a.",
		"a..b..a.",
		"a.....a.",
		".aaaaa..",
		"........"
	],
	Kind.SHEATH:
	[
		"aaaaaaa.",
		"abbbbba.",
		"abbbbba.",
		"abbbbba.",
		".abbba..",
		"..aba...",
		"...a....",
		"........"
	],
	Kind.BEACON:
	[
		"b..b..b.",
		".b.b.b..",
		"..aaa...",
		".aabaa..",
		".aaaaa..",
		"aaaaaaa.",
		"........",
		"........"
	],
	Kind.SURVEY:
	[
		"aaaaaaa.",
		"abaaaaa.",
		"aabaaaa.",
		"aaabbaa.",
		"aaaaaba.",
		"aaaabba.",
		"........",
		"........"
	],
	Kind.RUNNER:
	[
		"...b....",
		"..bbb...",
		".b.b.b..",
		"aaaaaaa.",
		"abaaaba.",
		"aaaaaaa.",
		".aaaaa..",
		"........"
	],
	Kind.FORK:
	[
		".a...a..",
		".a...ab.",
		".a...a.b",
		".aa.aab.",
		"..aaa...",
		"...a....",
		"...a....",
		"........"
	],
}
const COLORS: Dictionary[int, Array] = {
	Kind.COIN: ["ffd66b", "b8862b"],
	Kind.AIR: ["6fd3ff", "d8f3ff"],
	Kind.CABLE: ["9be8d6", "ffd66b"],
	Kind.BAG: ["b0703c", "f0a25a"],
	Kind.PITON: ["c3ccd6", "ffd66b"],
	Kind.DYNAMITE: ["d8383c", "ffe38a"],
	Kind.RELIC: ["5fd6b5", "e9fff8"],
	Kind.HEAT: ["ff7a1e", "ffe08a"],
	Kind.FRAY: ["dfb574", "fff0c8"],
	Kind.SHIFT: ["ff8a3c", "ffd66b"],
	Kind.CAVERN: ["7a6656", "f4e9d8"],
	Kind.PLATE: ["b3a391", "7a6656"],
	Kind.WATER: ["3f9fd0", "bfe6ff"],
	Kind.MAGNET: ["a99aff", "f4e9d8"],
	Kind.LIVING: ["e0688a", "ffd0d8"],
	Kind.CHECK: ["5fd6b5", "e9fff8"],
	Kind.LOCK: ["b3a391", "7a6656"],
	Kind.DRILL: ["c3ccd6", "6e7884"],
	Kind.LAMP: ["e8b04a", "fff3c4"],
	Kind.WINCH: ["a8754a", "9be8d6"],
	Kind.GREASE: ["c9a14a", "fff0c8"],
	Kind.BOOTS: ["8a5a3c", "c3ccd6"],
	Kind.SCANNER: ["6fd3ff", "ffd66b"],
	Kind.SHEATH: ["a9b4bf", "66707e"],
	Kind.BEACON: ["d8383c", "ffe38a"],
	Kind.SURVEY: ["dfb574", "d8383c"],
	Kind.RUNNER: ["b0703c", "9be8d6"],
	Kind.FORK: ["d6dee6", "7fd0ff"],
}

## The picture of each upgrade in the shop.
const UPGRADES: Dictionary[StringName, Kind] = {
	&"cable": Kind.CABLE,
	&"drill": Kind.DRILL,
	&"tank": Kind.AIR,
	&"bag": Kind.BAG,
	&"lamp": Kind.LAMP,
	&"winch": Kind.WINCH,
	&"grease": Kind.GREASE,
	&"boots": Kind.BOOTS,
	&"pitons": Kind.PITON,
	&"dynamite": Kind.DYNAMITE,
	&"scanner": Kind.SCANNER,
	&"sheath": Kind.SHEATH,
	&"jacket": Kind.HEAT,
	&"beacon": Kind.BEACON,
	&"survey": Kind.SURVEY,
	&"runner": Kind.RUNNER,
	&"fork": Kind.FORK,
}

var kind: Kind = Kind.COIN


static func create(icon: Kind, pixels: float = 36.0) -> HudIcon:
	var node: HudIcon = HudIcon.new()
	node.kind = icon
	node.custom_minimum_size = Vector2(pixels, pixels)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	var rows: Array = ROWS[kind]
	var colors: Array = COLORS[kind]
	var step: float = floorf(minf(size.x, size.y) / 7.0)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var mark: String = row[x]
			if mark == ".":
				continue
			var color: Color = Color(str(colors[0 if mark == "a" else 1]))
			draw_rect(Rect2(float(x) * step, float(y) * step, step, step), color)
