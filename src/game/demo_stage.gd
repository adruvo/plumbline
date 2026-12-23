class_name DemoStage
extends Control
## The pocket of the mine in which PartDemo shows a part at work, and the things that stand in
## it: rock, blocks, gems, the drum, the cable and the miner, on the pixel grid of the menus.

## Painted pixels from the ceiling of the pocket to the bottom of the picture.
const TALL: float = 58.0
const FLOOR: float = 47.0
const CEILING: float = 9.0
const ROCK: PackedColorArray = [Color("241c24"), Color("3d303a"), Color("5a4853")]
const AIR: Color = Color("12131c")
const SOIL: PackedColorArray = [Color("4a3226"), Color("6f4c36"), Color("95694a")]
const ORE: PackedColorArray = [Color("8a4a1e"), Color("e8964c"), Color("ffc68a")]
const WARN: Color = Color("ff5340")
const HOT: Color = Color("ff8a2e")
const COLD_AIR: Color = Color("4db4ea")

var cable: int = 0

var _clock: float = 0.0
var _unit: float = 3.0
var _wide: float = 100.0
var _miner: MinerPainter = MinerPainter.new()


## All that follows is measured in painted pixels.
func _grid() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_unit, _unit))


func _box(x: float, y: float, wide: float, tall: float, color: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(wide), roundf(tall)), color)


func _put_miner(x: float, feet: float, pose: MinerPainter.Pose) -> void:
	_miner.pose = pose
	var zoom: float = _unit / MinerPainter.ART
	_miner.paint(self, Vector2(roundf(x), roundf(feet) - 13.0) * MinerPainter.ART, zoom)
	_grid()


## Rock over and under an open gallery.
func _pocket() -> void:
	_box(0.0, 0.0, _wide, TALL + 4.0, AIR)
	_rock(0.0, 0.0, _wide, CEILING, true)
	_rock(0.0, FLOOR, _wide, TALL - FLOOR + 4.0, false)


func _rock(x: float, y: float, wide: float, tall: float, hangs: bool) -> void:
	_box(x, y, wide, tall, ROCK[0])
	for column: int in int(wide):
		var spin: int = absi(column * 7919 + int(x) * 31) % 17
		if spin < 6:
			_box(x + column, y + float(spin * 5 % int(maxf(tall, 1.0))), 2.0, 1.0, ROCK[1])
		if hangs:
			_box(x + column, y + tall, 1.0, float(spin % 3), ROCK[0])
			_box(x + column, y + tall - 1.0 + float(spin % 3), 1.0, 1.0, ROCK[1])
		else:
			_box(x + column, y - float(spin % 2), 1.0, 2.0, ROCK[2])


## A block of the mine, as broken as harm says.
func _block(x: float, y: float, side: float, colors: PackedColorArray, harm: float = 0.0) -> void:
	_box(x, y, side, side, colors[0])
	_box(x + 1.0, y + 1.0, side - 2.0, side - 2.0, colors[1])
	_box(x + 1.0, y + 1.0, side - 3.0, 1.0, colors[2])
	_box(x + 3.0, y + side * 0.5, 2.0, 1.0, colors[2])
	_box(x + side - 5.0, y + side - 4.0, 2.0, 1.0, colors[0])
	for crack: int in int(harm * 5.0):
		var at: float = 2.0 + float(crack * 5 % int(side - 4.0))
		_box(x + at, y + 2.0 + float(crack) * 2.0, 1.0, 4.0, Color("0c0a0c"))
		_box(x + at + 1.0, y + 5.0 + float(crack), 2.0, 1.0, Color("0c0a0c"))


func _gem(x: float, y: float, colors: PackedColorArray = ORE) -> void:
	_box(x - 1.0, y - 2.0, 3.0, 5.0, colors[0])
	_box(x - 2.0, y - 1.0, 5.0, 3.0, colors[0])
	_box(x - 1.0, y - 1.0, 3.0, 3.0, colors[1])
	_box(x - 1.0, y - 1.0, 1.0, 1.0, colors[2])


func _rope(from: Vector2, to: Vector2, sag: float = 0.0, tone: Color = Color.TRANSPARENT) -> void:
	var color: Color = MineActors.cable_color(cable) if tone.a <= 0.0 else tone
	var steps: int = maxi(int(from.distance_to(to)), 1)
	for step: int in steps + 1:
		var share: float = float(step) / float(steps)
		var at: Vector2 = from.lerp(to, share) + Vector2(0.0, sin(share * PI) * sag)
		_box(at.x, at.y, 1.0, 2.0, color if step % 4 > 0 else color.darkened(0.35))


func _drum(x: float, y: float, turn: float) -> void:
	for ring: int in 3:
		var radius: float = 8.0 - float(ring) * 3.0
		var tone: Color = [
			Color("5b6672"), MineActors.cable_color(cable).darkened(0.25), Color("2a3038")
		][ring]
		for row: int in int(radius * 2.0) + 1:
			var up: float = float(row) - radius
			var half: float = roundf(sqrt(maxf(radius * radius - up * up, 0.0)))
			_box(x - half, y + up, half * 2.0 + 1.0, 1.0, tone)
	var spoke: Vector2 = Vector2.from_angle(turn) * 6.0
	_box(x + spoke.x, y + spoke.y, 2.0, 2.0, Color("dfe6ec"))
	_box(x - 9.0, FLOOR - 2.0, 19.0, 2.0, Color("6e4630"))


## A bar over his head: how much is left.
func _meter(x: float, y: float, wide: float, share: float, color: Color) -> void:
	_box(x - 1.0, y - 1.0, wide + 2.0, 5.0, MaterialBox.BRASS[1])
	_box(x, y, wide, 3.0, Color("0b0b0c"))
	_box(x, y, wide * clampf(share, 0.0, 1.0), 3.0, color)
