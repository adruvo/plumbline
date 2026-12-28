extends SceneTree
## Paints every picture a Steam page and the Steam library ask for, in code, into a folder
## outside the repository. Needs no window.
##   godot --headless --path . -s res://tools/build_store_art.gd -- --out=<folder> [--ideas]
## --ideas: the three ideas side by side, large and at the smallest size of the shop.
## The page background is the same rock without the name, darker, so the page stays readable.
## Sizes: Steamworks documentation, "Store Graphical Assets" and "Library Assets" (2026-12).

const Art := preload("res://tools/store/store_art.gd")
const CHOSEN: String = "haul"
## Name of the file, width and height, screen pixels of a painted pixel, 1 with the name on it.
const FILES: Dictionary[String, Vector4i] = {
	"store_header_920x430": Vector4i(920, 430, 3, 1),
	"store_small_462x174": Vector4i(462, 174, 2, 1),
	"store_main_1232x706": Vector4i(1232, 706, 4, 1),
	"store_vertical_748x896": Vector4i(748, 896, 4, 1),
	"library_capsule_600x900": Vector4i(600, 900, 3, 1),
	"library_header_920x430": Vector4i(920, 430, 3, 1),
	"library_hero_3840x1240": Vector4i(3840, 1240, 8, 0),
	"page_background_1438x810": Vector4i(1438, 810, 5, 0)
}
const SMALLEST: Vector2i = Vector2i(231, 87)


func _init() -> void:
	var out: String = "user://store"
	var ideas: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
		elif argument == "--ideas":
			ideas = true
	DirAccess.make_dir_recursive_absolute(out)
	if ideas:
		for idea: String in Art.IDEAS + PackedStringArray([CHOSEN]):
			_save(Art.paint(idea, Vector2i(1232, 706), 4), "%s/idea_%s_main" % [out, idea])
			var small: Image = Art.paint(idea, Vector2i(462, 174), 2)
			_save(small, "%s/idea_%s_small" % [out, idea])
			small.resize(SMALLEST.x, SMALLEST.y, Image.INTERPOLATE_LANCZOS)
			_save(small, "%s/idea_%s_smallest" % [out, idea])
	else:
		for file: String in FILES:
			var form: Vector4i = FILES[file]
			var picture: Image = Art.paint(CHOSEN, Vector2i(form.x, form.y), form.z, form.w == 1)
			if file.begins_with("page"):
				picture.adjust_bcs(0.45, 0.9, 0.8)
			_save(picture, "%s/%s" % [out, file])
		_save(Art.logo(Vector2i(1280, 720), 4), "%s/library_logo_1280x720" % out)
	print("Shop pictures written to %s" % out)
	quit(0)


func _save(picture: Image, path: String) -> void:
	if picture.save_png(path + ".png") != OK:
		push_error("Could not write %s" % path)
