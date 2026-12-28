class_name RoomTable
extends RefCounted
## Set-piece rooms the generator puts into the mine, drawn as text.
##
## #  the rock that is there anyway     .  open        W  timber      B  bedrock
## O  boulder   C  crystal   H  hot rock   V  steam vent   R  relic chest
## a  good ore of the layer   b  best ore of the layer   L  a pile of ore on the floor
## M  magnet rock   S  spark vein   P  pulse stone   N  sinew   G  gland   v  valve
## E  nest of grubs   K  old bone   D  skin over a hole, see MineFork
## w  water   x  the room's item   y  its second item   s  strongbox when a contract asks

## Things lying in rooms that the miner picks up by walking over them.
## MAP to GARDENER belong to the trips, see TripDealer, and BELL to LANTERN to jobs, see JobRules.
enum Item {
	AIR,
	SPARE_CABLE,
	DYNAMITE,
	STRONGBOX,
	HEART,
	PITONS,
	PATCH,
	MAP,
	CHEST,
	MAN,
	VEIN,
	SMITH,
	CANARY,
	STAR,
	SCHOLAR,
	ENGINE,
	LETTER,
	STOKER,
	CRUCIBLE,
	HERMIT,
	CLOCK,
	GARDENER,
	CURIO,
	RUNNER,
	FORK,
	PACK,
	BELL,
	RATTLE,
	LANTERN,
	IRONS,
	HALF,
}

const CAMP: int = 0
const LOST: int = 1
const FLOODED: int = 2
const WINCH: int = 3
const ROCKFALL: int = 4
const CRYSTAL: int = 5
const SHRINE: int = 6
const FURNACE: int = 7
const VAULT: int = 8
const COILS: int = 9
const CAGE: int = 10
const DEPOT: int = 11
const BELLOWS: int = 12
const COMPASS: int = 13
const RIBCAGE: int = 14
const VALVES: int = 15
## The rooms NatureGenerator adds to every mine but the old contracts.
const SHAFT: int = 16
const PINS: int = 17
const REPAIR: int = 18
const CHIMNEY: int = 19
const BASIN: int = 20
const SLALOM: int = 21
const LIFT: int = 22
const GARDEN: int = 23
const THROAT: int = 24
## The rooms of the first trips. No generator picks them, TripDealer lays them out.
const KEEPSAKE: int = 25
const HEAVY: int = 26
const TRAPPED: int = 27
const VEIN: int = 28
## The rooms of the trips after them. No generator picks them either, TripDealer lays them out.
const SMITHY: int = 29
const LAMPROOM: int = 30
const CRATER: int = 31
const STUDY: int = 32
const RAILS: int = 33
const SKULL: int = 34
const SHED: int = 35
const GRAVE: int = 36
const CELLAR: int = 37
const CHOIR: int = 38
const STOKEHOLE: int = 39
const FOUNDRY: int = 40
const HERMITAGE: int = 41
const CYST: int = 42
const CLOCKWORK: int = 43
const ORRERY: int = 44
const ARBOR: int = 45
const GALLERY: int = 46
## The rooms TopsoilGenerator lays into the first two layers.
const SPRING: int = 47
const HEADING: int = 48
const GEODE: int = 49
const MUSHROOMS: int = 50
const WELL: int = 51
const HULL: int = 52
const GLOWWORMS: int = 53
const WHALE: int = 54
## More ore than a bag holds, and ore behind a drumskin: made for the runner and for the tuning
## fork, see VerbGenerator. The other two are where the miner finds them, see TripDealer.
const BUNKER: int = 55
const DRUM: int = 56
const HOIST: int = 57
const BELFRY: int = 58
## Where the last endless descent of this miner ended, see EndlessRules.
const LAST_LAMP: int = 59
## What the jobs of the board need, see JobRules: a trap, the pit of a mill wheel, a lake over it.
const TRAP: int = 60
const WHEEL: int = 61
const LAKE: int = 62
## Where an eel lives, right across the way, over a hole that its water can run out into, and a
## puddle for whoever has a salamander on his cable.
const POOL: int = 63
const PUDDLE: int = 64
## The pool of an eel he knows: nothing under it, the water comes down his shaft with him.
const TARN: int = 65
## The gallery of the old line, see RigFinds.
const OLD_LINE: int = 66
## The lodes, see RigLodes: a lump too heavy to carry in every layer from the second on, and a
## gallery with more ore than a bag holds.
const SUMP: int = 67
const FURNACE_NEST: int = 68
const COIL_PIT: int = 69
const GULLET: int = 70
const SEAM: int = 71
## The places of the journeys, see Journey.
const GULF: int = 72
const CLOCK: int = 73
const SCALES: int = 74
const BALANCE: int = 75
const BELLS: int = 76
const PIT: int = 77
const STONES: int = 78
const TUB: int = 79
const TWINS: int = 80
const TIDE: int = 81
const LOCKS: int = 82
const LANES: int = 83
const LANES_THREE: int = 84
const LANES_TURN: int = 85
const CRANE: int = 86
const MOULD: int = 87
const COLD: int = 88
const CHAIN: int = 89
const SMELTER: int = 90
const TIMPANI: int = 91
const TRIO: int = 92
const PACE: int = 93
const EAR: int = 94
const COUNT: int = 95
## Rooms laid out late whose water is real.
const WET: PackedInt32Array = [LAKE, POOL, PUDDLE, TARN]

const IDS: PackedStringArray = [
	"camp",
	"lost",
	"flooded",
	"winch",
	"rockfall",
	"crystal",
	"shrine",
	"furnace",
	"vault",
	"coils",
	"cage",
	"depot",
	"bellows",
	"compass",
	"ribcage",
	"valves",
	"shaft",
	"pins",
	"repair",
	"chimney",
	"basin",
	"slalom",
	"lift",
	"garden",
	"throat",
	"keepsake",
	"heavy",
	"trapped",
	"vein",
	"smithy",
	"lamproom",
	"crater",
	"study",
	"rails",
	"skull",
	"shed",
	"grave",
	"cellar",
	"choir",
	"stokehole",
	"foundry",
	"hermitage",
	"cyst",
	"clockwork",
	"orrery",
	"arbor",
	"gallery",
	"spring",
	"heading",
	"geode",
	"mushrooms",
	"well",
	"hull",
	"glowworms",
	"whale",
	"bunker",
	"drum",
	"hoist",
	"belfry",
	"last_lamp",
	"trap",
	"wheel",
	"lake",
	"pool",
	"puddle",
	"tarn",
	"old_line",
	"sump",
	"furnace_nest",
	"coil_pit",
	"gullet",
	"seam",
	"gulf",
	"clock",
	"scales",
	"balance",
	"bells",
	"pit",
	"stones",
	"tub",
	"twins",
	"tide",
	"locks",
	"lanes",
	"lanes_three",
	"lanes_turn",
	"crane",
	"mould",
	"cold",
	"chain",
	"smelter",
	"timpani",
	"trio",
	"pace",
	"ear"
]

const SHAPES: Array[Array] = [
	["WWWWWWW", "W.....W", ".x...y.", "WWWWWWW"],
	["#BBBBB#", ".....LB", ".s...LB", "#BBBBB#"],
	["#wwww#", "wwwbww", "wawwaw", "#wwww#"],
	["WWWWWWW", "W.....W", "...x...", "WWWWWWW"],
	["#OOO#", "#OOO#", "#bab#", "#aba#"],
	["#OCCOCO#", "CC....CC", "C......C", "bC.aa.Cb", "#CCCCCC#"],
	["BBBBBBB", "BR....B", "BBBBB.B", "B.....B", "B.BBBBB", "B......", "BBBBBBB"],
	["HHHHHHH", "H.V.V.H", "H.....H", "Hba.abH", "HHH.HHH", "###.###"],
	["MMMMMMM", "MbabaaM", "M.....M", "M.....M", "MMM.MMM"],
	["##baab##", "P......P", "P......P", "##abba##"],
	["SSSSSSS", "S.....S", "S..R..S", "S.....S", "SSS.SSS"],
	["WWWWWWWW", "W.LL.x.W", "........", "WWWWWWWW"],
	["BVB.BVB", "Bb...bB", "Ba...aB", "...x...", "Ba...aB", "Bb...bB", "BVB.BVB"],
	["###P###", "#.....#", "#.b.b.#", "P..R..P", "#.b.b.#", "#.....#", "###P###"],
	["N.N.N.N", "N.N.N.N", "N.N.N.N", ".......", "N.aba.N", "NNNNNNN"],
	["NNNvNNN", "N.....N", "Na.x.aN", "GLb.bLG", "N.....N", "NNNvNNN"],
	["W...W", "W...W", "a...a", "W...W", "W...W", "a...a", "W...W", "W...W", "#.L.#"],
	[
		"B.BBBBBB",
		"B.B...xB",
		"B.B.BBBB",
		"B.B.BabB",
		"B...B..B",
		"BBB.BB.B",
		"BBB....B",
		"BBBBBBBB"
	],
	["WWWWWWW", "W..E..W", "W.WWW.W", "..WyW..", "WWWxWWW"],
	["#H.H#", "#H.H#", "#H.H#", "aH.Ha", "#H.H#", "#H.H#", "bH.Hb", "#...#", "#bLb#"],
	["#.....#", "#.....#", "Hw.x.wH", "HwwwwwH", "HwbwbwH", "#######"],
	[".......", "MM.....", ".......", ".....MM", ".......", "MM.....", "..b.b..", "#aa.aa#"],
	["##P##", "B...B", "B...B", "B...B", "Bx..B", "B..bB", "B.b.B", "BB.BB"],
	["N.....N", "..G.G..", ".a...a.", "..b.b..", ".a...a.", "..G.G..", "N.....N"],
	["NNvNN", "Na.aN", "NN.NN", "Nb.bN", "NNvNN", "Na.aN", "NNxNN", "N...N"],
	["WWWWW", "W...a", "..x..", "WWWWW"],
	["#BBB#", "..x..", "#BBB#"],
	["WWWWW", "W...W", "W.x.W", "WWWWW"],
	["#N#N#", "#...#", "..x..", "#...#", "#N#N#"],
	["WWWWWW", "W....W", "..x...", "WWWWWW"],
	["WWWWW", "W....", "W.x..", "WWWWW"],
	["##.##", "#...#", "..x..", "#a.a#"],
	["#CCC#", "C...C", "..x..", "WWWWW"],
	["#WW#WW#WW#", "..........", "...LL.....", "WWWWWWWWWW"],
	[
		"#KKKKKK#",
		"KKKKKKKK",
		"KaaKKaaK",
		"K..KK..K",
		"...KK...",
		"KKK..KKK",
		"#K.KK.K#",
	],
	["WWWWWW", "W....W", "..x..W", "WW##WW"],
	["#BBB#", "B...B", "..x..", "#BBB#"],
	["WWWWWWW", "WLL.E.W", "W..WWWW", "WLL....", "WWWWWWW"],
	["#C#C#C#", "C.....C", ".......", "C..a..C", "#CaCaC#"],
	["WWWWWW", "......", "..x...", "W#WW#W"],
	["BBB.BBB", "B.....B", "...x...", "B.....B", "BBB.BBB"],
	["MWWWWM", "W....W", "..x...", "WWWWWW"],
	["#NNNNN#", "NN.b.NN", "N.....N", ".......", "N.....N", "NNa.aNN", "#NNNNN#"],
	["BWWWWB", "W....W", "..x...", "WWWWWW"],
	["#MMMMM#", "M.....M", ".......", ".......", "M.....M", "#MabaM#"],
	["#NNNN#", "N....N", "..x...", "#N##N#"],
	["KKKKKKKK", "........", "........", "KKaKKbKK"],
	["##...##", ".......", "#wwwww#", "##www##"],
	["WWWWWWWWW", ".........", "...L.....", "#########"],
	["#CCCC#", "C....C", "C....C", "Ca..aC", "#CCCC#"],
	["##....##", "........", "........", "#..##..#"],
	["#...#", "#...#", "#...#", "#...#", "#www#", "#www#"],
	["W.......W", "WW.....WW", "#W..L..W#", "##WWWWW##"],
	["##.....##", ".........", ".........", "#wwwwwww#", "##wwwww##"],
	["..........", "..........", "..........", "..........", "##a####a##"],
	["WWWWWWWW", "WLLLLLLW", "WLLLLLL.", "WWWWWWWW"],
	["#NDDDN#", "N.....N", "N.LLL.N", "NbbbbbN", "#NNNNN#"],
	["WWWWWWW", "WLLLL.W", "WLL.x..", "WWWWWWW"],
	["#NNNNNNN#", "N...NbbbN", "..x.DbbbN", "NNNNNNNNN"],
	["##OOO##", "......#", "...x..#", "#######"],
	["#.....#", "...x...", "#######"],
	[".....", "W...W", "WWxWW", "#WWW#"],
	["#wwwww#", "#wwwww#", "#######"],
	["#.....#", "#wwwww#", "#wwwww#", "###a###", "#.....#", "#b...b#"],
	["##...##", "#.....#", "#wwwww#", "#######"],
	["#.....#", "#wwwww#", "#wwwww#", "##bwa##"],
	["W.WWW", "W...W", "WWW.W", "W...W", "WxWWW", "WWWWW"],
	["B.BBBB", "B....B", "BBBB.B", "B....B", "B.BBBB", "B...BB", "BBBBBB"],
	["B.BBBBB", "B....BB", "BHB..BB", "BBBB.HB", "BH...BB", "BB.BBBB", "BBBBBBB"],
	["BBBBB.B", "B.....B", "B.BMBBB", "B....MB", "BBBB.BB", "BM...BB", "BBBBBBB"],
	["BBvBBBB", "B....GB", "BBBB.BB", "BG...BB", "BB.BBBB", "BB..BBB", "BBBBBBB"],
	["B.BBBBBBB", "B..aaabbB", "BB.aaaabB", "BB....abB", "Baaa.aabB", "Bbaa.aaaB", "BBBBBBBBB"],
	JourneyShapes.GULF,
	JourneyShapes.CLOCK,
	JourneyShapes.SCALES,
	JourneyShapes.BALANCE,
	JourneyShapes.BELLS,
	JourneyShapes.PIT,
	JourneyShapes.SCALES,
	JourneyShapes.WATER_TUB,
	JourneyShapes.TWIN_TUBS,
	JourneyShapes.TIDE_TUB,
	JourneyShapes.LOCKS,
	JourneyShapes.LANES,
	JourneyShapes.LANES_THREE,
	JourneyShapes.LANES_TURN,
	JourneyShapes.CRANE,
	JourneyShapesDeep.MOULD,
	JourneyShapesDeep.COLD,
	JourneyShapesDeep.CHAIN,
	JourneyShapesDeep.SMELTER,
	JourneyShapesDeep.TIMPANI,
	JourneyShapesDeep.TRIO,
	JourneyShapesDeep.PACE,
	JourneyShapesDeep.EAR,
]
## Tile of every mark that is the same in all layers.
const MARKS: Dictionary[String, int] = {
	"W": Tiles.TIMBER,
	"B": Tiles.BEDROCK,
	"O": Tiles.BOULDER,
	"C": Tiles.CRYSTAL,
	"H": Tiles.HOTROCK,
	"V": Tiles.VENT,
	"R": Tiles.RELIC,
	"M": Tiles.MAGNET,
	"S": Tiles.SPARK,
	"P": Tiles.PULSE,
	"N": Tiles.SINEW,
	"G": Tiles.GLAND,
	"E": Tiles.NEST,
	"K": Tiles.BONE,
	"D": Tiles.SKIN,
}
## Item of the x and y marks of the rooms that have some, -1 for none.
const ITEMS: Dictionary[int, Vector2i] = {
	CAMP: Vector2i(Item.AIR, Item.DYNAMITE),
	WINCH: Vector2i(Item.SPARE_CABLE, -1),
	DEPOT: Vector2i(Item.AIR, -1),
	BELLOWS: Vector2i(Item.AIR, -1),
	VALVES: Vector2i(Item.SPARE_CABLE, -1),
	PINS: Vector2i(Item.PITONS, -1),
	REPAIR: Vector2i(Item.PATCH, Item.AIR),
	BASIN: Vector2i(Item.AIR, -1),
	LIFT: Vector2i(Item.AIR, -1),
	THROAT: Vector2i(Item.AIR, -1),
	KEEPSAKE: Vector2i(Item.MAP, -1),
	HEAVY: Vector2i(Item.CHEST, -1),
	TRAPPED: Vector2i(Item.MAN, -1),
	VEIN: Vector2i(Item.VEIN, -1),
	SMITHY: Vector2i(Item.SMITH, -1),
	LAMPROOM: Vector2i(Item.CANARY, -1),
	CRATER: Vector2i(Item.STAR, -1),
	STUDY: Vector2i(Item.SCHOLAR, -1),
	SHED: Vector2i(Item.ENGINE, -1),
	GRAVE: Vector2i(Item.LETTER, -1),
	STOKEHOLE: Vector2i(Item.STOKER, -1),
	FOUNDRY: Vector2i(Item.CRUCIBLE, -1),
	HERMITAGE: Vector2i(Item.HERMIT, -1),
	CLOCKWORK: Vector2i(Item.CLOCK, -1),
	ARBOR: Vector2i(Item.GARDENER, -1),
	HOIST: Vector2i(Item.RUNNER, -1),
	BELFRY: Vector2i(Item.FORK, -1),
	LAST_LAMP: Vector2i(Item.PACK, -1),
	TRAP: Vector2i(Item.RATTLE, -1),
	OLD_LINE: Vector2i(Item.IRONS, -1),
	GULF: Vector2i(Item.PITONS, -1),
	BELLS: Vector2i(Item.PITONS, -1),
	PIT: Vector2i(Item.PITONS, -1),
	TUB: Vector2i(Item.PITONS, -1),
	TIDE: Vector2i(Item.PITONS, -1),
	LANES_THREE: Vector2i(Item.PITONS, -1),
}
## Rooms that may appear in layer 1 to 5. DeepGenerator adds a BELLOWS to layer 3 and a
## COMPASS to layer 4: these pools must not change, or every fixed mine would.
const BY_LAYER: Array[Array] = [
	[CAMP, LOST, FLOODED, WINCH, ROCKFALL],
	[CAMP, LOST, FLOODED, WINCH, ROCKFALL, CRYSTAL, SHRINE],
	[FURNACE, CAMP, LOST, FLOODED, WINCH, CRYSTAL, SHRINE],
	[VAULT, COILS, CAGE, DEPOT, LOST, WINCH, FLOODED],
	[RIBCAGE, VALVES, DEPOT, LOST, WINCH, FLOODED],
]
const PER_LAYER: PackedInt32Array = [2, 3, 4, 5, 4]
## Rooms NatureGenerator picks from in layer 1 to 5, and how many.
const NEW_BY_LAYER: Array[Array] = [
	[SHAFT, PINS],
	[SHAFT, PINS, REPAIR],
	[CHIMNEY, BASIN, REPAIR, PINS],
	[SLALOM, LIFT, REPAIR],
	[GARDEN, THROAT, PINS],
]
const NEW_PER_LAYER: PackedInt32Array = [1, 2, 2, 2, 2]
## The a and b ore of each layer.
const GOOD_ORE: PackedInt32Array = [
	Tiles.SILVER, Tiles.AZURITE, Tiles.OPAL, Tiles.STARIRON, Tiles.PEARL
]
const BEST_ORE: PackedInt32Array = [
	Tiles.GOLD, Tiles.STARGLASS, Tiles.SUNSTONE, Tiles.AURORITE, Tiles.ICHOR
]
## Cable a spare coil adds for the rest of the mine, in tiles.
const SPARE_CABLE: float = 8.0


static func size(kind: int) -> Vector2i:
	var rows: Array = SHAPES[kind]
	return Vector2i(str(rows[0]).length(), rows.size())


static func mark(kind: int, x: int, y: int) -> String:
	return str(SHAPES[kind][y])[x]


## What lies on the x and on the y mark of a room.
static func items(kind: int) -> Vector2i:
	return ITEMS.get(kind, Vector2i(-1, -1))


static func name_key(kind: int) -> String:
	return "ROOM_%s" % IDS[kind].to_upper()


static func text_key(kind: int) -> String:
	return "ROOM_%s_TEXT" % IDS[kind].to_upper()


## The words of an item have its name in the enum, so none can be left out.
static func item_key(item: int) -> String:
	return "ITEM_%s" % str(Item.keys()[item])
