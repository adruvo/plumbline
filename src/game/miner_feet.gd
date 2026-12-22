class_name MinerFeet
extends RefCounted
## What his boots sound like: a step for every tile he walks and a thud when he comes down, on
## grass, rock or flesh. It only listens to the sim.

const STEP_DB: float = -15.0
## A thud after one row, and after THUD_ROWS or more.
const LAND_DB: Vector2 = Vector2(-17.0, -5.0)
const THUD_ROWS: int = 4

var sim: MineSim

## The tile the last step was heard on.
var _stepped: Vector2i = Vector2i(-99, -99)
## The row he stood on last.
var _stood: int = -1
var _left_foot: bool = false


func listen() -> void:
	if not MinerPainter.stands(sim) or sim.reeling:
		if sim.reeling:
			_stood = sim.cell.y
		return
	if sim.cell.y == sim.prev_cell.y and sim.move_left * 2 < sim.move_total:
		_step()
	if sim.move_left == 0 and sim.cell.y != _stood:
		var rows: int = sim.cell.y - _stood
		_stood = sim.cell.y
		_stepped = sim.cell
		if rows > 0:
			var weight: float = clampf(float(rows - 1) / float(THUD_ROWS - 1), 0.0, 1.0)
			var pitch: float = lerpf(1.25, 0.9, weight) * randf_range(0.95, 1.05)
			Audio.play_sfx_pitched(&"land", pitch, lerpf(LAND_DB.x, LAND_DB.y, weight))


func _step() -> void:
	if sim.cell == _stepped or sim.cell == sim.prev_cell:
		return
	_stepped = sim.cell
	_left_foot = not _left_foot
	var pitch: float = (0.92 if _left_foot else 1.05) * randf_range(0.95, 1.05)
	Audio.play_sfx_pitched(ground_of(sim.cell.y), pitch, STEP_DB)


## The sound of the ground in this row.
static func ground_of(row: int) -> StringName:
	if row < 0:
		return &"step_grass"
	return &"step_flesh" if MineWorld.layer_of(row) >= 5 else &"step_rock"
