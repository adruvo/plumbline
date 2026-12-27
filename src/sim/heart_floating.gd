class_name HeartFloating
extends HeartRule
## The heart of a drowned mine wants up. Every tile it rises strains the cable and no rest helps:
## the ore in his bag holds it down, and where there is none left a piton now and then.

var _row: int = -1
var _nailed: int = MineWorld.HEIGHT


static func ballast(sim: MineSim) -> float:
	return clampf(float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1)), 0.0, 1.0)


static func lift(sim: MineSim) -> float:
	return HeartTable.LIFT * (1.0 - HeartTable.BALLAST * ballast(sim))


func tick(sim: MineSim) -> void:
	if _row >= 0 and sim.cell.y != _row:
		MineHeart.jerk(sim, lift(sim) * float(_row - sim.cell.y))
	_row = sim.cell.y


## A piton holds it for a moment, one every few rows: the way out when no ore is left.
func nail(sim: MineSim) -> void:
	if _nailed - sim.cell.y < HeartTable.NAIL_ROWS:
		return
	_nailed = sim.cell.y
	sim.tension = maxf(sim.tension - HeartTable.NAIL, 0.0)


func pull(_sim: MineSim) -> float:
	return 0.0


func rest(_sim: MineSim) -> float:
	return 0.0


func beat(_sim: MineSim) -> void:
	pass


func save() -> Array:
	return [_row, _nailed]


func restore(saved: Array) -> void:
	if saved.size() == 2:
		_row = Loose.whole(saved[0])
		_nailed = Loose.whole(saved[1])
