extends SceneTree
## 3e étape de la sculpture : range les maillages de Sculptor.exe dans art/figures.
##   godot --headless --path . --script res://tools/sculpt/pack_figures.gd -- <dossier>


func _init() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for file: String in DirAccess.get_files_at(arguments[0]):
		if file.ends_with(".mesh") and (arguments.size() < 2 or file.get_basename() in arguments):
			_pack(arguments[0] + "/" + file, "res://art/figures/%s" % file.get_basename())
	quit()


## Les matières qui suivent la bouche vont dans un maillage à part (« _face »).
func _pack(from: String, to: String) -> void:
	var data := FileAccess.open(from, FileAccess.READ)
	var still := ArrayMesh.new()
	var face := ArrayMesh.new()
	face.add_blend_shape(&"mouth")
	face.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i: int in data.get_32():
		var stuff: int = data.get_32()
		var points: int = data.get_32()
		var corners: int = data.get_32()
		var moves: bool = data.get_32() == 1
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = data.get_buffer(points * 12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = data.get_buffer(points * 12).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = data.get_buffer(points * 16).to_color_array()
		var shapes: Array[Array] = []
		if moves:
			var opened: Array = []
			opened.resize(Mesh.ARRAY_MAX)
			opened[Mesh.ARRAY_VERTEX] = data.get_buffer(points * 12).to_vector3_array()
			opened[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
			shapes.append(opened)
		arrays[Mesh.ARRAY_INDEX] = data.get_buffer(corners * 4).to_int32_array()
		var mesh: ArrayMesh = face if moves else still
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, {}, 0 if moves else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		mesh.surface_set_name(mesh.get_surface_count() - 1, str(stuff))
	for made: Array in [[still, to + ".res"], [face, to + "_face.res"]]:
		if (made[0] as ArrayMesh).get_surface_count() > 0:
			var error: int = ResourceSaver.save(made[0], made[1], ResourceSaver.FLAG_COMPRESS)
			print("%s : %d matières, erreur %d" % [made[1], (made[0] as ArrayMesh).get_surface_count(), error])
