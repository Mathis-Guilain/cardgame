extends SceneTree
## Transforme les dessins .svg d'un dossier (et de ses sous-dossiers) en .png pour Engraver.
##   godot --headless --path . --script res://tools/engrave/rasterize.gd -- <dossier> [partie/total]

func _init() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var share: PackedStringArray = (words[1] if words.size() > 1 else "1/1").split("/")
	var count: int = 0
	for folder: String in ["cards", "cards/strange", "memories", "frames"]:
		var place: String = "%s/%s" % [words[0], folder]
		if not DirAccess.dir_exists_absolute(place):
			continue
		for file: String in DirAccess.get_files_at(place):
			if not file.ends_with(".svg"):
				continue
			count += 1
			if count % int(share[1]) != int(share[0]) - 1:
				continue
			var image := Image.new()
			image.load_svg_from_string(FileAccess.get_file_as_string("%s/%s" % [place, file]), 1.0)
			image.convert(Image.FORMAT_RGB8)
			image.save_png("%s/%s.png" % [place, file.get_basename()])
	quit()
