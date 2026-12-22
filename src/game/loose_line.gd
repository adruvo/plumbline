class_name LooseLine
extends Node2D
## A cable nobody holds, on a canvas of its own: painted again only when it moved, so one that
## came to rest costs nothing.

var _line: Callable
var _kind: int = 0
var _of: RefCounted
var _moves: int = -1


## of: whose picture it is, null for none. moves: how often it moved so far. line gives the points.
func show_line(of: RefCounted, moves: int, kind: int, line: Callable) -> void:
	visible = of != null
	if of == _of and moves == _moves and kind == _kind:
		return
	_of = of
	_moves = moves
	_kind = kind
	_line = line
	queue_redraw()


func _draw() -> void:
	if _of == null:
		return
	var points: PackedVector2Array = _line.call()
	MineMoments.draw_loose(self, points, _kind, 1.0)
