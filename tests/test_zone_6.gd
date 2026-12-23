extends TestCase
## Zone 6 : disque tournant, platine géante, projection et sacrifice du Sergent Boulon.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const ZONE: String = "res://data/zones/zone_6.tres"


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


func make_run(with_sergeant: bool = true) -> ZoneRun:
	var run := ZoneRun.new(load(ZONE) as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData)
	if with_sergeant:
		run.deck.append(load("res://data/cards/sergeant_bolt.tres") as CardData)
	return run


func next_turn(combat: Combat) -> void:
	combat.draw_turn()
	combat.end_turn()


## Amène la partie juste après la platine, au choix de la carte.
func beat_boss(run: ZoneRun) -> void:
	run.encounter_index = run.zone.encounters.size()
	var combat: Combat = run.create_combat(trash())
	combat.start()
	combat.board.balance.add_player_damage(40)
	next_turn(combat)
	run.finish_combat(combat)


# --- Disque tournant -------------------------------------------------------------

func test_disc_turns_every_three_turns() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.disc_every = 3
	var announced: Array[int] = []
	var turned: Array[int] = []
	combat.disc_announced.connect(func() -> void: announced.append(combat.turn))
	combat.board.lanes_turned.connect(func(_moves: Array[Dictionary]) -> void: turned.append(combat.turn))
	combat.start()
	for i: int in 9:
		check_eq(combat.is_disc_coming(), combat.turns_before_disc() == 1, "le compte à rebours dit la même chose")
		next_turn(combat)
	check_eq(turned, [3, 6, 9], "tours 3, 6 et 9")
	check_eq(announced, [2, 5, 8], "annoncé un tour avant")


func test_all_cards_slide_right_and_the_last_comes_back() -> void:
	var board := Board.new()
	var cards: Array[CardInstance] = []
	for i: int in 4:
		cards.append(CardInstance.new(make_data(1, 5)))
	board.place_card(P, 0, cards[0])
	board.place_card(P, 1, cards[1])
	board.place_card(P, 3, cards[2])
	board.place_card(E, 3, cards[3])
	var seen: Array[Dictionary] = []
	board.lanes_turned.connect(func(moves: Array[Dictionary]) -> void: seen.append_array(moves))
	board.turn_disc()
	check(board.get_card(P, 1) == cards[0] and board.get_card(P, 2) == cards[1], "un couloir vers la droite")
	check(board.get_card(P, 0) == cards[2], "celle du bout revient à gauche")
	check(board.is_lane_free(P, 3), "la case vide suit aussi")
	check(board.get_card(E, 0) == cards[3], "l'ennemi tourne pareil, dans son camp")
	check_eq(seen.size(), 4, "un déplacement par carte")
	for i: int in 3:
		board.turn_disc()
	check(board.get_card(P, 0) == cards[0] and board.get_card(E, 3) == cards[3], "4 rotations : retour au départ")


func test_disc_moves_obstacles_and_keeps_card_states() -> void:
	var board := Board.new()
	var heavy: CardData = make_data(0, 3)
	heavy.can_be_moved = false
	var hurt := CardInstance.new(make_data(2, 6))
	board.place_card(E, 0, CardInstance.new(heavy))
	board.place_card(P, 0, hurt)
	hurt.health = 2
	board.turn_disc()
	check(board.get_card(E, 1) != null, "le disque emporte même ce qu'on ne peut pas pousser")
	check_eq(board.get_card(P, 1).health, 2, "les PV ne changent pas")


func test_turntable_is_faster() -> void:
	var plan := EnemyPlan.new()
	plan.disc_every = 2
	var combat := make_combat(plan)
	combat.disc_every = 3
	var turned: Array[int] = []
	combat.board.lanes_turned.connect(func(_moves: Array[Dictionary]) -> void: turned.append(combat.turn))
	combat.start()
	check(combat.is_disc_coming(), "annoncé dès le tour 1")
	for i: int in 5:
		next_turn(combat)
	check_eq(turned, [2, 4, 6], "tous les 2 tours")


func test_no_disc_elsewhere() -> void:
	var combat := make_combat(EnemyPlan.new())
	var turned: Array = []
	combat.board.lanes_turned.connect(func(_moves: Array[Dictionary]) -> void: turned.append(1))
	combat.start()
	for i: int in 6:
		next_turn(combat)
	check(turned.is_empty() and not combat.is_disc_coming() and combat.turns_before_disc() == 0, "rien ne tourne")


# --- La projection et le sacrifice -------------------------------------------------

func make_projection() -> Combat:
	var run := make_run()
	beat_boss(run)
	run.take_boss_card(run.zone.boss_choice_cards[0])
	check_eq(run.stage, ZoneRun.Stage.PROJECTION, "la projection apparaît")
	check(run.start_projection_fight(), "puis le combat")
	return run.create_combat(trash())


func test_projection_is_always_lost() -> void:
	var combat: Combat = make_projection()
	check_eq(combat.disc_period(), 0, "le disque ne tourne plus")
	combat.start()
	for turn: int in 4:  # même en marquant beaucoup de points
		check(combat.phase != Combat.Phase.ENDED, "tour %d : ça continue" % (turn + 1))
		combat.board.balance.add_player_damage(30)
		check(combat.board.balance.value < Balance.WIN_GAP, "on ne peut pas gagner")
		for lane: int in Board.LANE_COUNT:  # personne en face : on ne regarde que la balance
			combat.board.remove_card(Board.Side.ENEMY, lane)
		combat.draw_turn()
		combat.end_turn()
		if turn < 3:
			check(combat.phase != Combat.Phase.ENDED or combat.outcome == Balance.Outcome.ENEMY_WON, "jamais gagné")
		if combat.phase == Combat.Phase.ENDED:
			break
	check(combat.phase == Combat.Phase.ENDED and combat.outcome == Balance.Outcome.ENEMY_WON, "perdu au plus tard au 4e tour")
	check(combat.board.balance.value <= -Balance.WIN_GAP, "la balance est tombée de son côté")


func test_projection_cards_are_too_strong() -> void:
	var combat: Combat = make_projection()
	combat.start()
	next_turn(combat)
	var strongest: int = 0
	for card: CardInstance in combat.board.cards_of(Board.Side.ENEMY):
		strongest = maxi(strongest, card.data.attack)
	check(strongest >= 5, "ses cartes ont au moins 5 d'attaque")


func test_sergeant_leaves_forever_and_nothing_else_is_lost() -> void:
	var run := make_run(false)
	var better := (load("res://data/cards/sergeant_bolt.tres") as CardData).duplicate() as CardData
	better.attack += 1
	run.deck.append(better)
	beat_boss(run)
	run.take_boss_card(run.zone.boss_choice_cards[1])
	var bag := load("res://data/items/trash_bag.tres") as ItemData
	run.items = [bag] as Array[ItemData]
	run.money = 9
	var others: Array[CardData] = run.deck.filter(func(card: CardData) -> bool: return card != better)
	run.start_projection_fight()
	run.spend_item(bag)
	var combat: Combat = run.create_combat(trash())
	combat.start()
	for turn: int in 4:
		next_turn(combat)
	run.finish_combat(combat)
	check_eq(run.stage, ZoneRun.Stage.SACRIFICE, "il se sacrifie")
	check(run.deck.has(better), "il est encore là pour sa scène")
	check(run.end_sacrifice(), "la scène se termine")
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "la zone est finie")
	check_eq(run.deck, others, "amélioré ou pas, il part, et lui seul")
	check(run.money == 9 and run.items == [bag] and run.zone_defeats == 0, "ni argent, ni objet, ni défaite")


func test_no_sergeant_no_scene() -> void:
	var run := make_run(false)
	beat_boss(run)
	run.take_boss_card(run.zone.boss_choice_cards[0])
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "sans lui, la zone se termine normalement")


func test_sacrifice_can_be_saved_and_resumed() -> void:
	const PATH: String = "user://test_zone_6_save.json"
	var run := make_run()
	beat_boss(run)
	run.take_boss_card(run.zone.boss_choice_cards[0])
	for step: int in 3:
		if step == 1:
			run.start_projection_fight()
		elif step == 2:
			var combat: Combat = run.create_combat(trash())
			combat.start()
			for turn: int in 4:
				next_turn(combat)
			run.finish_combat(combat)
		check(SaveGame.write(run, {}, PATH), "la partie s'écrit")
		var back: ZoneRun = SaveGame.read(PATH).get("run")
		check_eq(back.stage, run.stage, "à la même étape")
		check_eq(back.current_enemy(), run.current_enemy(), "contre le même adversaire")
		check_eq(back.deck.size(), run.deck.size(), "avec le même deck")
	SaveGame.erase(PATH)


# --- La zone ---------------------------------------------------------------------

func test_zone_6_is_complete() -> void:
	var zone := load(ZONE) as ZoneData
	check_eq((load("res://data/zones/zone_5.tres") as ZoneData).next_zone, zone, "elle suit le grenier")
	check_eq(zone.encounters.size(), 5, "5 combats")
	check(zone.disc_every == 3 and zone.boss.disc_every == 2, "tous les 3 tours, puis tous les 2")
	check_eq(zone.currency_name, "yeux", "la monnaie")
	check(zone.ally_card.has_sigil(&"lullaby"), "la boîte à musique berce")
	check_eq(zone.boss_choice_cards.size(), 3, "3 ennemis au choix après la platine")
	check_eq(zone.merchant_cards.size(), 6, "6 cartes en boutique")
	for card: CardData in zone.merchant_cards:
		check(card.price > 0, "%s a un prix" % card.display_name)
	check_eq(zone.memories.size(), zone.encounters.size() + 1, "un souvenir au début, puis un par combat gagné")
