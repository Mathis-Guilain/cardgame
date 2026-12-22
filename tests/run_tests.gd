extends SceneTree
## Lanceur de tests maison, sans fenêtre.
##
## Usage (depuis le dossier du projet) :
##   godot --headless --script res://tests/run_tests.gd
## Seulement certains fichiers (ex. test_zone_2.gd et test_combat.gd) :
##   godot --headless --script res://tests/run_tests.gd -- --only=zone_2,combat
## Seulement une part des tests, pour en lancer plusieurs en même temps (ex. 1 sur 3) :
##   godot --headless --script res://tests/run_tests.gd -- --only=ui_table --part=1/3
##
## Il exécute toutes les fonctions `test_*` des fichiers tests/test_*.gd,
## affiche le résultat, puis quitte avec le code 0 si tout passe, 1 sinon.

const TESTS_DIR: String = "res://tests"


var _started: bool = false


## On attend la première image : les scènes ajoutées à l'arbre sont alors
## vraiment « prêtes » (leur _ready est appelé), ce qui sert aux tests d'interface.
func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	var passed: int = 0
	var failed: int = 0
	# Les erreurs de script (un test qui plante) comptent comme des échecs.
	var errors := ErrorCounter.new()
	OS.add_logger(errors)

	var part: PackedInt32Array = _part()
	var index: int = -1
	for file_name: String in _test_files():
		var script: GDScript = load(TESTS_DIR.path_join(file_name)) as GDScript
		# Un script avec une erreur de syntaxe se « charge » quand même, mais ne
		# peut pas être instancié : on le compte comme un échec.
		if script == null or not script.can_instantiate():
			print("ÉCHEC  impossible de charger %s" % file_name)
			failed += 1
			continue

		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			index += 1
			if index % part[1] != part[0] - 1:
				continue
			var test: TestCase = script.new() as TestCase
			var errors_before: int = errors.script_errors
			test.call(method_name)
			if errors.script_errors > errors_before:
				test.failures.append("le test a planté : %s" % errors.last_message)
			if test.failures.is_empty():
				print("ok     %s > %s" % [file_name, method_name])
				passed += 1
			else:
				print("ÉCHEC  %s > %s" % [file_name, method_name])
				for failure: String in test.failures:
					print("         - %s" % failure)
				failed += 1

	print("")
	print("%d test(s) réussi(s), %d en échec." % [passed, failed])
	OS.remove_logger(errors)
	quit(0 if failed == 0 else 1)


## Liste triée des fichiers tests/test_*.gd.
func _test_files() -> Array[String]:
	var only: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	var files: Array[String] = []
	for file_name: String in DirAccess.get_files_at(TESTS_DIR):
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and file_name != "test_case.gd":
			if only.is_empty() or only.has(file_name.trim_prefix("test_").trim_suffix(".gd")):
				files.append(file_name)
	files.sort()
	return files


## L'option --part=k/n : [k, n] ([1, 1] = tous les tests).
func _part() -> PackedInt32Array:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			var numbers: PackedStringArray = arg.trim_prefix("--part=").split("/")
			if numbers.size() == 2 and int(numbers[1]) > 0:
				return PackedInt32Array([int(numbers[0]), int(numbers[1])])
	return PackedInt32Array([1, 1])
