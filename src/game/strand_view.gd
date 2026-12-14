class_name StrandView
extends Node2D
## What happens on the cable itself, drawn over it: roots at the bends of a root line,
## grubs that crawl out of a nest, and ore that hangs on it with the Trolley.

const CELL: float = 16.0
const NEAR: int = 18

var sim: MineSim
var view: MineView
var clock: float = 0.0


func _draw() -> void:
	if sim == null or view == null or sim.cable_cut:
		return
	_draw_roots()
	_draw_grubs()
	_draw_ore()


func _draw_roots() -> void:
	for point: Vector2i in sim.strand.roots:
		var at: Vector2 = Vector2(point) / float(CableRope.UNIT) * CELL
		if absf(at.y - view.camera.y) > float(NEAR) * CELL:
			continue
		var share: float = float(sim.strand.roots[point]) / float(MineStrand.ROOT_TICKS)
		# The roots go into the rock the cable is bent around.
		var rock: bool = sim.world.is_solid(point.x / CableRope.UNIT, point.y / CableRope.UNIT)
		RopePainter.roots(self, at, share, 1 if rock else -1)
		if share >= 1.0:
			LampGlow.draw(self, at, 9.0, Color("b7d977", 0.16 + 0.06 * sin(clock * 2.0 + at.x)))


## The grubs leave their nest one by one and sit down on the cable.
func _draw_grubs() -> void:
	for key: int in sim.strand.gnaw:
		var nest: Vector2i = MineWorld.cell_of(key)
		var share: float = float(sim.strand.gnaw[key]) / float(MineStrand.GNAW_TICKS)
		var home: Vector2 = (Vector2(nest) + Vector2(0.5, 0.5)) * CELL
		var goal: Vector2 = _cable_beside(nest)
		for grub: int in 4:
			var way: float = clampf(share * 5.0 - float(grub) * 0.8, 0.0, 1.0)
			if way <= 0.0:
				continue
			var along: Vector2 = (goal - home).orthogonal().normalized() * (float(grub) - 1.5) * 3.2
			var at: Vector2 = home.lerp(goal, way) + along * way
			at.y += sin(clock * 9.0 + float(grub) * 1.7) * 0.5
			var shade: Color = LivingTiles.GRUB.lerp(Color("ff7a5a"), clampf(share, 0.0, 1.0) * 0.6)
			for part: int in 3:
				draw_circle(at + Vector2(float(part) * 1.2 - 1.2, 0.0), 1.1, shade)
			draw_circle(at + Vector2(1.7, 0.0), 0.6, Color("5a1c10"))


func _cable_beside(nest: Vector2i) -> Vector2:
	for cell: Vector2i in sim.rope.cells():
		var gap: Vector2i = (cell - nest).abs()
		if gap.x + gap.y == 1:
			return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	return (Vector2(nest) + Vector2(0.5, 0.5)) * CELL


## Pieces of ore strung on the cable behind the miner.
func _draw_ore() -> void:
	if sim.strand.trolley_count() == 0:
		return
	var line: PackedVector2Array = sim.rope.polyline()
	var from: Vector2 = view.actors.hook_point(view.miner_position() * CELL)
	var to: Vector2 = line[line.size() - 2] * CELL
	var way: Vector2 = (to - from).normalized()
	var place: float = 9.0
	for ore: int in Tiles.ORE_COUNT:
		for piece: int in sim.strand.trolley[ore]:
			if place > from.distance_to(to):
				return
			var at: Vector2 = from + way * place + Vector2(0.0, 2.2)
			draw_rect(Rect2(at - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), Color(0.0, 0.0, 0.0, 0.7))
			draw_rect(Rect2(at - Vector2(1.1, 1.1), Vector2(2.2, 2.2)), TileAtlas.ore_color(ore))
			place += 4.0
