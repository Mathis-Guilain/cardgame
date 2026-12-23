extends TestCase
## Le menu de debug : chaque saut mène au bon combat, et gagner ou perdre suit le vrai jeu.

const SCENE: String = "res://scenes/combat_table.tscn"
## Un fichier par processus : les tests peuvent tourner en plusieurs morceaux à la fois.
var save_path: String = "user://test_debug_menu_%d.json" % OS.get_process_id()


func open_at(number: int, index: int, kept: ZoneRun = null) -> Node3D:
	SaveGame.write(DebugMenu.make_run(number, index, kept), {}, save_path)
	var table: Node3D = (load(SCENE) as PackedScene).instantiate() as Node3D
	table.instant = true
	table.save_path = save_path
	table.resume_save = true
	(Engine.get_main_loop() as SceneTree).root.add_child(table)
	table.add_child(DebugMenu.new(table))
	return table


func menu_of(table: Node3D) -> DebugMenu:
	for child: Node in table.get_children():
		if child is DebugMenu:
			return child as DebugMenu
	return null


func skip_dialogue(table: Node3D) -> void:
	while table._dialogue.visible:
		table._dialogue.advance()


func close_table(table: Node3D) -> void:
	table.free()
	SaveGame.erase(save_path)


func test_absent_from_the_normal_game() -> void:
	check(not DebugMenu.is_enabled(), "pas de menu de debug hors de l'éditeur et de la version Debug")


func test_every_stop_opens_the_right_fight() -> void:
	for number: int in range(1, DebugMenu.ZONE_COUNT + 1):
		var zone: ZoneData = DebugMenu.zone_at(number)
		for index: int in zone.encounters.size() + 1:
			var table := open_at(number, index)
			skip_dialogue(table)
			var where: String = "zone %d, combat %d" % [number, index + 1]
			check_eq(table.run.zone, zone, where)
			check_eq(table.run.stage, ZoneRun.Stage.COMBAT, "%s : on se bat" % where)
			check_eq(table.run.encounter_index, index, "%s : le bon combat" % where)
			check(menu_of(table).can_finish(true) and menu_of(table).can_finish(false), "%s : on peut le finir" % where)
			close_table(table)


func test_winning_and_losing_follow_the_real_game() -> void:
	for number: int in range(1, 7):
		var table := open_at(number, 1)
		menu_of(table).finish(true)
		check_eq(table.combat.outcome, Balance.Outcome.PLAYER_WON, "zone %d : gagné" % number)
		table._on_continue_pressed()
		check_eq(table.run.stage, ZoneRun.Stage.EVENT_CHOICE, "zone %d : choix d'événement" % number)
		close_table(table)
		table = open_at(number, 1)
		menu_of(table).finish(false)
		check_eq(table.combat.outcome, Balance.Outcome.ENEMY_WON, "zone %d : perdu" % number)
		table._on_continue_pressed()
		check_eq(table.run.stage, ZoneRun.Stage.CARD_CREATION if number > 1 else ZoneRun.Stage.COMBAT, "zone %d : la vraie défaite" % number)
		close_table(table)


func test_after_the_bosses() -> void:
	var table := open_at(6, DebugMenu.AFTER_BOSS)
	skip_dialogue(table)
	check(table.run.on_projection, "la projection")
	check(not menu_of(table).can_finish(true), "elle ne se gagne pas")
	menu_of(table).finish(false)
	check(table.run.stage in [ZoneRun.Stage.SACRIFICE, ZoneRun.Stage.ZONE_DONE], "puis le sacrifice")
	close_table(table)
	for frees: bool in [true, false]:
		table = open_at(7, DebugMenu.AFTER_BOSS)
		skip_dialogue(table)
		check(table.run.on_child, "la carte de l'enfant")
		menu_of(table).finish(frees)
		check_eq(table.run.stage, ZoneRun.Stage.ENDING, "la fin")
		check_eq(table.run.child_spared, not frees, "la fin demandée")
		close_table(table)


func test_decks_follow_the_story() -> void:
	var names := func(run: ZoneRun) -> Array: return run.deck.map(func(card: CardData) -> StringName: return card.id)
	var attic: ZoneRun = DebugMenu.make_run(5, 0)
	check_eq(attic.stage, ZoneRun.Stage.BETRAYAL, "la Naine trahit en entrant au grenier")
	var gnome: StringName = attic.zone.traitor_card.id
	check(names.call(DebugMenu.make_run(4, 0)).has(gnome), "elle est encore là en zone 4")
	check(not names.call(DebugMenu.make_run(5, 2)).has(gnome) and not names.call(DebugMenu.make_run(6, 0)).has(gnome), "puis plus jamais")
	var hero: StringName = DebugMenu.zone_at(6).hero_card.id
	check(names.call(DebugMenu.make_run(6, 0)).has(hero) and not names.call(DebugMenu.make_run(7, 0)).has(hero), "le Sergent part après la zone 6")
	var mine: ZoneRun = DebugMenu.make_run(1, 0)
	mine.money = 33
	var kept: ZoneRun = DebugMenu.make_run(3, 1, mine)
	check_eq(kept.deck.size(), mine.deck.size(), "deck gardé")
	check_eq(kept.money, 33, "argent gardé")
