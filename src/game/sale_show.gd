class_name SaleShow
extends Node2D
## A sale: the ore jumps out of the bag piece by piece into the cart of the yard (or to the
## winch down in a hall), rings there, and comes back as coins that fly to the purse. Only a
## picture: the money is the player's the moment the sim says so.

const ART: float = MinerPainter.ART
## The most pieces that fly, however full the bag was, and the time between two of them.
const MOST: int = 14
const GAP: float = 0.055
const HOP: float = 0.42
const FLIGHT: float = 0.5
## How high a piece jumps over the straight way.
const ARC: float = 34.0
## The load of the cart, from the middle of the shaft at the height of the grass.
const CART: Vector2 = Vector2(-150.0, -22.0) * ART

var view: MineView
## Where the purse is on the screen.
var purse: Callable
## Called when a coin arrives.
var landed: Callable

var _pieces: Array[Piece] = []


class Piece:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var color: Color
	## Below zero it still waits in the bag.
	var age: float = 0.0
	var number: int = 0
	var rang: bool = false


## The colors of the pieces that fly for a load: every kind of ore that was in it has its share.
static func colors_of(cargo: PackedInt32Array) -> Array[Color]:
	var all: int = 0
	for amount: int in cargo:
		all += amount
	var shown: int = mini(all, MOST)
	var colors: Array[Color] = []
	var passed: int = 0
	for ore: int in cargo.size():
		passed += cargo[ore]
		while all > 0 and colors.size() * all < passed * shown:
			colors.append(TileAtlas.ore_color(ore))
	return colors


## Seconds from the first piece to the last coin.
static func seconds(pieces: int) -> float:
	return float(maxi(pieces - 1, 0)) * GAP + HOP + FLIGHT if pieces > 0 else 0.0


## At the top the ore goes into the cart, down in a hall to the drum of its winch. False when
## there is nothing to show.
func begin(sim: MineSim, miner: Vector2, cargo: PackedInt32Array, hud: GameHud) -> bool:
	var colors: Array[Color] = SaleShow.colors_of(cargo)
	if colors.is_empty():
		return false
	purse = hud.purse_spot
	landed = hud.punch_money
	var goal: Vector2 = SurfaceView.MOUTH + CART
	if miner.y <= 0.0:
		view.surface.folk.cheer()
	else:
		goal = (Vector2(sim.anchor) + Vector2(0.5, -0.5)) * MineView.CELL
	start(miner - Vector2(0.0, 5.0), goal, colors)
	hud.hold_money(HOP + FLIGHT)
	return true


func start(from: Vector2, to: Vector2, colors: Array[Color]) -> void:
	for number: int in colors.size():
		var piece: Piece = Piece.new()
		piece.from = from
		# They land spread over the load.
		piece.to = to + Vector2(float((number * 5) % 9) - 4.0, float((number * 3) % 3)) * 1.6
		piece.color = colors[number]
		piece.age = -float(number) * GAP
		piece.number = number
		_pieces.append(piece)


func is_quiet() -> bool:
	return _pieces.is_empty()


func advance(delta: float) -> void:
	if _pieces.is_empty():
		return
	for piece: Piece in _pieces:
		piece.age += delta
		if not piece.rang and piece.age >= HOP:
			piece.rang = true
			# Every coin a step higher than the one before.
			var pitch: float = 0.9 * pow(2.0, float(piece.number) / 12.0)
			Audio.play_sfx_pitched(&"ore", pitch, -11.0)
			view.fx.burst(piece.to, piece.color.lightened(0.3), 3, 45.0, 0.7, 0.35)
		if piece.age >= HOP + FLIGHT and landed.is_valid():
			landed.call()
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.age < HOP + FLIGHT)
	queue_redraw()


func _draw() -> void:
	for piece: Piece in _pieces:
		if piece.age < 0.0:
			continue
		if piece.age < HOP:
			var share: float = piece.age / HOP
			var at: Vector2 = piece.from.lerp(piece.to, share)
			at.y -= ARC * 4.0 * share * (1.0 - share)
			_lump(at, piece.color)
			continue
		var way: float = (piece.age - HOP) / FLIGHT
		var goal: Vector2 = piece.to + Vector2(0.0, -60.0)
		if purse.is_valid():
			var spot: Vector2 = purse.call()
			goal = view.get_transform().affine_inverse() * spot
		var bend: Vector2 = piece.to + Vector2(0.0, -46.0 - float(piece.number % 4) * 6.0)
		way = way * way * (3.0 - 2.0 * way)
		var along: Vector2 = piece.to.lerp(bend, way).lerp(bend.lerp(goal, way), way)
		_coin(along, piece.age * 16.0 + float(piece.number))


func _lump(at: Vector2, color: Color) -> void:
	var corner: Vector2 = (at / ART).round() * ART
	draw_rect(Rect2(corner - Vector2(3.5, 3.5) * ART, Vector2(8.0, 8.0) * ART), Color("0b070d"))
	draw_rect(Rect2(corner - Vector2(2.5, 2.5) * ART, Vector2(6.0, 6.0) * ART), color.darkened(0.3))
	draw_rect(Rect2(corner - Vector2(2.5, 2.5) * ART, Vector2(5.0, 4.0) * ART), color)
	draw_rect(
		Rect2(corner - Vector2(1.5, 1.5) * ART, Vector2(2.0, 2.0) * ART), color.lightened(0.55)
	)


## A coin that spins: seen from the front, at an angle, from its edge.
func _coin(at: Vector2, turn: float) -> void:
	var wide: float = maxf(roundf(absf(cos(turn)) * 6.0), 2.0)
	var corner: Vector2 = (at / ART).round() * ART
	var half: Vector2 = Vector2(wide, 6.0) * 0.5 * ART
	draw_rect(
		Rect2(corner - half - Vector2(ART, ART), half * 2.0 + Vector2(ART, ART) * 2.0),
		Color("3c230c")
	)
	draw_rect(Rect2(corner - half, half * 2.0), Color("ffd66b"))
	draw_rect(Rect2(corner - half, Vector2(ART, half.y * 2.0)), Color("fff3bd"))
	if wide > 3.0:
		draw_rect(Rect2(corner - Vector2(ART, ART) * 0.5, Vector2(ART, ART * 2.0)), Color("b8862b"))
