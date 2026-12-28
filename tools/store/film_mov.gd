extends RefCounted
## Writes frames (JPEG) and sound (16 bit stereo) as a QuickTime file, which Steam takes as it is.
## No program from elsewhere is needed for it.

var fps: int = 60
var rate: int = 48000
var size: Vector2i = Vector2i(1920, 1080)


func write(path: String, frames: Array[PackedByteArray], sound: PackedByteArray) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.big_endian = true
	file.store_buffer(_atom("ftyp", "qt  ".to_ascii_buffer() + _u32(0) + "qt  ".to_ascii_buffer()))
	var head_at: int = file.get_position()
	file.store_32(0)
	file.store_buffer("mdat".to_ascii_buffer())
	var pictures: PackedInt64Array = PackedInt64Array()
	var tones: PackedInt64Array = PackedInt64Array()
	var share: int = rate / fps * 4
	for at: int in frames.size():
		pictures.append(file.get_position())
		file.store_buffer(frames[at])
		tones.append(file.get_position())
		file.store_buffer(sound.slice(at * share, (at + 1) * share))
	var end: int = file.get_position()
	file.store_buffer(_movie(frames, pictures, tones))
	file.seek(head_at)
	file.store_32(end - head_at)
	file.close()
	return OK


func _movie(
	frames: Array[PackedByteArray], pictures: PackedInt64Array, tones: PackedInt64Array
) -> PackedByteArray:
	var long: int = frames.size() * 1000 / fps
	var head: PackedByteArray = _u32(0) + _u32(0) + _u32(0) + _u32(1000) + _u32(long)
	head += _u32(0x10000) + _u16(0x100) + _zero(10) + _matrix() + _zero(24) + _u32(3)
	var sizes: PackedByteArray = _u32(0) + _u32(0) + _u32(frames.size())
	for frame: PackedByteArray in frames:
		sizes += _u32(frame.size())
	var video: PackedByteArray = _zero(6) + _u16(1) + _zero(16) + _u16(size.x) + _u16(size.y)
	video += (
		_u32(0x480000) + _u32(0x480000) + _u32(0) + _u16(1) + _zero(32) + _u16(24) + _u16(65535)
	)
	var audio: PackedByteArray = _zero(6) + _u16(1) + _zero(8) + _u16(2) + _u16(16) + _zero(4)
	audio += _u32(rate << 16)
	var share: int = rate / fps
	return _atom(
		"moov",
		(
			_atom("mvhd", head)
			+ _track(
				1,
				long,
				size,
				"vide",
				_atom("vmhd", _u32(1) + _zero(8)),
				_table("jpeg", video, frames.size(), 1, 1, _atom("stsz", sizes), pictures),
				Vector2i(fps, frames.size())
			)
			+ _track(
				2,
				long,
				Vector2i.ZERO,
				"soun",
				_atom("smhd", _zero(8)),
				_table(
					"sowt",
					audio,
					frames.size() * share,
					1,
					share,
					_atom("stsz", _u32(0) + _u32(4) + _u32(frames.size() * share)),
					tones
				),
				Vector2i(rate, frames.size() * share)
			)
		)
	)


func _track(
	id: int,
	long: int,
	shown: Vector2i,
	kind: String,
	head: PackedByteArray,
	table: PackedByteArray,
	clock: Vector2i
) -> PackedByteArray:
	var track: PackedByteArray = _u32(15) + _u32(0) + _u32(0) + _u32(id) + _u32(0) + _u32(long)
	track += _zero(8) + _u16(0) + _u16(0) + _u16(0 if kind == "vide" else 0x100) + _u16(0)
	track += _matrix() + _u32(shown.x << 16) + _u32(shown.y << 16)
	var time: PackedByteArray = _zero(12) + _u32(clock.x) + _u32(clock.y) + _u32(0)
	var link: PackedByteArray = _atom("dref", _u32(0) + _u32(1) + _atom("alis", _u32(1)))
	var data: PackedByteArray = _handler("dhlr", "alis") + _atom("dinf", link) + table
	var media: PackedByteArray = _atom("mdhd", time) + _handler("mhlr", kind)
	media += _atom("minf", head + data)
	return _atom("trak", _atom("tkhd", track) + _atom("mdia", media))


func _handler(sort: String, kind: String) -> PackedByteArray:
	return _atom("hdlr", _u32(0) + sort.to_ascii_buffer() + kind.to_ascii_buffer() + _zero(13))


## step: ticks of one sample, group: samples of a chunk.
func _table(
	codec: String,
	about: PackedByteArray,
	count: int,
	step: int,
	group: int,
	sizes: PackedByteArray,
	places: PackedInt64Array
) -> PackedByteArray:
	var chunks: PackedByteArray = _u32(0) + _u32(places.size())
	for place: int in places:
		chunks += _u32(place)
	return _atom(
		"stbl",
		(
			_atom("stsd", _u32(0) + _u32(1) + _atom(codec, about))
			+ _atom("stts", _u32(0) + _u32(1) + _u32(count) + _u32(step))
			+ _atom("stsc", _u32(0) + _u32(1) + _u32(1) + _u32(group) + _u32(1))
			+ sizes
			+ _atom("stco", chunks)
		)
	)


func _matrix() -> PackedByteArray:
	var all: PackedByteArray = PackedByteArray()
	for part: int in [0x10000, 0, 0, 0, 0x10000, 0, 0, 0, 0x40000000]:
		all += _u32(part)
	return all


func _atom(id: String, body: PackedByteArray) -> PackedByteArray:
	return _u32(body.size() + 8) + id.to_ascii_buffer() + body


func _u32(value: int) -> PackedByteArray:
	return PackedByteArray([value >> 24 & 255, value >> 16 & 255, value >> 8 & 255, value & 255])


func _u16(value: int) -> PackedByteArray:
	return PackedByteArray([value >> 8 & 255, value & 255])


func _zero(count: int) -> PackedByteArray:
	var none: PackedByteArray = PackedByteArray()
	none.resize(count)
	return none
