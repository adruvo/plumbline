extends SceneTree
## How dark a picture is: the share of its pixels under 40 of 255, and the middle of all of them.
## A layer whose normal picture has more than MOST percent of them is mud on a phone in daylight.
##   tools\darkness.cmd out\autoplay_1280 kiln     every picture there with "kiln" in its name

const DARK: int = 40
const MOST: float = 55.0
## Every which pixel is read, each way: enough for a tenth of a percent.
const STEP: int = 2


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		print("usage: tools\\darkness.cmd <folder> [part of a name]")
		quit(2)
		return
	var folder: String = args[0].replace("\\", "/")
	var part: String = args[1] if args.size() > 1 else ""
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	var over: int = 0
	for file: String in files:
		if file.get_extension() != "png" or not (part.is_empty() or file.contains(part)):
			continue
		var image: Image = Image.load_from_file(folder.path_join(file))
		if image == null:
			continue
		var found: Vector2 = measure(image)
		over += 1 if found.x > MOST else 0
		print("%5.1f %% dark, middle %3d  %s" % [found.x, int(found.y), file])
	print("%d pictures over %d %%" % [over, int(MOST)])
	quit(0)


## Percent of the pixels under DARK, and the median of the brightness.
static func measure(image: Image) -> Vector2:
	var grey: Image = image.duplicate()
	grey.convert(Image.FORMAT_L8)
	var bytes: PackedByteArray = grey.get_data()
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(256)
	var total: int = 0
	for y: int in range(0, grey.get_height(), STEP):
		for x: int in range(0, grey.get_width(), STEP):
			counts[bytes[y * grey.get_width() + x]] += 1
			total += 1
	var dark: int = 0
	for value: int in DARK:
		dark += counts[value]
	var middle: int = 0
	var passed: int = counts[0]
	while passed * 2 < total:
		middle += 1
		passed += counts[middle]
	return Vector2(float(dark) * 100.0 / float(maxi(total, 1)), float(middle))
