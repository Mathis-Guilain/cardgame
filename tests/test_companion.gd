extends TestCase
## Retours de la 11e partie : le Sergent Boulon parle davantage, l'Esquimau n'existe plus,
## les personnages ont un dos, et rien ne traverse le décor.

const TABLE: PackedScene = preload("res://scenes/combat_table.tscn")
const SERGEANT: CardData = preload("res://data/cards/sergeant_bolt.tres")
const GNOME: CardData = preload("res://data/cards/garden_gnome.tres")


func zone(number: int) -> ZoneData:
	return load("res://data/zones/zone_%d.tres" % number) as ZoneData


func run_of(number: int, cards: Array[CardData]) -> ZoneRun:
	var deck := DeckData.new()
	deck.cards = cards
	return ZoneRun.new(zone(number), deck)


func test_sergeant_speaks_on_entering_zones_3_to_6() -> void:
	for number: int in [3, 4, 5, 6]:
		var with_him: ZoneRun = run_of(number, [SERGEANT] as Array[CardData])
		check(with_him.begin_zone() and with_him.stage == ZoneRun.Stage.COMPANION, "zone %d : il a quelque chose à dire" % number)
		check(with_him.end_companion_scene() and with_him.stage == ZoneRun.Stage.COMBAT and with_him.encounter_index == 0, "zone %d : puis le combat 1" % number)
		check(not with_him.end_companion_scene(), "zone %d : une seule fois" % number)
		var alone: ZoneRun = run_of(number, [load("res://data/cards/goblin.tres") as CardData] as Array[CardData])
		check(not alone.begin_zone() and alone.stage == ZoneRun.Stage.COMBAT, "zone %d : sans lui, rien" % number)
	for number: int in [1, 2, 7]:
		check(zone(number).companion_card == null, "zone %d : pas de scène" % number)


func test_an_upgraded_sergeant_still_speaks() -> void:
	var better := SERGEANT.duplicate() as CardData
	better.attack_bonus = 1
	check(run_of(3, [better] as Array[CardData]).begin_zone(), "amélioré, c'est toujours lui")


func test_attic_plays_the_betrayal_first() -> void:
	var run: ZoneRun = run_of(5, [SERGEANT, GNOME] as Array[CardData])
	check(run.begin_zone() and run.stage == ZoneRun.Stage.BETRAYAL, "la Naine d'abord")
	run.stage = ZoneRun.Stage.FAREWELL
	check(run.end_betrayal() and run.stage == ZoneRun.Stage.COMPANION, "le Sergent après les adieux")


func test_the_scene_plays_at_the_table_and_can_be_resumed() -> void:
	var table := TABLE.instantiate() as Node3D
	table.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(table)
	var cards: Array[CardData] = [SERGEANT]
	cards.append_array(table.STARTER_DECK.cards)
	table._new_run(zone(4), cards)
	check(table._dialogue.visible and table.run.stage == ZoneRun.Stage.COMPANION, "la scène se joue")
	var again: ZoneRun = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(table.run, {}))))
	check_eq(again.stage, ZoneRun.Stage.COMPANION, "une partie reprise ici rejoue la scène")
	for i: int in 40:
		if not table._dialogue.visible:
			break
		table._dialogue.advance()
	check(table.run.stage == ZoneRun.Stage.COMBAT and table.combat.phase != Combat.Phase.ENDED, "puis le combat commence")
	table.queue_free()


func test_sergeant_talks_during_fights() -> void:
	var table := TABLE.instantiate() as Node3D
	table.instant = true
	(Engine.get_main_loop() as SceneTree).root.add_child(table)
	table._new_run(zone(2))
	var him := CardInstance.new(SERGEANT)
	var said := func(lines: Array[String]) -> bool: return lines.has(table._last_remark)
	table._on_card_died(Board.Side.PLAYER, 0, him)
	table._fallen[SERGEANT.id] = true
	table._remark_turn = -1
	table._remark_on_arrival(him)
	check(said.call(SERGEANT.return_lines), "de retour après une mort, il le dit")
	var before: String = table._last_remark
	table._remark(him, SERGEANT.hurt_lines, 1.0)
	check_eq(table._last_remark, before, "pas deux phrases dans le même tour")
	table._remark_turn = -1
	table.run.encounter_index = table.run.zone.encounters.size()
	table._remark_on_arrival(him)
	check(said.call(SERGEANT.boss_lines), "face à un boss, il a son mot à dire")
	for i: int in 30:
		before = table._last_remark
		table._remark_turn = -1
		table._remark(him, SERGEANT.placed_lines, 1.0)
		check(table._last_remark != before, "jamais deux fois de suite la même phrase")
	table.queue_free()


func test_upgraded_sergeant_keeps_his_lines_after_loading() -> void:
	var better := SERGEANT.duplicate() as CardData
	better.health_bonus = 1
	var run: ZoneRun = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(run_of(3, [better] as Array[CardData]), {}))))
	check_eq(run.deck[0].placed_lines, SERGEANT.placed_lines, "il parle toujours")
	check_eq(run.deck[0].farewell_lines, SERGEANT.farewell_lines, "et il dit toujours adieu")


func test_old_save_with_the_popsicle_still_loads() -> void:
	var goblin := load("res://data/cards/goblin.tres") as CardData
	var run: ZoneRun = run_of(4, [goblin, SERGEANT, goblin] as Array[CardData])
	run.gained_this_zone = [SERGEANT] as Array[CardData]
	var data: Dictionary = SaveGame.to_dict(run, {})
	data["deck"].insert(0, { "path": "res://data/cards/popsicle.tres" })
	data["deck"].insert(1, { "id": "popsicle", "display_name": "Esquimau trouillard", "attack": 2, "health": 4 })
	data["gained_this_zone"] = [0, 3]
	data["stage"] = ZoneRun.Stage.ALLY
	data["encounter_index"] = 3
	var again: ZoneRun = SaveGame.from_dict(JSON.parse_string(JSON.stringify(data)))
	check_eq(again.deck.map(func(card: CardData) -> StringName: return card.id), [&"goblin", &"sergeant_bolt", &"goblin"], "l'Esquimau a disparu, les autres restent")
	check_eq(again.gained_this_zone.map(func(card: CardData) -> StringName: return card.id), [&"sergeant_bolt"], "les cartes gagnées dans la zone sont les bonnes")
	check_eq(again.stage, ZoneRun.Stage.EVENT_CHOICE, "on passe au choix de l'événement")
	check(zone(4).ally_card == null, "plus d'allié dans la chambre froide")


func test_every_figure_has_a_back() -> void:
	for name_of: String in ["child", "lost_child", "old_man", "mother", "gnome", "neighbor", "mechanic", "collector", "tin_soldier"]:
		# Chez certains, tout le corps est rangé avec le visage.
		var path: String = "res://art/figures/%s.res" % name_of
		var mesh := load(path if ResourceLoader.exists(path) else path.replace(".res", "_face.res")) as Mesh
		var behind: int = 0
		for surface: int in mesh.get_surface_count():
			for normal: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_NORMAL]:
				if normal.z < -0.6:
					behind += 1
		check(behind > 2000, "%s a un dos (%d points)" % [name_of, behind])


## L'araignée du grenier descend dans une colonne où il n'y a rien.
func test_spider_does_not_cross_the_attic() -> void:
	var room := Room.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(room)
	room.build(&"attic")
	var column := AABB(Vector3(-2.3, 0.95, -3.9), Vector3(0.8, 3.4, 0.7))
	for node: Node in room._decor.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if room.life.is_ancestor_of(part) or part.name == "Moonbeam" or part.mesh == null:
			continue
		check(not (part.global_transform * part.get_aabb()).intersects(column), "rien sur son chemin (%s)" % part.global_position)
	check(room._decor.get_node_or_null("Skylight/Glass") != null, "le bonhomme de neige est dans la vitre")
	room.queue_free()


## Un nouveau souvenir n'emmène plus la caméra : au joueur de le voir (Mathis, 11e partie).
func test_a_new_memory_does_not_move_the_camera() -> void:
	var table := TABLE.instantiate() as Node3D
	check(not table.has_method("_show_memory"), "pas de zoom sur l'écran")
	table.free()
