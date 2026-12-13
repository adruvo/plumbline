class_name TilePalette
extends RefCounted
## The colors the tiles are painted with, from shadow to highlight.

const RAMPS: Dictionary[int, Array] = {
	Tiles.DIRT: ["3d2a20", "573b2a", "734f37", "906747", "b0845c"],
	Tiles.STONE: ["3a3d4a", "4f5363", "676c80", "858ba1", "a9b0c5"],
	Tiles.SHALE: ["1b3944", "275461", "367381", "4b97a2", "74c2c4"],
	Tiles.HARDROCK: ["351f4b", "4d2e6a", "6a418c", "8b5baf", "b584d4"],
	Tiles.BEDROCK: ["0f1016", "161821", "1e212d", "282c3c", "353a4e"],
	Tiles.BOULDER: ["3d3b3a", "55524e", "726d66", "918a80", "b0a899"],
	Tiles.EMBER: ["140b0c", "1f1012", "2e1614", "431c16", "5c2417"],
	Tiles.SEAL: ["14201f", "1c302e", "274541", "345c56", "44776f"],
	Tiles.BASALT: ["1e171c", "33262d", "4b383e", "684e51", "8a6a66"],
	Tiles.OBSIDIAN: ["0c0b14", "1a1728", "2d2844", "51487a", "a79ce0"],
	Tiles.HOTROCK: ["3a120e", "5c1d12", "8c3114", "c9551b", "ff9a3d"],
	Tiles.SLAG: ["2b2725", "403935", "594f48", "76695d", "978877"],
	Tiles.VENT: ["1e171c", "33262d", "5a4a3c", "8f7a4c", "d8c277"],
	Tiles.TIMBER: ["2e1c12", "4a2e1c", "6b4426", "8c5d35", "ad7c4b"],
	Tiles.GATE: ["1f1513", "3a2620", "5c3b2c", "7d523a", "a8734c"],
	Tiles.CRYSTAL: ["3a1f5e", "6b3aa8", "a866e0", "e3a5ff", "fdeaff"],
	Tiles.MAGMA: ["3a120e", "7a2410", "d9541a", "ff9a3d", "ffe08a"],
}
const ORE_COLORS: Array[Array] = [
	["7d3a1c", "c8672f", "f0a25a", "ffd9a8"],
	["6a7686", "a9b6c6", "dfe7f0", "ffffff"],
	["8f6410", "d9a31f", "f7d14a", "fff6b8"],
	["1b3a8f", "2f66d9", "6aa4ff", "c9e2ff"],
	["5b2896", "a04fe0", "d99aff", "f7e6ff"],
	["9c1f3a", "ff4f5e", "ffa08a", "e8fff4"],
	["a86a08", "ffc21f", "fff07a", "ffffff"],
]
const ORE_HOSTS: PackedInt32Array = [
	Tiles.DIRT, Tiles.STONE, Tiles.SHALE, Tiles.SHALE, Tiles.HARDROCK, Tiles.BASALT, Tiles.OBSIDIAN
]
## Tints of the wavy strata that run through the whole mine, one per band.
const STRATA: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.86, 0.84, 0.86),
	Color(1.0, 0.95, 0.88),
	Color(0.8, 0.84, 0.9),
	Color(0.94, 0.96, 1.0),
	Color(0.9, 0.84, 0.78),
]
