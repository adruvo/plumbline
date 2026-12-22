class_name FindArt
extends RefCounted
## The pictures of what waits in the mine: the old winch of a lower hall and the goods of the
## set pieces. The goods are the ones that hang in the yard, so a find is known at a glance.

const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const STONE: PackedColorArray = SurfaceArt.STONE
const BRASS: PackedColorArray = YardArt.BRASS
const STATION: Vector2i = Vector2i(98, 76)
## Where the hub of its wheel is, over the middle of the floor.
const HUB: Vector2i = Vector2i(49, 17)
## Its two lamps hang here, left upper corner of the glass.
const LAMPS: Array[Vector2i] = [Vector2i(23, 19), Vector2i(73, 19)]

static var _kept: FindArt

var station: ImageTexture
var bench: ImageTexture
var strongbox: ImageTexture
## Gray, to be drawn in the color of the cable.
var spool: ImageTexture
var tank: ImageTexture
var powder: ImageTexture
var spikes: ImageTexture


static func shared() -> FindArt:
	if _kept == null:
		_kept = FindArt.new()
	return _kept


func _init() -> void:
	station = _station()
	bench = _bench()
	strongbox = _strongbox()
	spool = YardTools.spool()
	tank = YardTools.tank()
	powder = YardTools.powder()
	spikes = YardTools.spikes()


## Two props with struts under a beam that carries the wheel, and the engine at the right one.
func _station() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(STATION.x, STATION.y, 19)
	var ground: int = STATION.y - 2
	canvas.beam(Vector2i(16, 27), Vector2i(31, 12), 4, OLD)
	canvas.beam(Vector2i(78, 27), Vector2i(63, 12), 4, OLD)
	for x: int in [11, 80]:
		canvas.post(x, 10, 7, ground - 12, WOOD)
		for band: int in [16, 48]:
			canvas.rect(x - 1, band, 9, 3, IRON[1])
			canvas.rect(x - 1, band, 9, 1, IRON[2])
			canvas.rect(x + 3, band + 1, 1, 1, IRON[0])
		canvas.rect(x - 4, ground - 4, 15, 5, STONE[1])
		canvas.rect(x - 4, ground - 4, 15, 1, STONE[2])
		canvas.rect(x - 4, ground, 15, 1, STONE[0])
	canvas.board(3, 5, 92, 4, WOOD)
	canvas.board(3, 9, 92, 3, OLD)
	for bolt: int in [13, 44, 53, 83]:
		canvas.rect(bolt, 7, 2, 2, IRON[2])
	# The bearing of the wheel.
	canvas.beam(HUB + Vector2i(-8, -9), HUB + Vector2i(-1, 0), 3, IRON)
	canvas.beam(HUB + Vector2i(7, -9), HUB + Vector2i(0, 0), 3, IRON)
	for lamp: Vector2i in LAMPS:
		canvas.rect(lamp.x + 1, 12, 1, 5, IRON[0])
		canvas.rect(lamp.x - 1, lamp.y - 2, 6, 2, IRON[1])
		canvas.rect(lamp.x - 1, lamp.y - 2, 6, 1, IRON[2])
		canvas.rect(lamp.x, lamp.y, 4, 5, IRON[0])
	_engine(canvas, ground)
	return YardArt.done(canvas)


## A small engine in rusty iron with a gauge, its pipe goes up along the prop.
func _engine(canvas: PixelCanvas, ground: int) -> void:
	canvas.rect(76, 34, 2, ground - 47, BRASS[0])
	canvas.rect(76, 34, 1, ground - 47, BRASS[1])
	canvas.rect(76, 34, 6, 2, BRASS[1])
	canvas.rect(62, ground - 15, 20, 13, IRON[1])
	canvas.rect(62, ground - 15, 20, 1, IRON[2])
	canvas.rect(62, ground - 15, 2, 13, IRON[2])
	canvas.rect(79, ground - 14, 3, 12, IRON[0])
	for rust: int in 9:
		var x: int = 64 + canvas.rng.randi_range(0, 14)
		canvas.rect(x, ground - 12 + canvas.rng.randi_range(0, 8), 2, 1, Color("8a4a34"))
	canvas.disc(Vector2(69, ground - 9), 3.4, BRASS[1])
	canvas.disc(Vector2(69, ground - 9), 2.2, Color("f3e3c0"))
	canvas.rect(69, ground - 11, 1, 3, Color("a83030"))
	canvas.rect(60, ground - 2, 24, 3, STONE[1])
	canvas.rect(60, ground - 2, 24, 1, STONE[2])


## Where a cable is spliced. The drum on it is drawn in the color of the cable.
func _bench() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(30, 13, 23)
	canvas.post(4, 5, 3, 7, OLD)
	canvas.post(23, 5, 3, 7, OLD)
	canvas.board(1, 2, 28, 4, WOOD)
	canvas.rect(24, 1, 4, 1, IRON[2])
	return YardArt.done(canvas)


func _strongbox() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(25, 18)
	canvas.rect(1, 2, 23, 15, IRON[0])
	canvas.rect(1, 2, 23, 5, IRON[1])
	canvas.rect(1, 2, 23, 1, IRON[2])
	canvas.rect(1, 2, 1, 15, IRON[1])
	for band: int in [4, 18]:
		canvas.rect(band, 2, 3, 15, BRASS[0])
		canvas.rect(band, 2, 1, 15, BRASS[1])
		canvas.rect(band, 2, 3, 1, BRASS[2])
	canvas.rect(1, 7, 23, 1, PixelCanvas.OUTLINE)
	canvas.rect(10, 6, 5, 6, BRASS[1])
	canvas.rect(10, 6, 5, 1, BRASS[2])
	canvas.rect(12, 8, 1, 3, PixelCanvas.OUTLINE)
	return YardArt.done(canvas)
