extends SceneTree
## Cuts the filmed shots (tools/autoplay_trailer.gd) to the bars of the music, renders the music
## and writes trailer.mov, twelve frames of it as one picture, and the thumbnail.
##   godot --headless --path . -s res://tools/build_trailer.gd -- --out=<folder>
## The folder holds shot_<name>.avi. Run all of it with tools\trailer.cmd.

const Reel := preload("res://tools/store/film_reel.gd")
const Mov := preload("res://tools/store/film_mov.gd")
const Score := preload("res://tools/store/trailer_score.gd")
const FPS: int = 60
const SIZE: Vector2i = Vector2i(1920, 1080)
## The order of the film: name of the shot and its length in bars of the music.
const CUT: Array[Array] = [
	["hook", 1.0],
	["mole", 1.0],
	["start", 1.0],
	["cut", 1.0],
	["eel", 1.0],
	["crab", 1.0],
	["vault", 1.0],
	["living", 1.0],
	["heart1", 0.75],
	["heart3", 0.75],
	["heart5", 0.75],
	["heart6", 0.75],
	["haul", 1.0],
	["home", 2.0],
	["title", 2.0],
]
const EFFECTS: float = 0.75
const MUSIC: float = 1.0
const SHEET: Vector2i = Vector2i(4, 3)


func _init() -> void:
	var out: String = "."
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	quit(0 if _build(out) else 1)


func _build(out: String) -> bool:
	var frames: Array[PackedByteArray] = []
	var sound: PackedFloat32Array = PackedFloat32Array()
	var rate: int = 48000
	for part: Array in CUT:
		var reel: Reel = Reel.new()
		var bars: float = part[1]
		var path: String = "%s/shot_%s.avi" % [out, part[0]]
		if not reel.read(path, bars * Score.BAR, FPS):
			printerr("No shot in %s" % path)
			return false
		var first: Image = Image.new()
		if first.load_jpg_from_buffer(reel.frames[0]) != OK or first.get_size() != SIZE:
			printerr("%s is %s, not %s" % [path, first.get_size(), SIZE])
			return false
		rate = reel.rate
		frames.append_array(reel.frames)
		sound.append_array(_faded(reel.sound))
	var mov: Mov = Mov.new()
	mov.fps = FPS
	mov.size = SIZE
	mov.rate = rate
	var file: String = out + "/trailer.mov"
	if mov.write(file, frames, _mixed(sound, rate)) != OK:
		return false
	_pictures(out, frames)
	print("TRAILER %.1f s, %d frames, %s" % [float(frames.size()) / FPS, frames.size(), file])
	return true


## A few milliseconds at both ends of a shot, so no cut clicks.
func _faded(sound: PackedFloat32Array) -> PackedFloat32Array:
	var edge: int = mini(1200, sound.size() / 2)
	for at: int in edge:
		var share: float = float(at) / float(edge)
		sound[at] *= share
		sound[sound.size() - 1 - at] *= share
	return sound


## The music under the sounds of the game, as 16 bit.
func _mixed(sound: PackedFloat32Array, rate: int) -> PackedByteArray:
	var left: PackedFloat32Array = PackedFloat32Array()
	var right: PackedFloat32Array = PackedFloat32Array()
	for stem: MusicStem in MusicRenderer.new().render(Score.theme()):
		var other: PackedFloat32Array = stem.right if stem.is_stereo() else stem.left
		if left.size() < stem.frames():
			left.resize(stem.frames())
			right.resize(stem.frames())
		for at: int in stem.frames():
			left[at] += stem.left[at]
			right[at] += other[at]
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(sound.size() * 2)
	var pace: float = float(MusicVoices.RATE) / float(rate)
	var count: int = sound.size() / 2
	var close: float = float(rate) * 1.2
	for at: int in count:
		var place: float = float(at) * pace
		var low: int = int(place)
		var end: float = minf(float(count - at) / close, 1.0)
		for side: int in 2:
			var music: PackedFloat32Array = left if side == 0 else right
			var tone: float = 0.0
			if low + 1 < music.size():
				tone = lerpf(music[low], music[low + 1], place - float(low))
			var sum: float = tone * MUSIC + sound[at * 2 + side] * EFFECTS
			bytes.encode_s16((at * 2 + side) * 2, int(tanh(sum) * end * 32000.0))
	return bytes


## Twelve moments of the film, and the first good one at full size.
func _pictures(out: String, frames: Array[PackedByteArray]) -> void:
	var sheet: Image = Image.create_empty(SHEET.x * 480, SHEET.y * 270, false, Image.FORMAT_RGB8)
	for number: int in SHEET.x * SHEET.y:
		var at: int = int((float(number) + 0.5) / float(SHEET.x * SHEET.y) * float(frames.size()))
		var picture: Image = Image.new()
		if picture.load_jpg_from_buffer(frames[at]) != OK:
			continue
		if number == 0:
			picture.save_png(out + "/trailer_thumbnail.png")
		picture.resize(480, 270, Image.INTERPOLATE_LANCZOS)
		picture.convert(Image.FORMAT_RGB8)
		var corner: Vector2i = Vector2i(number % SHEET.x * 480, number / SHEET.x * 270)
		sheet.blit_rect(picture, Rect2i(0, 0, 480, 270), corner)
	sheet.save_png(out + "/trailer_sheet.png")
