extends TestCase
## Les adversaires de data/enemies/ se chargent et sont valides.

const ENEMIES_DIR: String = "res://data/enemies"


func test_every_enemy_plan_is_valid() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(ENEMIES_DIR)
	check(files.size() > 0, "au moins un adversaire")
	for file_name: String in files:
		if not file_name.ends_with(".tres"):
			continue
		var plan: EnemyPlan = load(ENEMIES_DIR.path_join(file_name)) as EnemyPlan
		check(plan != null, "%s est un EnemyPlan" % file_name)
		if plan == null:
			continue
		check(plan.placements.size() > 0, "%s : la suite n'est pas vide" % file_name)
		for placement: EnemyPlacement in plan.placements:
			check(placement != null and (placement.card != null or placement.strange_copy), "%s : chaque ligne a une carte (ou une copie étrange)" % file_name)
			check(Board.is_valid_lane(placement.lane), "%s : couloir valide" % file_name)
