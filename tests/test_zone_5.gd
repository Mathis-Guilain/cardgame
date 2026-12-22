extends TestCase
## Zone 5 : couloirs qui résonnent (Écho), grand miroir, trahison de la Naine de jardin.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const ZONE: String = "res://data/zones/zone_5.tres"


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
	return Combat.new(deck, trash(), rng, plan)


func trash() -> CardData:
	return load("res://data/cards/trash.tres") as CardData


func make_run(with_gnome: bool = true) -> ZoneRun:
	var run := ZoneRun.new(load(ZONE) as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	if with_gnome:
		run.deck.append(load("res://data/cards/garden_gnome.tres") as CardData)
	return run


func next_turn(combat: Combat) -> void:
	combat.draw_turn()
	combat.end_turn()


## Termine le combat bonus d'un coup.
func finish(run: ZoneRun, won: bool) -> void:
	var combat: Combat = run.create_combat(trash())
	combat.start()
	if won:
		combat.board.balance.add_player_damage(12)
	else:
		combat.board.balance.add_enemy_damage(12)
	next_turn(combat)
	run.finish_combat(combat)


# --- Écho ------------------------------------------------------------------------

func test_one_lane_echoes_each_turn() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.echo_lanes = 1
	var seen: Array[int] = []
	combat.echo_announced.connect(func(lanes: Array[int]) -> void: seen.append_array(lanes))
	combat.start()
	for turn: int in 40:
		check_eq(combat.board.echoes.size(), 1, "un seul couloir par tour")
		next_turn(combat)
	check_eq(seen.size(), 41, "annoncé au début de chaque tour")
	for lane: int in Board.LANE_COUNT:
		check(seen.has(lane), "le couloir %d finit par sortir" % lane)


func test_cards_of_the_echoing_lane_attack_twice() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 5)))
	combat.board.place_card(P, 2, CardInstance.new(make_data(1, 5)))
	var echoed: Array = []
	combat.board.attack_echoed.connect(func(side: int, lane: int, _card: CardInstance) -> void: echoed.append([side, lane]))
	combat.board.echoes = [1] as Array[int]
	next_turn(combat)
	check_eq(combat.board.balance.value, 3, "2 attaques dans le couloir 1, une seule à côté")
	check_eq(echoed, [[P, 1]], "l'affichage est prévenu")
	next_turn(combat)
	check_eq(combat.board.balance.value, 5, "l'écho ne dure qu'un tour")


func test_echo_works_for_the_enemy_too() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 3, make_data(2, 5)))
	combat.start()
	combat.board.echoes = [3] as Array[int]
	next_turn(combat)
	check_eq(combat.board.balance.value, -4, "l'ennemi attaque deux fois aussi")


func test_second_attack_goes_through_once_the_target_is_dead() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 0, make_data(0, 2)))
	combat.start()
	combat.board.place_card(P, 0, CardInstance.new(make_data(2, 5)))
	combat.board.echoes = [0] as Array[int]
	next_turn(combat)
	check(combat.board.is_lane_free(E, 0), "la première attaque tue")
	check_eq(combat.board.balance.value, 2, "la deuxième passe")


func test_frozen_slow_and_dead_cards_do_not_echo() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 0, make_data(0, 9, ["spiteful"])))
	combat.start()
	combat.board.place_card(P, 0, CardInstance.new(make_data(1, 1)))
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 5)))
	combat.board.place_card(P, 2, CardInstance.new(make_data(1, 5, ["slow"])))
	combat.board.freeze_card(P, 1)
	combat.board.echoes = [0, 1, 2] as Array[int]
	next_turn(combat)
	check_eq(combat.board.balance.value, 0, "ni la gelée ni la lente n'attaquent")
	check(combat.board.is_lane_free(P, 0), "morte sur le Rancunier")
	check_eq(combat.board.get_card(E, 0).health, 8, "elle n'a pas frappé une deuxième fois")


func test_echo_repeats_a_double_attack() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.start()
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 5, ["double_strike"])))
	combat.board.echoes = [1] as Array[int]
	next_turn(combat)
	check_eq(combat.board.balance.value, 4, "2 diagonales, 2 fois")


func test_mirror_echoes_in_two_lanes() -> void:
	var plan := EnemyPlan.new()
	plan.echo_lanes = 2
	var combat := make_combat(plan)
	combat.echo_lanes = 1
	combat.start()
	for turn: int in 10:
		check(combat.board.echoes.size() == 2 and combat.board.echoes[0] != combat.board.echoes[1], "deux couloirs différents")
		next_turn(combat)


# --- Trahison --------------------------------------------------------------------

func test_gnome_leaves_the_deck_and_becomes_the_opponent() -> void:
	var run := make_run()
	var before: int = run.deck.size()
	check(run.begin_zone(), "elle trahit à l'entrée du grenier")
	check_eq(run.stage, ZoneRun.Stage.BETRAYAL, "d'abord la scène")
	check_eq(run.deck.size(), before - 1, "elle quitte le deck")
	check(run.start_betrayal_fight(), "puis le combat")
	check_eq(run.current_enemy().look, &"gnome", "contre elle")
	check(not run.is_boss_fight() and run.combats_won() == 0, "ce n'est pas un combat de la zone")
	var combat: Combat = run.create_combat(trash())
	check_eq(combat.echo_lanes, 0, "pas encore d'écho")
	combat.start()
	next_turn(combat)
	next_turn(combat)
	var gnome: CardInstance = null
	for card: CardInstance in combat.board.cards_of(E):
		if card.data.id == &"traitor_gnome":
			gnome = card
	check(gnome != null and gnome.data.attack == 4 and gnome.data.health == 6, "sa carte corrompue : 4/6")
	check(gnome.data.has_sigil(&"double_strike"), "Attaque double")
	check_eq(gnome.data.original.id, &"garden_gnome", "elle arrive sous son vrai visage, puis se transforme")


func test_an_improved_gnome_betrays_too() -> void:
	var run := make_run(false)
	var better := (load("res://data/cards/garden_gnome.tres") as CardData).duplicate() as CardData
	better.attack += 1
	run.deck.append(better)
	check(run.begin_zone(), "améliorée, c'est toujours elle")
	check(not run.deck.has(better), "elle part aussi")


func test_betrayal_costs_and_gives_nothing() -> void:
	for won: bool in [true, false]:
		var run := make_run()
		run.money = 9
		var bag := load("res://data/items/trash_bag.tres") as ItemData
		run.items = [bag] as Array[ItemData]
		run.begin_zone()
		var deck: Array[CardData] = run.deck.duplicate()
		run.start_betrayal_fight()
		run.spend_item(bag)
		finish(run, won)
		check_eq(run.stage, ZoneRun.Stage.FAREWELL, "elle fait ses adieux")
		check_eq(run.betrayal_won, won, "on sait si on a gagné")
		check(run.end_betrayal() and run.stage == ZoneRun.Stage.COMBAT, "puis la zone commence")
		check_eq(run.money, 9, "l'argent ne change pas")
		check(run.deck == deck and run.items == [bag] and run.zone_defeats == 0, "ni les cartes, ni les objets, ni les défaites")
		check_eq(run.current_enemy().look, &"tin_soldier", "au combat 1")
		check(not run.begin_zone(), "ça n'arrive qu'une fois")


func test_no_gnome_no_betrayal() -> void:
	var run := make_run(false)
	check(not run.begin_zone() and run.stage == ZoneRun.Stage.COMBAT, "sans elle, la zone commence tout de suite")
	var garage := ZoneRun.new(load("res://data/zones/zone_4.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	garage.deck.append(load("res://data/cards/garden_gnome.tres") as CardData)
	check(not garage.begin_zone(), "elle ne trahit que dans le grenier")


func test_betrayal_can_be_saved_and_resumed() -> void:
	const PATH: String = "user://test_zone_5_save.json"
	var run := make_run()
	run.begin_zone()
	for stage: int in 3:
		if stage == 1:
			run.start_betrayal_fight()
		elif stage == 2:
			finish(run, true)
		check(SaveGame.write(run, {}, PATH), "la partie s'écrit")
		var back: ZoneRun = SaveGame.read(PATH).get("run")
		check_eq(back.stage, run.stage, "à la même étape")
		check_eq(back.current_enemy(), run.current_enemy(), "contre le même adversaire")
		check_eq(back.betrayal_won, run.betrayal_won, "avec le même résultat")
		check_eq(back.deck.size(), run.deck.size(), "sans la naine")
	SaveGame.erase(PATH)


# --- La zone ---------------------------------------------------------------------

func test_zone_5_is_complete() -> void:
	var zone := load(ZONE) as ZoneData
	check_eq((load("res://data/zones/zone_4.tres") as ZoneData).next_zone, zone, "elle suit la chambre froide")
	check_eq(zone.encounters.size(), 5, "5 combats")
	check(zone.echo_lanes == 1 and zone.boss.echo_lanes == 2, "l'écho, puis le double écho")
	check_eq(zone.currency_name, "doigts", "la monnaie")
	check(zone.ally_card.has_sigil(&"patched"), "la poupée est Rapiécée")
	check_eq(zone.boss_choice_cards.size(), 3, "3 ennemis au choix après le miroir")
	check_eq(zone.merchant_cards.size(), 6, "6 cartes en boutique")
	for card: CardData in zone.merchant_cards:
		check(card.price > 0, "%s a un prix" % card.display_name)


func test_orphan_sock_leaves_a_baby_sock() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 0, make_data(2, 5)))
	combat.start()
	combat.board.place_card(P, 0, CardInstance.new(load("res://data/cards/orphan_sock.tres") as CardData))
	next_turn(combat)
	check_eq(combat.board.get_card(P, 0).data.display_name, "Chausson de bébé", "la petite prend sa place")
