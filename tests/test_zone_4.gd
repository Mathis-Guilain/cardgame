extends TestCase
## Zone 4 : givre annoncé, bonhomme de neige, sigil Éclosion.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY


func make_data(attack: int, health: int, sigil_ids: Array[String] = []) -> CardData:
	var data := CardData.new()
	data.id = &"test"
	data.display_name = "Test"
	data.attack = attack
	data.health = health
	for sigil_id: String in sigil_ids:
		data.sigils.append(load("res://data/sigils/%s.tres" % sigil_id) as SigilData)
	return data


func make_combat(plan: EnemyPlan, seed_value: int = 1) -> Combat:
	var deck := DeckData.new()
	for i: int in 15:
		deck.cards.append(make_data(0, 5))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Combat.new(deck, load("res://data/cards/trash.tres") as CardData, rng, plan)


func next_turn(combat: Combat) -> void:
	combat.draw_turn()
	combat.end_turn()


# --- Givre -----------------------------------------------------------------------

func test_frost_is_announced_on_one_cell_each_turn() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.frost_cells = 1
	var seen: Array = []
	combat.frost_announced.connect(func(side: int, lane: int) -> void: seen.append([side, lane]))
	combat.start()
	check_eq(combat.frost.size(), 1, "une case givrée dès le premier tour")
	for turn: int in 30:
		next_turn(combat)
		check_eq(combat.frost.size(), 1, "une seule case par tour")
	check_eq(seen.size(), 31, "annoncée au début de chaque tour")
	check(seen.any(func(s: Array) -> bool: return s[0] == P) and seen.any(func(s: Array) -> bool: return s[0] == E), "dans les deux camps")


func test_frost_freezes_the_player_card_for_its_next_attack() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.board.place_card(P, 2, CardInstance.new(make_data(1, 5)))
	combat.frost = [{ "side": P, "lane": 2 }] as Array[Dictionary]
	next_turn(combat)
	check_eq(combat.board.balance.value, 0, "gelée : elle n'attaque pas")
	next_turn(combat)
	check_eq(combat.board.balance.value, 1, "au tour suivant, elle attaque à nouveau")


func test_frost_freezes_the_enemy_card_too() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(1, 5)))
	combat.start()
	combat.frost = [{ "side": E, "lane": 1 }] as Array[Dictionary]
	next_turn(combat)
	check_eq(combat.board.balance.value, 0, "l'ennemi gelé n'attaque pas")
	next_turn(combat)
	check_eq(combat.board.balance.value, -1, "puis il reprend")


func test_frost_on_an_empty_cell_does_nothing() -> void:
	var combat := make_combat(EnemyPlan.new().add(1, 1, make_data(1, 5)))
	combat.start()
	combat.frost = [{ "side": E, "lane": 1 }] as Array[Dictionary]
	next_turn(combat)
	check_eq(combat.board.balance.value, -1, "la carte posée après le givre n'est pas gelée")


func test_moving_out_of_the_frost_is_possible() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.board.place_card(P, 0, CardInstance.new(make_data(1, 5)))
	combat.frost = [{ "side": P, "lane": 3 }] as Array[Dictionary]
	next_turn(combat)
	check_eq(combat.board.balance.value, 1, "à côté du givre, rien ne gèle")


func test_snowman_freezes_one_cell_per_side() -> void:
	var plan := EnemyPlan.new()
	plan.frost_per_side = 1
	var combat := make_combat(plan)
	combat.frost_cells = 1
	combat.start()
	for turn: int in 10:
		var sides: Array = combat.frost.map(func(spot: Dictionary) -> int: return spot["side"])
		check_eq(sides, [P, E], "une case chez moi, une chez lui")
		next_turn(combat)


# --- Éclosion --------------------------------------------------------------------

func test_player_egg_hatches_after_two_enemy_attacks() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.draw_turn()
	combat.board.place_card(P, 1, CardInstance.new(load("res://data/cards/egg.tres") as CardData))
	combat.end_turn()
	check_eq(combat.board.get_card(P, 1).data.id, &"egg", "un tour : toujours un œuf")
	next_turn(combat)
	var chick: CardInstance = combat.board.get_card(P, 1)
	check_eq(chick.data.id, &"chick", "deux tours : un Poussin")
	check(chick.health == 2 and chick.attack == 3 and chick.is_summoned, "neuf, et invoqué")
	check(combat.player_cards.discard_pile.is_empty(), "l'œuf n'est pas mort")


func test_enemy_egg_survives_two_player_attacks_first() -> void:
	var combat := make_combat(EnemyPlan.new().add(1, 1, load("res://data/cards/egg.tres") as CardData))
	combat.start()
	next_turn(combat)
	next_turn(combat)
	check_eq(combat.board.get_card(E, 1).data.id, &"egg", "le joueur ne l'a attaqué qu'une fois")
	next_turn(combat)
	check_eq(combat.board.get_card(E, 1).data.id, &"chick", "après deux attaques, il éclôt")


func test_a_frozen_card_says_it_is_stuck() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.draw_turn()
	var card := CardInstance.new(load("res://data/cards/goblin.tres") as CardData)
	combat.board.place_card(P, 1, card)
	card.frozen_phases = 1
	var stuck: Array[CardInstance] = []
	combat.board.card_stuck.connect(func(_side: int, _lane: int, who: CardInstance) -> void: stuck.append(who))
	var before: int = combat.board.balance.value
	combat.end_turn()
	check(stuck.size() == 1 and stuck[0] == card and card.frozen_phases == 0, "gelée : elle le montre, puis dégèle")
	check_eq(combat.board.balance.value, before, "et n'a pas attaqué")


func test_dead_egg_does_not_hatch() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(3, 9)))
	combat.start()
	combat.board.place_card(P, 1, CardInstance.new(load("res://data/cards/egg.tres") as CardData))
	next_turn(combat)
	next_turn(combat)
	check(combat.board.is_lane_free(P, 1), "cassé, pas de Poussin")


func test_hatching_wakes_the_partygoer_and_the_godparent() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.board.place_card(P, 0, CardInstance.new(load("res://data/cards/egg.tres") as CardData))
	var guest := CardInstance.new(make_data(0, 5, ["partygoer"]))
	combat.board.place_card(P, 2, guest)
	combat.board.place_card(P, 3, CardInstance.new(make_data(0, 5, ["godparent"])))
	next_turn(combat)
	next_turn(combat)
	check_eq(guest.attack, 1, "le Fêtard fête la naissance")
	check_eq(combat.board.attack_of(P, 0), 4, "le Parrain aide le Poussin")


# --- La zone ---------------------------------------------------------------------

func test_zone_4_is_complete() -> void:
	var zone := load("res://data/zones/zone_4.tres") as ZoneData
	check_eq((load("res://data/zones/zone_3.tres") as ZoneData).next_zone, zone, "elle suit la serre")
	check_eq(zone.encounters.size(), 5, "5 combats")
	check(zone.boss.frost_per_side == 1 and zone.frost_cells == 1, "le givre")
	check(zone.ally_card == null, "plus d'allié ici (Mathis, 11e partie)")
	for card: CardData in zone.merchant_cards:
		check(card.price > 0, "%s a un prix" % card.display_name)


func test_only_the_last_refused_cards_come_back() -> void:
	var run := ZoneRun.new(load("res://data/zones/zone_4.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	var old := make_data(1, 1)
	var last: Array[CardData] = [make_data(2, 2), make_data(3, 3)]
	run.left_behind = [old, old, last[0], last[1]] as Array[CardData]
	check_eq(run.create_combat(load("res://data/cards/trash.tres") as CardData).left_behind, last, "celles de la zone d'avant")


func test_zone_4_can_be_saved_and_resumed() -> void:
	const PATH: String = "user://test_zone_4_save.json"
	var zone := load("res://data/zones/zone_4.tres") as ZoneData
	var run := ZoneRun.new(zone, load("res://data/decks/starter_deck.tres") as DeckData)
	run.deck.append(load("res://data/cards/egg.tres") as CardData)
	run.encounter_index = 2
	run.money = 7
	check(SaveGame.write(run, {}, PATH), "la partie s'écrit")
	var back: ZoneRun = SaveGame.read(PATH).get("run")
	SaveGame.erase(PATH)
	check(back != null and back.zone == zone, "on revient dans la chambre froide")
	check_eq(back.encounter_index, 2, "au même combat")
	check_eq(back.money, 7, "avec les mêmes dents")
	check_eq(back.deck.back().display_name, "Œuf", "l'œuf est toujours dans le deck")
	check_eq(back.create_combat(load("res://data/cards/trash.tres") as CardData).frost_cells, 1, "et le givre aussi")
