class_name PartDemo
extends Control
## A small moving picture of what a part of the shop does, at one of its levels. Two of them
## side by side, with today's value and with the next one, show the difference before a coin
## is spent. A pocket of the mine in cross section, painted on the pixel grid of the menus.
## With reduced motion each stands still in its most telling moment.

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
## The moment that is shown when nothing may move, in seconds.
const STILL: Dictionary[StringName, float] = {
	&"cable": 2.0,
	&"drill": 0.9,
	&"tank": 1.6,
	&"bag": 2.6,
	&"winch": 0.6,
	&"grease": 0.6,
	&"boots": 0.6,
	&"dynamite": 1.35,
	&"scanner": 1.0,
	&"sheath": 1.2,
	&"jacket": 2.6,
	&"beacon": 1.8
}

var part: StringName = &""
## The value of the part, as in UpgradeTable.VALUES.
var stat: float = 0.0
var cable: int = 0

var _clock: float = 0.0
var _unit: float = 3.0
var _wide: float = 100.0
var _miner: MinerPainter = MinerPainter.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Shows a part at a level, from the start of its little story.
func play(id: StringName, level: int) -> void:
	if id != part:
		_clock = 0.0
	part = id
	stat = UpgradeTable.value(id, level)
	queue_redraw()


func _process(delta: float) -> void:
	if Juice.reduced_motion or not is_visible_in_tree():
		return
	_clock += delta
	queue_redraw()


func _draw() -> void:
	if part == &"" or size.y < 20.0:
		return
	_unit = maxf(floorf(size.y / TALL * 2.0) * 0.5, 1.0)
	_wide = ceilf(size.x / _unit)
	if Juice.reduced_motion:
		_clock = STILL.get(part, 1.0)
	_grid()
	_miner.clock = _clock
	_miner.lamp_on = true
	_miner.rim = 0.5
	_miner.load_share = 0.3
	_miner.pose = MinerPainter.Pose.IDLE
	_miner.flip = 1.0
	_pocket()
	call("_show_%s" % part)
	draw_set_transform(Vector2.ZERO)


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


func _share_of_best() -> float:
	return stat / maxf(UpgradeTable.value(part, UpgradeTable.max_level(part)), 0.001)


## He walks out until the cable holds him.
func _show_cable() -> void:
	var reach: float = lerpf(20.0, _wide - 26.0, _share_of_best())
	var age: float = fposmod(_clock, 4.0)
	var out: float = clampf(age / 1.8, 0.0, 1.0)
	if age > 2.8:
		out = clampf(1.0 - (age - 2.8) / 1.2, 0.0, 1.0)
		_miner.flip = -1.0
	var x: float = 18.0 + reach * out
	_miner.stride = reach * out / 16.0
	_drum(10.0, FLOOR - 11.0, -reach * out * 0.12)
	var held: bool = out >= 1.0
	var tone: Color = WARN if held else Color.TRANSPARENT
	_rope(Vector2(14.0, FLOOR - 16.0), Vector2(x - 5.0, FLOOR - 18.0), 0.0 if held else 4.0, tone)
	for mark: int in range(1, int(reach / 10.0) + 1):
		_box(18.0 + float(mark) * 10.0, FLOOR + 3.0, 1.0, 3.0, MineActors.cable_color(cable))
	_put_miner(x, FLOOR, MinerPainter.Pose.IDLE if held else MinerPainter.Pose.WALK)


## The same wall for both: the better bit is through it sooner.
func _show_drill() -> void:
	var bites: float = ceilf(9.0 / (1.0 + stat))
	var per_block: float = bites * 0.24
	var gone: float = fposmod(_clock, per_block * 3.0 + 0.8) / per_block
	var broken: int = mini(int(gone), 3)
	var side: float = 19.0
	var first: float = 34.0
	for number: int in 5:
		if number < broken:
			continue
		var harm: float = fposmod(gone, 1.0) if number == broken and broken < 3 else 0.0
		for row: int in 2:
			_block(first + float(number) * side, FLOOR - side * float(row + 1), side, SOIL, harm)
	var x: float = first - 11.0 + float(broken) * side
	var bite: float = fposmod(_clock, 0.24) / 0.24
	if broken < 3:
		x -= roundf((1.0 - bite) * 2.0)
		for chip: int in 5:
			var fly: float = bite * (6.0 + float(chip) * 2.0)
			var spot: Vector2 = Vector2(first + float(broken) * side - fly, FLOOR - 10.0)
			spot.y += (float(chip) - 3.0) * bite * 5.0 + bite * bite * 9.0
			_box(spot.x, spot.y, 2.0, 2.0, SOIL[2])
	_put_miner(x, FLOOR, MinerPainter.Pose.DIG_SIDE if broken < 3 else MinerPainter.Pose.IDLE)


## The bottle runs empty, and then so does he.
func _show_tank() -> void:
	var last: float = 3.6 * _share_of_best() + 0.6
	var age: float = fposmod(_clock, 5.6)
	var left: float = clampf(1.0 - age / last, 0.0, 1.0)
	_box(8.0, FLOOR - 29.0, 13.0, 29.0, Color("0b1216"))
	_box(9.0, FLOOR - 28.0, 11.0, 27.0, Color("22333c"))
	var level: float = roundf(26.0 * left)
	_box(9.0, FLOOR - 1.0 - level, 11.0, level, COLD_AIR if left > 0.25 else WARN)
	_box(10.0, FLOOR - 27.0, 2.0, 25.0, Color(1.0, 1.0, 1.0, 0.25))
	_box(12.0, FLOOR - 33.0, 5.0, 4.0, Color("9aa6b2"))
	_box(17.0, FLOOR - 32.0, 4.0, 2.0, Color("e05a48"))
	_miner.lamp_on = left > 0.0
	_miner.stride = _clock * 1.6
	if left <= 0.0:
		_put_miner(_wide * 0.6, FLOOR, MinerPainter.Pose.BLACKOUT)
		return
	var walk: float = pingpong(_clock * 16.0, _wide - 60.0)
	_miner.flip = 1.0 if fposmod(_clock * 16.0, (_wide - 60.0) * 2.0) < _wide - 60.0 else -1.0
	_put_miner(38.0 + walk, FLOOR, MinerPainter.Pose.WALK)
	for bubble: int in 3:
		var rise: float = fposmod(_clock * 1.2 + float(bubble) * 0.33, 1.0)
		_box(40.0 + walk, FLOOR - 27.0 - rise * 9.0, 2.0, 2.0, Color(COLD_AIR, 1.0 - rise))


## Ore drops into the bag until it is full.
func _show_bag() -> void:
	var holds: int = int(stat)
	var fallen: int = mini(int(fposmod(_clock, 4.2) / 2.6 * 40.0), holds)
	var columns: int = 8
	var left: float = _wide - 14.0 - float(columns) * 6.0
	_box(left - 5.0, FLOOR - 33.0, float(columns) * 6.0 + 9.0, 33.0, MinerPainter.BAG_DARK)
	_box(left - 3.0, FLOOR - 31.0, float(columns) * 6.0 + 5.0, 29.0, Color("1c120c"))
	_box(left - 6.0, FLOOR - 34.0, float(columns) * 6.0 + 11.0, 3.0, MinerPainter.BAG_LIGHT)
	for number: int in fallen:
		_gem(
			left + 1.0 + float(number % columns) * 6.0, FLOOR - 5.0 - float(number / columns) * 6.0
		)
	_miner.load_share = float(fallen) / 40.0
	if fallen < holds:
		var drop: float = fposmod(_clock * 15.4, 1.0)
		_gem(lerpf(26.0, left + 20.0, drop), FLOOR - 20.0 - sin(drop * PI) * 16.0)
	_put_miner(16.0, FLOOR, MinerPainter.Pose.IDLE)


## Everything outside of the light is black.
func _show_lamp() -> void:
	var x: float = _wide * 0.5
	for number: int in 9:
		_gem(6.0 + float(number) * (_wide - 10.0) / 9.0, 5.0 if number % 2 == 0 else FLOOR + 6.0)
	for side: float in [0.16, 0.84]:
		_block(_wide * side - 6.0, FLOOR - 14.0, 14.0, SOIL)
	_put_miner(x, FLOOR, MinerPainter.Pose.IDLE)
	var radius: float = 9.0 + 5.4 * stat
	var center: Vector2 = Vector2(x, FLOOR - 18.0)
	for row: int in int(TALL) + 4:
		var up: float = float(row) + 0.5 - center.y
		var half: float = roundf(sqrt(maxf(radius * radius - up * up, 0.0)))
		var soft: float = roundf(sqrt(maxf(pow(radius * 0.72, 2.0) - up * up, 0.0)))
		var dark: Color = Color(0.02, 0.02, 0.04, 0.93)
		_box(0.0, row, center.x - half, 1.0, dark)
		_box(center.x + half, row, _wide - center.x - half, 1.0, dark)
		if half > soft:
			_box(center.x - half, row, half - soft, 1.0, Color(0.02, 0.02, 0.04, 0.5))
			_box(center.x + soft, row, half - soft, 1.0, Color(0.02, 0.02, 0.04, 0.5))
	draw_set_transform(Vector2.ZERO)
	LampGlow.draw(self, center * _unit, radius * _unit, Color(1.0, 0.8, 0.5, 0.3))
	_grid()


## A shaft that runs past him, at the speed of the motor.
func _shaft(speed: float) -> float:
	var x: float = _wide * 0.5
	var run: float = _clock * speed
	_box(0.0, 0.0, _wide, TALL + 4.0, AIR)
	for side: float in [-1.0, 1.0]:
		var edge: float = 0.0 if side < 0.0 else x + 17.0
		_box(edge, 0.0, x - 17.0, TALL + 4.0, ROCK[0])
		for mark: int in 9:
			var y: float = fposmod(float(mark) * 9.0 + run, 81.0) - 10.0
			var seat: float = float(mark * 13 % 20)
			_box(x + side * (19.0 + seat), y, 5.0, 2.0, ROCK[1])
			_box(x + side * 17.0 - (1.0 if side > 0.0 else 0.0), y + 3.0, 2.0, 5.0, ROCK[2])
	for streak: int in 5:
		var y: float = fposmod(float(streak) * 17.0 + run * 1.6, 85.0) - 14.0
		var long: float = clampf(speed * 0.07, 1.0, 12.0)
		_box(x - 14.0 + float(streak) * 7.0, y, 1.0, long, Color(1.0, 1.0, 1.0, 0.16))
	return x


func _show_winch() -> void:
	var x: float = _shaft(stat * 7.0)
	_rope(Vector2(x, -2.0), Vector2(x, 22.0))
	_miner.swing = sin(_clock * 3.0) * 0.05
	_put_miner(x, 46.0, MinerPainter.Pose.REEL)


## The cable runs over two bends: ungreased they spark and hold it back.
func _show_grease() -> void:
	var drag: float = stat / UpgradeTable.value(UpgradeTable.GREASE, 0)
	var pull: float = fposmod(_clock * lerpf(34.0, 9.0, drag), _wide - 60.0)
	_drum(12.0, 20.0, -_clock * lerpf(6.0, 1.6, drag))
	_box(0.0, 29.0, 34.0, FLOOR - 29.0, ROCK[0])
	_box(0.0, 29.0, 34.0, 1.0, ROCK[2])
	_box(33.0, 29.0, 1.0, FLOOR - 29.0, ROCK[1])
	var x: float = _wide - 16.0 - pull
	_miner.flip = -1.0
	_miner.stride = pull / 16.0
	_rope(Vector2(17.0, 14.0), Vector2(34.0, 27.0))
	_rope(Vector2(34.0, 27.0), Vector2(x - 4.0, FLOOR - 16.0))
	for bend: Vector2 in [Vector2(34.0, 27.0)]:
		_box(bend.x - 2.0, bend.y - 1.0, 5.0, 5.0, Color("0b0b0c"))
		_box(bend.x - 1.0, bend.y, 3.0, 3.0, MineActors.BEND.lerp(Color("5fd98c"), 1.0 - drag))
		for spark: int in int(drag * 12.0):
			var age: float = fposmod(_clock * 2.6 + float(spark) * 0.37, 1.0)
			var way: Vector2 = Vector2.from_angle(float(spark) * 1.9) * age * 13.0
			_box(
				bend.x + way.x,
				bend.y + way.y + age * age * 6.0,
				1.0,
				1.0,
				Color("ffd98a", 1.0 - age)
			)
	_put_miner(x, FLOOR, MinerPainter.Pose.WALK)


func _show_boots() -> void:
	var speed: float = 260.0 / stat
	var run: float = _clock * speed
	for post: int in 7:
		var x: float = fposmod(float(post) * 24.0 - run, 168.0) - 14.0
		_box(x, CEILING + 1.0, 3.0, FLOOR - CEILING - 1.0, Color("2f2018"))
		_box(x, CEILING + 1.0, 1.0, FLOOR - CEILING - 1.0, Color("4a3324"))
		_box(fposmod(float(post) * 24.0 - run + 8.0, 168.0) - 14.0, FLOOR + 3.0, 6.0, 2.0, ROCK[2])
	_miner.stride = run / 16.0
	for puff: int in 3:
		var age: float = fposmod(_clock * 2.4 + float(puff) / 3.0, 1.0)
		var far: float = age * speed * 0.35
		var side: float = 1.0 + age * 3.0
		var tone: Color = Color(0.72, 0.62, 0.52, 0.6 * (1.0 - age))
		_box(_wide * 0.5 - 6.0 - far, FLOOR - 1.0 - side, side, side, tone)
	_put_miner(_wide * 0.5, FLOOR, MinerPainter.Pose.WALK)


## Bends under the lowest piton drag, those above it are quiet.
func _show_pitons() -> void:
	var step: float = (_wide - 34.0) / 3.0
	var pinned: int = int(stat)
	var before: Vector2 = Vector2(4.0, 16.0)
	for ledge: int in 3:
		var x: float = 10.0 + step * float(ledge + 1) - 6.0
		var top: float = 18.0 + float(ledge) * 8.0
		_box(x - step + 4.0, top + 3.0, step - 4.0, FLOOR - top - 2.0, ROCK[0])
		_box(x - step + 4.0, top + 3.0, step - 4.0, 1.0, ROCK[2])
		_box(x - 1.0, top + 3.0, 1.0, FLOOR - top - 2.0, ROCK[1])
		var bend: Vector2 = Vector2(x, top)
		_rope(before, bend)
		before = bend
	_rope(before, Vector2(_wide - 16.0, FLOOR - 16.0))
	for ledge: int in 3:
		var at: Vector2 = Vector2(4.0 + step * float(ledge + 1), 18.0 + float(ledge) * 8.0)
		if ledge < pinned:
			_box(at.x - 3.0, at.y - 1.0, 7.0, 3.0, Color("dfe6ec"))
			_box(at.x - 1.0, at.y + 2.0, 2.0, 7.0, Color("9aa6b2"))
			continue
		var beat: float = 0.5 + 0.5 * sin(_clock * 7.0 + float(ledge))
		var side: float = 3.0 + roundf(beat * 2.0)
		_box(at.x - side, at.y - side + 1.0, side * 2.0, side * 2.0, Color(WARN, 0.35))
		_box(at.x - 2.0, at.y - 1.0, 4.0, 4.0, MineActors.BEND)
	_put_miner(_wide - 11.0, FLOOR, MinerPainter.Pose.IDLE)


func _show_dynamite() -> void:
	var age: float = fposmod(_clock, 3.0)
	var sticks: int = int(stat)
	var side: float = 12.0
	var left: float = _wide - side * 3.0 - 8.0
	var blown: bool = age > 1.1 and sticks > 0
	for number: int in 9:
		var at: Vector2 = Vector2(
			left + float(number % 3) * side, FLOOR - side * float(number / 3 + 1)
		)
		if not blown:
			_block(at.x, at.y, side, ROCK)
			continue
		var fly: float = age - 1.1
		if fly < 0.9:
			var way: Vector2 = Vector2(float(number % 3) - 1.0, -1.4 + float(number / 3) * -0.4)
			var spot: Vector2 = at + way * fly * 46.0 + Vector2(4.0, fly * fly * 90.0)
			_box(spot.x, minf(spot.y, FLOOR - 4.0), 4.0, 4.0, ROCK[2])
	for stick: int in sticks:
		if blown and stick == 0:
			continue
		var x: float = left - 5.0 if stick == 0 else 4.0 + float(stick - 1) * 6.0
		_box(x, FLOOR - 9.0, 4.0, 9.0, Color("d8382f"))
		_box(x, FLOOR - 6.0, 4.0, 2.0, Color("f4e4c0"))
		if stick == 0:
			_box(x + 1.0, FLOOR - 12.0, 1.0, 3.0, Color("f4e4c0"))
			_box(x + float(int(age * 14.0) % 3), FLOOR - 14.0, 2.0, 2.0, Color("ffd98a"))
	if blown and age < 1.5:
		var burn: float = (age - 1.1) / 0.4
		draw_set_transform(Vector2.ZERO)
		var heart: Vector2 = Vector2(left + side * 1.5, FLOOR - side * 1.5) * _unit
		var power: float = 0.3 if Juice.fewer_flashes else 0.9
		LampGlow.draw(
			self, heart, 44.0 * _unit * (0.6 + burn), Color(1.0, 0.7, 0.35, power * (1.0 - burn))
		)
		_grid()
	_put_miner(24.0, FLOOR, MinerPainter.Pose.IDLE)


## A ring runs out, and what it touches glints.
func _show_scanner() -> void:
	var x: float = _wide * 0.5
	var reach: float = stat * 4.6
	var ring: float = fposmod(_clock * 0.7, 1.0) * reach
	var center: Vector2 = Vector2(x, FLOOR - 16.0)
	_box(0.0, 0.0, _wide, TALL + 4.0, Color(0.02, 0.02, 0.04, 0.72))
	for number: int in 10:
		var at: Vector2 = Vector2(5.0 + float(number) * (_wide - 9.0) / 9.0, 4.0)
		at.y = 5.0 if number % 2 == 0 else FLOOR + 6.0
		var far: float = at.distance_to(center)
		if far > reach:
			_gem(at.x, at.y, [Color("1a1518"), Color("2a2226"), Color("2a2226")])
			continue
		_gem(at.x, at.y)
		if absf(far - ring) < 7.0:
			_box(at.x - 4.0, at.y, 9.0, 1.0, Color("fff3c4"))
			_box(at.x, at.y - 4.0, 1.0, 9.0, Color("fff3c4"))
	if stat > 0.0:
		for dot: int in 48:
			var spot: Vector2 = center + Vector2.from_angle(TAU * float(dot) / 48.0) * ring
			_box(spot.x, spot.y, 1.0, 1.0, Color("7df08a", 1.0 - ring / reach * 0.7))
	_put_miner(x, FLOOR, MinerPainter.Pose.IDLE)


## A rock falls on the cable.
func _show_sheath() -> void:
	var age: float = fposmod(_clock, 2.6)
	var x: float = _wide * 0.42
	var line: float = FLOOR - 16.0
	var fall: float = CEILING + 6.0 + 170.0 * maxf(age - 0.4, 0.0) * maxf(age - 0.4, 0.0)
	var hits: bool = fall >= line - 7.0
	var held: bool = stat > 0.0
	var home: Vector2 = Vector2(0.0, line - 4.0)
	var hook: Vector2 = Vector2(_wide - 20.0, FLOOR - 16.0)
	if hits and not held:
		var limp: float = minf((age - 0.8) * 26.0, 14.0)
		_rope(home, Vector2(x - 8.0 - limp * 0.6, line - 4.0 + limp))
		_rope(Vector2(x + 8.0 + limp * 0.6, line + limp), hook, limp * 0.5)
	else:
		var tone: Color = Color("b9c4ce") if held else Color.TRANSPARENT
		_rope(home, Vector2(x, line + (2.0 if hits else 0.0)), 0.0, tone)
		_rope(Vector2(x, line + (2.0 if hits else 0.0)), hook, 0.0, tone)
	if held and hits:
		var slide: float = maxf(age - 0.95, 0.0)
		fall = minf(line - 7.0 + slide * slide * 150.0, FLOOR - 6.0)
		var aside: float = minf(slide * 34.0, 17.0)
		_boulder(x + aside, fall)
		for spark: int in 8:
			var share: float = (age - 0.75) * 2.4
			if share > 0.0 and share < 1.0:
				var way: Vector2 = Vector2.from_angle(float(spark) * 0.8) * share * 14.0
				_box(x + way.x, line + way.y, 2.0, 1.0, Color("ffe38a", 1.0 - share))
	else:
		_boulder(x, minf(fall, FLOOR - 6.0))
	var pose: MinerPainter.Pose = MinerPainter.Pose.IDLE
	_put_miner(_wide - 14.0, FLOOR, MinerPainter.Pose.HURT if hits and not held else pose)
	for plate: int in int(stat):
		_box(5.0 + float(plate) * 8.0, FLOOR + 3.0, 6.0, 4.0, Color("b9c4ce"))


func _boulder(x: float, y: float) -> void:
	_box(x - 4.0, y - 6.0, 9.0, 12.0, Color("0b0a0c"))
	_box(x - 6.0, y - 4.0, 13.0, 8.0, Color("0b0a0c"))
	_box(x - 5.0, y - 3.0, 11.0, 7.0, Color("6e6872"))
	_box(x - 3.0, y - 5.0, 7.0, 10.0, Color("6e6872"))
	_box(x - 3.0, y - 5.0, 5.0, 4.0, Color("a19aa4"))


## The cable lies on glowing rock and takes its color, slower in the jacket.
func _show_jacket() -> void:
	var left: float = _wide * 0.24
	var long: float = _wide * 0.34
	for tile: int in int(long / 10.0) + 1:
		_block(
			left + float(tile) * 10.0,
			FLOOR - 8.0,
			10.0,
			[Color("4a1a10"), Color("c8481c"), Color("ffb04a")]
		)
	var age: float = fposmod(_clock, 4.4)
	var heat: float = clampf(age / 2.2 * stat, 0.0, 1.0)
	var line: float = FLOOR - 11.0
	var tone: Color = MineActors.cable_color(cable).lerp(HOT, heat)
	_rope(Vector2(0.0, 22.0), Vector2(left, line), 0.0, MineActors.cable_color(cable))
	_rope(Vector2(left, line), Vector2(left + long + 6.0, line), 0.0, tone)
	_rope(Vector2(left + long + 6.0, line), Vector2(_wide - 20.0, FLOOR - 16.0))
	for tongue: int in int(heat * 9.0):
		var flick: float = 2.0 + 5.0 * heat * absf(sin(_clock * 9.0 + float(tongue) * 1.7))
		_box(left + 4.0 + float(tongue) * long / 9.0, line - flick, 2.0, flick, HOT)
		_box(
			left + 4.0 + float(tongue) * long / 9.0,
			line - flick * 0.4,
			1.0,
			flick * 0.4,
			Color("fff2b0")
		)
	_meter(left, 15.0, long, heat, HOT.lerp(WARN, heat))
	_put_miner(_wide - 13.0, FLOOR, MinerPainter.Pose.IDLE)


## He lies in the dark. The beacon calls, and a part of the ore still goes up.
func _show_beacon() -> void:
	var x: float = _wide * 0.42
	var saved: int = roundi(stat * 10.0)
	_miner.lamp_on = false
	_put_miner(x, FLOOR, MinerPainter.Pose.BLACKOUT)
	_box(0.0, 0.0, _wide, TALL + 4.0, Color(0.02, 0.02, 0.05, 0.45))
	var rise: float = clampf((fposmod(_clock, 3.2) - 0.7) / 1.5, 0.0, 1.0)
	for number: int in 10:
		var at: Vector2 = Vector2(_wide * 0.60 + float(number % 5) * 7.0, FLOOR - 3.0)
		at.y -= float(number / 5) * 6.0
		if number < saved:
			at.y -= rise * 44.0
			_gem(at.x, at.y)
		else:
			_gem(at.x, at.y, [Color("241a18"), Color("4a352a"), Color("5a4436")])
	if stat <= 0.0:
		return
	var turn: float = _clock * 4.0
	_box(x - 24.0, FLOOR - 7.0, 9.0, 7.0, Color("8e1c22"))
	_box(x - 22.0, FLOOR - 10.0, 5.0, 4.0, Color("ff5340"))
	_box(x - 26.0, FLOOR - 2.0, 13.0, 2.0, Color("57616c"))
	draw_set_transform(Vector2.ZERO)
	var lamp: Vector2 = Vector2(x - 19.0, FLOOR - 9.0) * _unit
	var power: float = 0.35 if Juice.fewer_flashes else 0.45 + 0.35 * sin(turn)
	LampGlow.draw(self, lamp, 40.0 * _unit, Color(1.0, 0.3, 0.24, power))
	_grid()


## A sheet of the chart with the old rooms the map knows of.
func _show_survey() -> void:
	var left: float = _wide * 0.5 - 38.0
	_box(left - 1.0, 5.0, 78.0, 45.0, Color("3a2a1c"))
	_box(left, 6.0, 76.0, 43.0, Color("e6d3a4"))
	for fold: int in 3:
		_box(left + 19.0 * float(fold + 1), 6.0, 1.0, 43.0, Color("c9b27e"))
	for tunnel: int in 5:
		_box(
			left + 6.0 + float(tunnel) * 13.0,
			14.0 + float(tunnel * 11 % 24),
			16.0,
			1.0,
			Color("a58a58")
		)
	_box(left + 37.0, 6.0, 2.0, 40.0, Color("7a5a3a"))
	var shown: int = int(stat)
	for room: int in 9:
		var at: Vector2 = Vector2(left + 5.0 + float(room * 29 % 66), 10.0 + float(room * 17 % 33))
		if room >= shown:
			continue
		var age: float = fposmod(_clock, 4.0) - 0.16 * float(room)
		if age < 0.0:
			continue
		var side: float = 9.0 if age < 0.12 else 7.0
		_box(at.x, at.y, side, side - 1.0, Color("a8342a"))
		_box(at.x + 1.0, at.y + 1.0, side - 2.0, side - 3.0, Color("e6d3a4"))
		_box(at.x + 2.0, at.y + 2.0, 3.0, 2.0, Color("a8342a"))
