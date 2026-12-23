class_name MineLight
extends RefCounted
## The light of the sim as a picture for RockShader, one pixel a tile: R what the lamp lights, G
## what was seen, B what the scanner reaches, A the light of the sky in open shafts and below
## them the glow of hot rock, magnets and glands. Light glides to its new value instead of
## jumping from tile to tile. Only what changes is worked out again: a lamp at rest costs nothing.

const SPEED: float = 7.0
## Tiles around the miner that are looked at.
const WINDOW: int = 18
## Rows the sky light is followed down.
const SKY_DEPTH: int = 40
## Tiles the glow of hot rock reaches.
const GLOW_REACH: int = 2
## Nearer to its goal than this the light of a cell is there: less than a step of the picture.
const ARRIVED: float = 0.002
const NO_ROWS: Vector2i = Vector2i(-1, -1)

var sim: MineSim
var texture: ImageTexture

var _image: Image
var _bytes: PackedByteArray = PackedByteArray()
var _shown_lit: PackedFloat32Array = PackedFloat32Array()
var _shown_seen: PackedFloat32Array = PackedFloat32Array()
var _sky: PackedFloat32Array = PackedFloat32Array()
## Rows the light of the sky was written to last: all of them in a new mine.
var _sky_rows: int = SKY_DEPTH
## Cells whose shown light is still on its way to the light of the sim.
var _gliding: PackedInt32Array = PackedInt32Array()
## What the light was read from last: its version, the cell of the miner, the reach of the scanner.
var _read_from: Vector4 = Vector4.INF
## The texture is behind the bytes.
var _stale: bool = true
## Rows whose glow is worked out in the next frame: the one of a blast has enough to do.
var _glow_due: Vector2i = NO_ROWS
var _glow_waits: bool = false


func _init() -> void:
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	_bytes.resize(size * 4)
	_sky.resize(size)
	_shown_lit.resize(size)
	_shown_seen.resize(size)
	_image = Image.create_from_data(
		MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGBA8, _bytes
	)
	texture = ImageTexture.create_from_image(_image)


## Another mine: dark until its rows are read, see light_rows.
func bind(mine: MineSim) -> void:
	sim = mine
	_shown_lit.fill(0.0)
	_shown_seen.fill(0.0)
	_read_from = Vector4.INF
	_gliding.clear()
	_sky_rows = SKY_DEPTH
	_glow_due = NO_ROWS


## Lamp, seen, scanner and glow of a cell as the shader gets them, for tests.
func shown(x: int, y: int) -> Vector4i:
	var at: int = (y * MineWorld.WIDTH + x) * 4
	return Vector4i(_bytes[at], _bytes[at + 1], _bytes[at + 2], _bytes[at + 3])


## Cells that are not lit as they should be yet, for tests.
func gliding() -> int:
	return _gliding.size()


## What a mine that was just bound looks like in these rows: where the miner has been, and
## what glows.
func light_rows(first: int, last: int) -> void:
	_stale = true
	_read_from = Vector4.INF
	var low: int = maxi(first, 0)
	var high: int = mini(last, MineWorld.HEIGHT - 1)
	for at: int in range(low * MineWorld.WIDTH, (high + 1) * MineWorld.WIDTH):
		var seen: int = sim.light.explored[at]
		_shown_seen[at] = float(seen)
		_bytes[at * 4] = int(_shown_lit[at] * 255.0)
		_bytes[at * 4 + 1] = seen * 255
		_bytes[at * 4 + 2] = 0
	update_glow(low, high)


## Rock was dug or fell. Only the rows that can shine otherwise now are worked out again.
func rock_changed(cells: Array[Vector2i]) -> void:
	var first: int = MineWorld.HEIGHT
	var last: int = -1
	var opens: bool = false
	for cell: Vector2i in cells:
		if cell.y < SKY_DEPTH + 1:
			opens = opens or _is_under_sky(cell)
		else:
			first = mini(first, cell.y - GLOW_REACH)
			last = maxi(last, cell.y + GLOW_REACH)
	if opens:
		update_sky()
	if last >= MineWorld.LAYER3_ROW:
		if _glow_due != NO_ROWS:
			# Rock moves in every frame: nothing is put off twice.
			first = mini(first, _glow_due.x)
			last = maxi(last, _glow_due.y)
			_glow_due = NO_ROWS
			update_glow(first, last)
			return
		_glow_due = Vector2i(first, last)
		_glow_waits = true


## True when light of the sky lies on this cell or so near that it could come in.
func _is_under_sky(cell: Vector2i) -> bool:
	if cell.y <= 0:
		return true
	for y: int in range(cell.y - 1, mini(cell.y + 1, SKY_DEPTH - 1) + 1):
		for x: int in range(maxi(cell.x - 3, 0), mini(cell.x + 3, MineWorld.WIDTH - 1) + 1):
			if _sky[y * MineWorld.WIDTH + x] > 0.0:
				return true
	return false


## Eases the shown light toward the sim's light so it glides instead of jumping per tile. Only
## the cells that are not there yet are touched, and the texture is sent only when one changed.
func update(delta: float) -> void:
	if _glow_due != NO_ROWS and not _glow_waits:
		update_glow(_glow_due.x, _glow_due.y)
		_glow_due = NO_ROWS
	_glow_waits = false
	var light: LightField = sim.light
	var scan: float = maxf(sim.gear.scanner_radius, sim.gear.lamp_radius + 1.0)
	var source: Vector4 = Vector4(light.version, sim.cell.x, sim.cell.y, scan)
	if source != _read_from:
		_read_from = source
		_read_light(light, scan * scan)
	if not _gliding.is_empty():
		_glide(light, clampf(delta * SPEED, 0.0, 1.0))
	if not _stale:
		return
	_stale = false
	_image.set_data(MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGBA8, _bytes)
	texture.update(_image)


## Finds the cells around the miner whose light has to change, and what the scanner reaches.
func _read_light(light: LightField, scan_squared: float) -> void:
	_stale = true
	var middle: Vector2i = sim.cell
	var low: Vector2i = Vector2i(maxi(middle.x - WINDOW, 0), maxi(middle.y - WINDOW, 0))
	var high: Vector2i = Vector2i(
		mini(middle.x + WINDOW, MineWorld.WIDTH - 1), mini(middle.y + WINDOW, MineWorld.HEIGHT - 1)
	)
	var lit: PackedByteArray = light.lit
	var explored: PackedByteArray = light.explored
	_gliding.clear()
	for y: int in range(low.y, high.y + 1):
		var row: int = y * MineWorld.WIDTH
		var rest: float = scan_squared - float((y - middle.y) * (y - middle.y))
		for x: int in range(low.x, high.x + 1):
			var at: int = row + x
			var dx: int = x - middle.x
			_bytes[at * 4 + 2] = 255 if float(dx * dx) <= rest else 0
			var off: float = absf(_shown_lit[at] * 255.0 - float(lit[at]))
			if off > 0.01 or _shown_seen[at] != float(explored[at]):
				_gliding.append(at)


func _glide(light: LightField, step: float) -> void:
	_stale = true
	var lit: PackedByteArray = light.lit
	var explored: PackedByteArray = light.explored
	var still: PackedInt32Array = PackedInt32Array()
	for at: int in _gliding:
		var bright: float = float(lit[at]) / 255.0
		var known: float = float(explored[at])
		var shown: float = lerpf(_shown_lit[at], bright, step)
		var seen: float = lerpf(_shown_seen[at], known, step)
		if absf(bright - shown) < ARRIVED and absf(known - seen) < ARRIVED:
			_shown_lit[at] = bright
			_shown_seen[at] = known
			_bytes[at * 4] = lit[at]
			_bytes[at * 4 + 1] = explored[at] * 255
			continue
		_shown_lit[at] = shown
		_shown_seen[at] = seen
		_bytes[at * 4] = int(shown * 255.0)
		_bytes[at * 4 + 1] = int(seen * 255.0)
		still.append(at)
	_gliding = still


## Light that hot rock throws on what is around it, kept in the sky channel of the deep
## rows.
func update_glow(first_row: int, last_row: int) -> void:
	_stale = true
	var width: int = MineWorld.WIDTH
	var low: int = maxi(first_row, MineWorld.LAYER3_ROW)
	var high: int = mini(last_row, MineWorld.HEIGHT - 1)
	for y: int in range(low, high + 1):
		for x: int in width:
			_bytes[(y * width + x) * 4 + 3] = 0
	for y: int in range(maxi(low - 2, 0), mini(high + 2, MineWorld.HEIGHT - 1) + 1):
		for x: int in width:
			var strength: float = VaultView.glow_of(sim.world.tiles[y * width + x])
			if strength <= 0.0:
				continue
			for row: int in range(maxi(y - 2, low), mini(y + 2, high) + 1):
				for column: int in range(maxi(x - 2, 0), mini(x + 2, width - 1) + 1):
					var distance: float = Vector2(column - x, row - y).length()
					var glow: int = int(clampf(1.0 - distance / 2.9, 0.0, 1.0) * strength)
					var at: int = (row * width + column) * 4 + 3
					if glow > _bytes[at]:
						_bytes[at] = glow


## Dusk light that falls down every shaft open to the sky and spills a little sideways. Goes no
## deeper than the deepest shaft.
func update_sky() -> void:
	var tiles: PackedByteArray = sim.world.tiles
	var width: int = MineWorld.WIDTH
	_stale = true
	_sky.fill(0.0)
	var deepest: int = 0
	for x: int in width:
		for y: int in SKY_DEPTH:
			if tiles[y * width + x] != Tiles.EMPTY:
				break
			_sky[y * width + x] = exp(-float(y) / 11.0)
			deepest = maxi(deepest, y)
	var rows: int = mini(deepest + 2, SKY_DEPTH)
	for spread: int in 2:
		for y: int in rows:
			for at: int in range(y * width + 1, y * width + width - 1):
				if tiles[at] == Tiles.EMPTY:
					_sky[at] = maxf(_sky[at], maxf(_sky[at - 1], _sky[at + 1]) * 0.6)
	for y: int in maxi(rows, _sky_rows):
		for at: int in range(y * width + 1, y * width + width - 1):
			if tiles[at] != Tiles.EMPTY:
				# Rock beside or under an open, sky lit cell catches some of it.
				var beside: float = 0.0
				if tiles[at - 1] == Tiles.EMPTY:
					beside = _sky[at - 1]
				if tiles[at + 1] == Tiles.EMPTY:
					beside = maxf(beside, _sky[at + 1])
				if y > 0 and tiles[at - width] == Tiles.EMPTY:
					beside = maxf(beside, _sky[at - width])
				_sky[at] = beside * 0.75
			_bytes[at * 4 + 3] = int(clampf(_sky[at], 0.0, 1.0) * 255.0)
	_sky_rows = rows
