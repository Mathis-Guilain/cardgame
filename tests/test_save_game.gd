extends TestCase
## Tests de la sauvegarde (SaveGame) : la partie fait l'aller-retour vers le fichier.

const ZONE_1: String = "res://data/zones/zone_1.tres"
const STARTER: String = "res://data/decks/starter_deck.tres"
const TRASH: String = "res://data/cards/trash.tres"
## Fichier de test : ne touche jamais à la vraie sauvegarde.
const TEST_PATH: String = "user://test_save.json"


func new_run() -> ZoneRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return ZoneRun.new(load(ZONE_1) as ZoneData, load(STARTER) as DeckData, rng)


func win(run: ZoneRun) -> void:
	var combat: Combat = run.create_combat(load(TRASH) as CardData)
	combat.start()
	combat.board.balance.add_player_damage(Balance.WIN_GAP + 4)
	combat._check_end()
	run.finish_combat(combat)


## Une partie avec un peu de tout : achat, amélioration, greffe.
func busy_run() -> ZoneRun:
	var run := new_run()
	win(run)
	var forced: Array[int] = [ZoneRun.EventType.SHOP]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.SHOP)
	run.buy_card(run.shop_offer[0])
	run.leave_event()
	win(run)
	forced = [ZoneRun.EventType.UPGRADE]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.UPGRADE)
	run.upgrade(0, ZoneRun.UpgradeStat.HEALTH)
	run.leave_event()
	win(run)
	forced = [ZoneRun.EventType.ALTAR]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.ALTAR)
	var crab: int = -1
	for i: int in run.deck.size():
		if run.deck[i].id == &"clumsy_archer":
			crab = i
			break
	run.graft(crab, 0, run.deck[crab].sigils[0])
	run.leave_event()
	return run


func same_card(a: CardData, b: CardData) -> bool:
	return a.display_name == b.display_name and a.attack == b.attack and a.health == b.health \
		and a.sacrifice_cost == b.sacrifice_cost and a.sigils == b.sigils \
		and a.grafted_sigils == b.grafted_sigils and a.attack_bonus == b.attack_bonus \
		and a.health_bonus == b.health_bonus and a.is_created == b.is_created


func test_round_trip_keeps_the_run() -> void:
	var run := busy_run()
	var flags: Dictionary = { "defeat_explained": true }
	var copy: ZoneRun = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(run, flags))))
	check(copy != null, "la partie est relue")
	check(copy.zone == run.zone, "même zone")
	check_eq(copy.money, run.money, "même argent")
	check_eq(copy.stage, run.stage, "même étape")
	check_eq(copy.encounter_index, run.encounter_index, "même combat")
	check_eq(copy.deck.size(), run.deck.size(), "même nombre de cartes")
	var all_same: bool = true
	for i: int in run.deck.size():
		if not same_card(copy.deck[i], run.deck[i]):
			all_same = false
			push_warning("carte %d différente : %s" % [i, run.deck[i].display_name])
	check(all_same, "chaque carte est identique (améliorée, greffée…)")
	check(copy.deck[0].health_bonus == 1 and not copy.deck[0].grafted_sigils.is_empty(), "la 1re carte est améliorée et greffée")
	check_eq(copy.gained_this_zone.size(), run.gained_this_zone.size(), "cartes gagnées dans la zone retenues")
	check_eq(copy.offered_events, run.offered_events, "événements déjà proposés retenus")


func test_unmodified_cards_stay_shared_resources() -> void:
	var run := new_run()
	var copy: ZoneRun = SaveGame.from_dict(SaveGame.to_dict(run, {}))
	check(copy.deck[0] == run.deck[0], "une carte normale est relue depuis son fichier .tres")


func test_created_card_and_event_state_survive() -> void:
	var run := new_run()
	run.zone = (run.zone.duplicate() as ZoneData)
	win(run)
	var forced: Array[int] = [ZoneRun.EventType.SHOP, ZoneRun.EventType.CHEST]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.SHOP)
	run.buy_golden_trash()
	run.deck.append(run.preview_created_card(0, 1, 2, "Bidule"))
	var data: Dictionary = SaveGame.to_dict(run, {})
	data["zone"] = ZONE_1  # la zone dupliquée n'a pas de chemin
	var copy: ZoneRun = SaveGame.from_dict(data)
	check_eq(copy.stage, ZoneRun.Stage.SHOP, "on reprend dans la boutique")
	check_eq(copy.shop_offer.size(), run.shop_offer.size(), "mêmes cartes en vente")
	check(copy.golden_trash_bought_this_visit, "l'Ordure dorée déjà achetée reste achetée")
	var created: CardData = copy.deck[copy.deck.size() - 1]
	check(created.is_created and created.display_name == "Bidule", "la carte créée est gardée avec son nom")


func test_write_read_and_erase_file() -> void:
	SaveGame.erase(TEST_PATH)
	check(not SaveGame.exists(TEST_PATH), "pas de sauvegarde au départ")
	var run := busy_run()
	check(SaveGame.write(run, { "defeat_explained": true }, TEST_PATH), "écriture")
	check(SaveGame.exists(TEST_PATH), "le fichier existe")
	var loaded: Dictionary = SaveGame.read(TEST_PATH)
	check(loaded.has("run"), "lecture")
	check_eq((loaded["run"] as ZoneRun).money, run.money, "argent relu")
	check_eq(bool((loaded["flags"] as Dictionary).get("defeat_explained", false)), true, "drapeaux relus")
	SaveGame.erase(TEST_PATH)
	check(not SaveGame.exists(TEST_PATH), "effacée")
	check(SaveGame.read(TEST_PATH).is_empty(), "rien à lire")


func test_creation_offers_and_old_ermine_survive() -> void:
	var run := new_run()
	run.roll_creation_offers()
	run.stage = ZoneRun.Stage.CARD_CREATION
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(run, {})))
	check_eq(SaveGame.from_dict(data).creation_offers, run.creation_offers, "relancer le jeu ne change pas les cartes proposées")
	data.erase("creation_offers")
	check_eq(SaveGame.from_dict(data).creation_offers.size(), 3, "ancienne sauvegarde : on tire les cartes")
	var old: CardData = SaveGame._card_from_dict({ "id": "ermine", "display_name": "Hermine", "can_be_sacrificed": false })
	check(old.is_permanent and old.can_be_sacrificed, "ancienne hermine améliorée : convertie")


func test_save_keeps_lines_summon_and_scary_drawing() -> void:
	var run := new_run()
	run.deck.append((load("res://data/cards/ermine.tres") as CardData).duplicate() as CardData)
	run.deck.append((load("res://data/cards/birthday_magician.tres") as CardData).duplicate() as CardData)
	var back: ZoneRun = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(run, {}))))
	var count: int = back.deck.size()
	check(not back.deck[count - 2].sacrifice_lines.is_empty(), "l'hermine garde ses répliques")
	check(back.deck[count - 2].strange_art != null, "et son dessin étrange")
	check_eq(back.deck[count - 1].summoned_card.id, &"rabbit", "le magicien garde son lapin")
