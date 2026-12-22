extends SceneTree
## Compresse les pistes fabriquées par tools/make_music.py et les range dans audio/music.
## Usage : godot --headless --path . --script res://tools/pack_music.gd -- <dossier des .wav>


func _init() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("res://audio/music")
	for file_name: String in DirAccess.get_files_at(folder):
		if not file_name.ends_with(".wav"):
			continue
		var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(folder.path_join(file_name), { "compress/mode": 2 })
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		var target: String = "res://audio/music/%s.res" % file_name.get_basename()
		print(target, " ", stream.loop_end, " ", error_string(ResourceSaver.save(stream, target)))
	quit()
