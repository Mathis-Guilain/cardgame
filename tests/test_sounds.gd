extends TestCase
## Les sons : chaque son demandé dans le code existe, chaque personnage a une voix.


func test_every_sound_used_in_the_code_exists() -> void:
	var pattern := RegEx.create_from_string("(?:_sfx|Sounds\\.play)\\(&\"(\\w+)\"")
	var used: Array[String] = []
	var code: String = ""
	for file_name: String in DirAccess.get_files_at("res://scripts/ui"):
		if not file_name.ends_with(".gd"):
			continue
		var text: String = FileAccess.get_file_as_string("res://scripts/ui/" + file_name)
		code += text
		for found: RegExMatch in pattern.search_all(text):
			if not used.has(found.get_string(1)) and file_name != "sounds.gd":
				used.append(found.get_string(1))
	check(used.size() >= 25, "les sons sont branchés (%d)" % used.size())
	for sound: String in used:
		check(ResourceLoader.exists(Sounds.SFX_PATH % sound), "le son « %s » existe" % sound)
	for file_name: String in DirAccess.get_files_at("res://audio/sfx"):
		if file_name.ends_with(".wav"):
			check(code.contains("&\"%s\"" % file_name.get_basename()), "« %s » sert dans le jeu" % file_name)


func test_every_character_has_a_voice() -> void:
	for file_name: String in DirAccess.get_files_at("res://data/enemies"):
		if file_name.ends_with(".tres"):
			var plan := load("res://data/enemies/" + file_name) as EnemyPlan
			if plan.look != &"":
				check(Sounds.has_voice(plan.look), "%s a une voix" % plan.look)
	for ally: StringName in [&"ermine", &"sergeant_bolt", &"music_box"]:
		check(Sounds.has_voice(ally), "%s a une voix" % ally)


func test_volume_is_remembered() -> void:
	var before: String = Sounds.settings_path
	Sounds.settings_path = "user://test_settings.cfg"
	Sounds.set_volume(0.3)
	check(is_equal_approx(Sounds.volume(), 0.3), "le volume est gardé")
	Sounds.set_volume(0.0)
	check(AudioServer.is_bus_mute(0), "à zéro : muet")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sounds.settings_path))
	check(is_equal_approx(Sounds.volume(), Sounds.DEFAULT_VOLUME), "sans réglage : volume normal")
	Sounds.settings_path = before
	Sounds._apply_volume(Sounds.volume())


func test_voice_stops_when_the_player_skips() -> void:
	var sounds := Sounds.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(sounds)
	Sounds._current = sounds
	Sounds.talk(&"old_man", 5.0)
	check_eq(sounds.voice, &"old_man", "le vieux monsieur parle")
	Sounds.hush()
	check_eq(sounds.voice, &"", "silence")
	Sounds.talk(&"personne", 5.0)
	check_eq(sounds.voice, &"", "sans voix : silence, sans erreur")
	Sounds._current = null
	sounds.free()
