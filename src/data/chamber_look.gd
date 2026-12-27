class_name ChamberLook
extends RefCounted
## What the chamber of every heart is made of, in the order of HeartTable: the skin round it, the
## wall behind it from shadow to light, the vessels and the light that runs in them, and the thing
## that stands in it. No rule hangs on any of it. The hue of the skin is never that of the wall.

## The skin of the chamber is dyed in this.
const SKINS: PackedColorArray = [
	Color("ff3c4c"),
	Color("8cc8f4"),
	Color("e4c062"),
	Color("48d0c0"),
	Color("a890f8"),
	Color("ff7828"),
	Color("98d858"),
]
const WALLS: Array[Array] = [
	["1a0a1c", "2c1230", "431c46", "5c2a5c", "7a3c74"],
	["141230", "221f4c", "35326c", "4c4a8c", "6a6cae"],
	["12201f", "1d3230", "2d4744", "41605a", "5c7e74"],
	["08182e", "0e2848", "163c66", "205484", "3474a4"],
	["1c2228", "2c343c", "404c54", "586870", "768a90"],
	["1c0a10", "36101a", "581a20", "862c20", "bc4c20"],
	["1c1630", "2c2246", "40325e", "584878", "746296"],
]
const VESSELS: Array[Array] = [
	["2e0a1c", "6a1630", "a82a3e", "dd5650", "ff9a80"],
	["1a2c4c", "2c5080", "4c80b4", "80b4e0", "c4e8ff"],
	["3a2010", "6c4020", "a06a34", "d09a54", "f4cc88"],
	["083434", "10585a", "1c8884", "44bcac", "98ecd4"],
	["22184c", "3c2c80", "6048b4", "8c74e0", "c4b0ff"],
	["1c0c0c", "38181a", "5c2a22", "8c4428", "cc7034"],
	["1c300c", "345418", "547e24", "80ac38", "bce470"],
]
## The light that runs along the vessels.
const PULSES: PackedColorArray = [
	Color(1.0, 0.32, 0.26),
	Color(0.46, 0.74, 1.0),
	Color(1.0, 0.70, 0.34),
	Color(0.26, 0.92, 0.84),
	Color(0.62, 0.50, 1.0),
	Color(1.0, 0.54, 0.16),
	Color(0.62, 0.94, 0.34),
]
## Which of the vessels of HeartRoomArt a chamber has: the thing in it needs its place.
const TIED: Array[Array] = [
	[0, 1, 2, 3, 4, 5, 6, 7, 8],
	[2, 3, 4, 6, 8],
	[2, 3, 4, 6, 8],
	[3, 4, 6, 8],
	[5, 6, 7, 8],
	[1, 2, 3, 7, 8],
	[1, 2, 3, 7, 8],
]


## The middle color of the vessels, for the ones that tear.
static func vein(nature: int) -> Color:
	var code: String = VESSELS[nature][2]
	return Color(code)


static func ramp(colors: Array) -> PackedColorArray:
	var made: PackedColorArray = PackedColorArray()
	for code: String in colors:
		made.append(Color(code))
	return made
