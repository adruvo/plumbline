class_name TilePalette
extends RefCounted
## The colors the tiles are painted with, from shadow to highlight.

const RAMPS: Dictionary[int, Array] = {
	Tiles.DIRT: ["3d2a20", "573b2a", "734f37", "906747", "b0845c"],
	Tiles.STONE: ["3a3d4a", "4f5363", "676c80", "858ba1", "a9b0c5"],
	Tiles.SHALE: ["1b3944", "275461", "367381", "4b97a2", "74c2c4"],
	Tiles.HARDROCK: ["351f4b", "4d2e6a", "6a418c", "8b5baf", "b584d4"],
	Tiles.BEDROCK: ["171a26", "272c3d", "363d54", "48516c", "5f6a89"],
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
	Tiles.CRYSTAL: ["2c1c48", "50308a", "8454c2", "b68ae2", "ead4ff"],
	Tiles.MAGMA: ["3a120e", "7a2410", "d9541a", "ff9a3d", "ffe08a"],
	Tiles.FERRITE: ["161c27", "25303f", "394a5c", "57707f", "86a3ad"],
	Tiles.STEELROCK: ["1c2030", "343b55", "525d80", "7f8db5", "c4cfee"],
	Tiles.RUST: ["2a1613", "4a251a", "70391f", "985329", "c58144"],
	Tiles.MAGNET: ["0b0a14", "171430", "2c2358", "4c3a94", "8f78e6"],
	Tiles.SPARK: ["161c27", "25303f", "394a5c", "7df9ff", "e9ffff"],
	Tiles.PULSE: ["1a1210", "5a3420", "a8612c", "e09a4c", "ffd9a0"],
	Tiles.BONE: ["33202b", "573a45", "86605f", "b48d82", "e0c3b0"],
	Tiles.SINEW: ["26101a", "4a1b2b", "76303f", "a54c55", "d88a80"],
	Tiles.MARROW: ["3a1522", "66232f", "96403e", "c4704f", "efae7e"],
	Tiles.BUD: ["3a1230", "6a2448", "a63f64", "dc6f82", "ffc0aa"],
	Tiles.GLAND: ["26330f", "48631a", "7a9a24", "b6d93a", "f0ff9a"],
	Tiles.CAUL: ["1c0a18", "3a1230", "631f4a", "943866", "d06a8a"],
	Tiles.NEST: ["120a06", "2c1a0e", "4d2f18", "74502c", "b48a54"],
	Tiles.LOCK: ["0c0f1a", "1a2036", "2d3557", "46527f", "6f80b8"],
}
const ORE_COLORS: Array[Array] = [
	["7d3a1c", "c8672f", "f0a25a", "ffd9a8"],
	["6a7686", "a9b6c6", "dfe7f0", "ffffff"],
	["8f6410", "d9a31f", "f7d14a", "fff6b8"],
	["1b3a8f", "2f66d9", "6aa4ff", "c9e2ff"],
	["5b2896", "a04fe0", "d99aff", "f7e6ff"],
	["9c1f3a", "ff4f5e", "ffa08a", "e8fff4"],
	["a86a08", "ffc21f", "fff07a", "ffffff"],
	["4a6f92", "9fd4f2", "e2f8ff", "ffffff"],
	["12714a", "2fe08a", "a8ffc8", "ffd2f4"],
	["8c7fa6", "dcd2ee", "fff6ff", "ffffff"],
	["9a3a08", "ff8a1c", "ffd05a", "fff6c8"],
]
const ORE_HOSTS: PackedInt32Array = [
	Tiles.DIRT,
	Tiles.STONE,
	Tiles.SHALE,
	Tiles.SHALE,
	Tiles.HARDROCK,
	Tiles.BASALT,
	Tiles.OBSIDIAN,
	Tiles.FERRITE,
	Tiles.STEELROCK,
	Tiles.BONE,
	Tiles.SINEW
]
## The wall behind the tunnels, one hue per layer (TileAtlas.BACKS): cool behind warm rock,
## warm behind cool rock.
const BACK_HUES: Array[Color] = [
	Color("2b3440"),
	Color("332a3c"),
	Color("20303a"),
	Color("1d323c"),
	Color("2b2528"),
	Color("1c3038"),
]
