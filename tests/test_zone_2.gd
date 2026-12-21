extends TestCase
## Zone 2 (« Entrée du garage ») : cartes de la zone et obstacle Boîte à outils.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const TRASH_CARD: String = "res://data/cards/trash.tres"
const TOOLBOX: String = "res://data/cards/toolbox.tres"


func make_data(attack: int, health: int) -> CardData:
	var data := CardData.new()
	data.display_name = "Test"
	data.attack = attack
	data.health = health
	return data


func deck_of(data: CardData, size: int = 10) -> DeckData:
	var deck := DeckData.new()
	for i: int in size:
		deck.cards.append(data)
	return deck


func new_combat(deck: DeckData, plan: EnemyPlan = null, seed_value: int = 1) -> Combat:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var combat := Combat.new(deck, load(TRASH_CARD) as CardData, rng, plan)
	combat.start_obstacle = load(TOOLBOX) as CardData
	return combat


func obstacle_lanes(combat: Combat, side: int) -> Array[int]:
	var lanes: Array[int] = []
	for lane: int in Board.LANE_COUNT:
		var card: CardInstance = combat.board.get_card(side, lane)
		if card != null and card.data.id == &"toolbox":
			lanes.append(lane)
	return lanes


func test_zone_2_cards_match_the_design() -> void:
	var expected: Dictionary = {
		"sergeant_bolt": [1, 3, 1, &"gang_leader", 0],
		"neighbors_cat": [2, 2, 1, &"snooper", 0],
		"neighbor": [2, 3, 1, &"daddys_boy", 0],
		"mechanic": [3, 2, 2, &"", 0],
		"furious_mechanic": [4, 3, 2, &"uncontrollable", 0],
		"wrench": [2, 2, 0, &"", 3],
		"tape_roll": [0, 5, 0, &"human_shield", 3],
		"flashlight": [1, 2, 0, &"snooper", 3],
		"screw_jar": [1, 3, 1, &"stingy", 4],
		"tough_tire": [1, 5, 1, &"spiteful", 4],
		"rusty_mower": [4, 2, 2, &"slow", 5],
		"toolbox": [0, 3, 0, &"", 0],
	}
	for id: String in expected:
		var card := load("res://data/cards/%s.tres" % id) as CardData
		var e: Array = expected[id]
		var sigil: StringName = card.sigils[0].id if not card.sigils.is_empty() else &""
		check(card.attack == e[0] and card.health == e[1] and card.sacrifice_cost == e[2] and sigil == e[3] and card.price == e[4],
			"%s : %d/%d coût %d %s prix %d" % [id, card.attack, card.health, card.sacrifice_cost, sigil, card.price])


func test_obstacle_placed_on_enemy_side_at_start() -> void:
	var combat := new_combat(deck_of(make_data(1, 1)))
	combat.start()
	check_eq(obstacle_lanes(combat, E).size(), 1, "une Boîte à outils côté ennemi")
	check_eq(obstacle_lanes(combat, P).size(), 0, "rien côté joueur")


func test_obstacle_takes_a_free_lane_at_random() -> void:
	var plan := EnemyPlan.new().add(0, 0, make_data(1, 5)).add(0, 1, make_data(1, 5))
	var seen: Array[int] = []
	for seed_value: int in 30:
		var combat := new_combat(deck_of(make_data(1, 1)), plan, seed_value)
		combat.start()
		var lanes: Array[int] = obstacle_lanes(combat, E)
		check_eq(lanes.size(), 1, "un obstacle (graine %d)" % seed_value)
		if not lanes.is_empty() and not seen.has(lanes[0]):
			seen.append(lanes[0])
	seen.sort()
	check_eq(seen, [2, 3] as Array[int], "seulement les couloirs libres, les deux possibles")


func test_no_obstacle_when_the_enemy_side_is_full() -> void:
	var plan := EnemyPlan.new()
	for lane: int in Board.LANE_COUNT:
		plan.add(0, lane, make_data(1, 5))
	var combat := new_combat(deck_of(make_data(1, 1)), plan)
	combat.start()
	check_eq(obstacle_lanes(combat, E).size(), 0, "pas de place, pas d'obstacle")


func test_obstacle_blocks_attacks_and_breaks() -> void:
	var combat := new_combat(deck_of(make_data(2, 3)))
	combat.start()
	var lane: int = obstacle_lanes(combat, E)[0]
	var attacker := CardInstance.new(make_data(2, 3))
	combat.board.place_card(P, lane, attacker)
	var box: CardInstance = combat.board.get_card(E, lane)
	combat.board.resolve_attacks(P)
	check_eq(box.health, 1, "la boîte prend les coups (3 − 2)")
	check_eq(combat.board.balance.player_points, 0, "rien dans la balance")
	combat.board.resolve_attacks(P)
	check(combat.board.get_card(E, lane) == null, "à 0 PV, elle disparaît")
	check_eq(combat.board.balance.player_points, 1, "les dégâts en trop vont dans la balance (2 − 1)")
	combat.board.resolve_attacks(P)
	check_eq(combat.board.balance.player_points, 3, "le couloir est libre : les coups vont dans la balance")


func test_obstacle_never_attacks() -> void:
	var combat := new_combat(deck_of(make_data(1, 1)))
	combat.start()
	combat.board.resolve_attacks(E)
	check_eq(combat.board.balance.enemy_points, 0, "la boîte n'attaque pas")


func test_obstacle_cannot_be_sacrificed() -> void:
	check(not (load(TOOLBOX) as CardData).can_be_sacrificed, "jamais sacrifiable")
	var combat := new_combat(deck_of(make_data(1, 1)))
	combat.start_obstacle = null
	combat.start()
	combat.place_obstacle(P, load(TOOLBOX) as CardData)
	check_eq(combat.sacrificable_count(), 0, "une boîte côté joueur ne paie pas un coût")


func test_zone_without_obstacle_has_none() -> void:
	var rng := RandomNumberGenerator.new()
	var run := ZoneRun.new(load("res://data/zones/zone_1.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData, rng)
	var combat: Combat = run.create_combat(load(TRASH_CARD) as CardData)
	check(combat.start_obstacle == null, "zone 1 : pas d'obstacle")


# --- La zone ---------------------------------------------------------------------

func zone_2() -> ZoneData:
	return load("res://data/zones/zone_2.tres") as ZoneData


func test_zone_2_structure() -> void:
	var zone := zone_2()
	check_eq(zone.encounters.size(), 5, "5 combats")
	check_eq(zone.boss.opponent_name, "La voiture", "puis la voiture")
	check_eq(zone.currency_name, "bonbons", "la monnaie change seulement en zone 3")
	check(zone.defeat_resets_zone, "une défaite ramène au début de la zone")
	check_eq(zone.start_obstacle.id, &"toolbox", "établi encombré")
	check((load("res://data/zones/zone_1.tres") as ZoneData).next_zone == zone, "elle suit la zone 1")


func test_zone_2_shop_never_sells_the_enemies() -> void:
	var ids: Array[StringName] = []
	for card: CardData in zone_2().merchant_cards:
		ids.append(card.id)
		check(card.price > 0, "%s a un prix" % card.display_name)
	check_eq(ids.size(), 6, "6 cartes de garage")
	for enemy: StringName in [&"neighbors_cat", &"neighbor", &"mechanic", &"furious_mechanic"]:
		check(not ids.has(enemy), "%s n'est pas en vente" % enemy)


func test_corrupted_cards_are_stronger_zone_1_cards() -> void:
	var zone_1_cards: Array[CardData] = (load("res://data/zones/zone_1.tres") as ZoneData).merchant_cards
	var count: int = 0
	for plan: EnemyPlan in zone_2().encounters:
		for placement: EnemyPlacement in plan.placements:
			if placement.corrupted:
				count += 1
				check(zone_1_cards.has(placement.card), "%s vient de la zone 1" % placement.card.display_name)
	check(count >= 5, "chaque adversaire a au moins une carte corrompue")
	var original := load("res://data/cards/lost_balloon.tres") as CardData
	var plan := EnemyPlan.new().add(0, 1, original)
	plan.placements[0].corrupted = true
	var combat := new_combat(deck_of(make_data(1, 1)), plan)
	combat.start()
	var card: CardInstance = combat.board.get_card(E, 1)
	check_eq([card.attack, card.health], [2, 2], "+1 ATK et +1 PV")
	check_eq(card.data.display_name, original.strange_name, "nom inquiétant")
	check(card.data.is_strange and card.data.original == null, "elle arrive déjà transformée")
	check_eq(original.attack, 1, "la carte d'origine n'est pas modifiée")
