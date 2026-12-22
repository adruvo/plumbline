class_name OreGlow
extends Node2D
## A soft halo in the color of the ore around every vein, stronger the deeper it lies. Down
## there the rock itself glows, and what the player came for has to catch the eye first. Drawn
## again only when the camera reaches other cells or the rock changes; it breathes in a shader.

const CELL: float = 16.0
## Cells around the camera that are drawn, and cells it may move before they are drawn anew.
const REACH: Vector2i = Vector2i(19, 13)
const STEP: int = 4
const RADIUS: float = 17.0
## How strong a halo is in the topsoil and from the Kiln down.
const POWER: Vector2 = Vector2(0.10, 0.42)
const CODE: String = """
shader_type canvas_item;
render_mode blend_add;
varying float phase;

void vertex() {
	phase = float(INSTANCE_ID) + VERTEX.x * 0.021 + VERTEX.y * 0.013;
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * COLOR;
	COLOR.a *= 0.82 + 0.18 * sin(TIME * 1.9 + phase);
}
"""

var sim: MineSim

var _middle: Vector2i = Vector2i(-99, -99)


func _ready() -> void:
	var shader: Shader = Shader.new()
	shader.code = CODE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = shader
	material = look


## How strong the halo of ore in this row is.
static func power(row: int) -> float:
	var deep: float = smoothstep(float(MineWorld.LAYER2_ROW), float(MineWorld.KILN_ROW), float(row))
	return lerpf(POWER.x, POWER.y, deep)


## The rock changed, or it is another mine.
func refresh() -> void:
	queue_redraw()


func advance(camera: Vector2) -> void:
	var at: Vector2i = Vector2i((camera / (CELL * float(STEP))).round()) * STEP
	if at != _middle:
		_middle = at
		queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	var world: MineWorld = sim.world
	var first: int = maxi(_middle.y - REACH.y - STEP, 0)
	for y: int in range(first, mini(_middle.y + REACH.y + STEP, MineWorld.HEIGHT)):
		var strength: float = power(y)
		for x: int in range(
			maxi(_middle.x - REACH.x - STEP, 0), mini(_middle.x + REACH.x + STEP, MineWorld.WIDTH)
		):
			var ore: int = Tiles.ore_index(world.tiles[y * MineWorld.WIDTH + x])
			if ore < 0:
				continue
			var middle: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			LampGlow.draw(self, middle, RADIUS, Color(TileAtlas.ore_color(ore), strength))
