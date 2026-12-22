extends GdUnitTestSuite
## GDScript keeps a plain [...] inside an Array[PackedVector2Array] as an untyped array, and
## typed code then reads other memory than its own: wrong numbers on a good day, a crash on a
## bad one. So every such table is written with packed arrays by name.

const ROOTS: PackedStringArray = ["res://src", "res://tools"]


func test_tables_of_packed_arrays_hold_packed_arrays() -> void:
	var table: RegEx = RegEx.create_from_string("Array\\[Packed\\w+\\] = \\[\\s*\\[")
	var wrong: PackedStringArray = PackedStringArray()
	for root: String in ROOTS:
		for path: String in _scripts(root):
			if table.search(FileAccess.get_file_as_string(path)) != null:
				wrong.append(path)
	assert_array(Array(wrong)).is_empty()


func _scripts(folder: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(inner)))
	return found
