class_name MineRows
extends RefCounted
## Where everything lies in a mine: its size, the first rows of the layers and their halls, the
## seals between them and the winches. Row 0 is the first row of ground. MineWorld hands these
## on under the same names.

const WIDTH: int = 31
const HEIGHT: int = 232
const SHAFT_X: int = 15
const SURFACE_ROW: int = -1
const LAYER2_ROW: int = 28
const SEAL_ROW: int = 60
## The Ember Hall, the open cavern at the top of layer 3.
const LAYER3_ROW: int = 62
const HALL_ROWS: int = 3
## First row of rock of the Kiln, under the hall.
const KILN_ROW: int = 65
const GATE_ROW: int = 116
## The Iron Hall, the open cavern at the top of layer 4.
const LAYER4_ROW: int = 118
## First row of rock of the Magnet Vault, under the hall.
const VAULT_ROW: int = 121
const LOCK_ROW: int = 168
## The Living Hall, the open cavern at the top of layer 5.
const LAYER5_ROW: int = 170
## First row of the Living Rock, under the hall, and first row of the chamber of the heart.
const LIVING_ROW: int = 173
const HEART_ROW: int = 221
## Where the lower winches stand: in the Ember Hall, the Iron Hall and the Living Hall.
const STATION: Vector2i = Vector2i(SHAFT_X, 64)
const DEEP_STATION: Vector2i = Vector2i(SHAFT_X, 120)
const HEART_STATION: Vector2i = Vector2i(SHAFT_X, 172)
const STATIONS: Array[Vector2i] = [STATION, DEEP_STATION, HEART_STATION]
## Slate Landing, a gallery at the top of layer 2 with a winch of its own: see LandingGenerator.
const LANDING: Vector2i = Vector2i(SHAFT_X, 30)
const LANDING_AREA: Rect2i = Rect2i(SHAFT_X - 6, 28, 13, HALL_ROWS)


## Layer number 1..5 of a row.
static func layer_of(y: int) -> int:
	if y >= LAYER5_ROW:
		return 5
	if y >= LAYER4_ROW:
		return 4
	if y >= LAYER3_ROW:
		return 3
	return 2 if y >= LAYER2_ROW else 1
