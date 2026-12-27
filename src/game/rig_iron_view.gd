class_name RigIronView
extends Node2D
## The irons, knots and hoists of all fixed lines in one picture: the same things are painted one
## after the other, so that twelve ends cost hardly more than one. Painted again when a line
## changes, and while a wheel turns.

const IRON: PackedColorArray = [Color("20262c"), Color("7d8894"), Color("dfe7ee")]

var sim: MineSim

var _wheels: Dictionary[FixedLine, float] = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func lay() -> void:
	queue_redraw()


## A bag is on its way up this line, and the wheel turns.
func turn(line: FixedLine, delta: float) -> void:
	var before: float = _wheels.get(line, 0.0)
	_wheels[line] = before + delta * 7.0
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var lines: Array[FixedLine] = sim.rigging.net()
	for line: FixedLine in _wheels.keys():
		if not lines.has(line):
			_wheels.erase(line)
	for line: FixedLine in lines:
		for iron: Vector2i in line.irons:
			_put(RigArt.iron(), RigView.middle(iron) + Vector2(0.0, -3.0))
	var tone: Color = MineActors.cable_color(sim.cable).lerp(RigLineView.TAR, 0.12)
	for line: FixedLine in lines:
		_put(RigArt.knot(), RigView.middle(line.hitch()) + Vector2(0.6, 3.4), tone)
	if sim.gear.rig < RigTable.HOIST or sim.cable == CableTable.GLASS:
		return
	for line: FixedLine in lines:
		var at: Vector2 = RigView.middle(line.hitch()) + Vector2(-6.0, -6.0)
		draw_rect(Rect2(at - Vector2(0.0, 1.5), Vector2(6.0, 3.0)), IRON[0])
		draw_rect(Rect2(at - Vector2(0.0, 0.7), Vector2(6.0, 1.4)), IRON[1])
	for line: FixedLine in lines:
		var spin: float = _wheels.get(line, 0.0)
		draw_set_transform(RigView.middle(line.hitch()) + Vector2(-6.0, -4.0), spin)
		_put(RigArt.wheel(), Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)


func _put(picture: Texture2D, at: Vector2, tint: Color = Color.WHITE) -> void:
	var wide: Vector2 = picture.get_size() * MinerPainter.ART
	draw_texture_rect(picture, Rect2(at - wide * 0.5, wide), false, tint)
