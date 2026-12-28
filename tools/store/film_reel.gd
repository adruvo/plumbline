extends RefCounted
## One film written by Godot (--write-movie, AVI with JPEG frames and 16 bit sound), cut down to the
## part between the last two stretches of black. Nothing is packed again: frames stay as they are.

var frames: Array[PackedByteArray] = []
## Interleaved left and right, -1 to 1, at rate.
var sound: PackedFloat32Array = PackedFloat32Array()
var rate: int = 48000

var _path: String


## Reads the shot out of a film. Empty when there is no black before and after it.
func read(path: String, seconds: float, fps: int) -> bool:
	_path = path
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var places: Array[Vector2i] = []
	var tones: Array[Vector2i] = []
	file.seek(12)
	while file.get_position() < file.get_length() - 8:
		var id: String = file.get_buffer(4).get_string_from_ascii()
		var size: int = file.get_32()
		var here: int = file.get_position()
		if id == "LIST":
			file.seek(here + 4)
			continue
		if id == "strf" and size == 16 or id == "strf" and size == 18:
			file.seek(here + 4)
			rate = file.get_32()
		elif id == "00db" or id == "00dc":
			places.append(Vector2i(here, size))
		elif id == "01wb":
			tones.append(Vector2i(here, size))
		file.seek(here + size + size % 2)
	var span: Vector2i = _between_black(places)
	var wanted: int = roundi(seconds * float(fps))
	if span.y - span.x < wanted:
		printerr("%s: %d frames, %d wanted" % [path, span.y - span.x, wanted])
		return false
	for at: int in range(span.x, span.x + wanted):
		file.seek(places[at].x)
		frames.append(file.get_buffer(places[at].y))
		if at < tones.size():
			file.seek(tones[at].x)
			var bytes: PackedByteArray = file.get_buffer(tones[at].y)
			for place: int in range(0, bytes.size() - 1, 2):
				sound.append(float(bytes.decode_s16(place)) / 32768.0)
	return true


## The first frame of the shot and the one after its last. Black frames are all of one size.
func _between_black(places: Array[Vector2i]) -> Vector2i:
	var black: int = places[-1].y
	var last: int = places.size() - 1
	while last > 0 and absi(places[last].y - black) < 64:
		last -= 1
	var first: int = last
	while first > 0 and absi(places[first - 1].y - black) >= 64:
		first -= 1
	return Vector2i(first, last + 1)
