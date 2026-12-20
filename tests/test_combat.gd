extends TestCase
## Déroulé du tour (6 phases), coûts en sacrifice, suite de cartes de l'ennemi.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const TRASH_CARD: String = "res://data/cards/trash.tres"


func make_data(attack: int, health: int, cost: int = 0, card_name: String = "Test") -> CardData:
	var data := CardData.new()
	data.display_name = card_name
	data.attack = attack
	data.health = health
	data.sacrifice_cost = cost
	return data


## Deck de `size` exemplaires de la même carte : l'ordre de pioche n'a pas d'importance.
func deck_of(data: CardData, size: int = 10) -> DeckData:
	var deck := DeckData.new()
	for i: int in size:
		deck.cards.append(data)
	return deck


func new_combat(deck: DeckData, plan: EnemyPlan = null) -> Combat:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return Combat.new(deck, load(TRASH_CARD) as CardData, rng, plan)


## Combat démarré, carte du tour piochée dans le deck : on est en phase de pose.
func combat_in_play_phase(deck: DeckData, plan: EnemyPlan = null) -> Combat:
	var combat := new_combat(deck, plan)
	combat.start()
	combat.draw_turn()
	return combat


# --- Début du combat et pioche -------------------------------------------------

func test_start_draws_hand_and_waits_for_turn_draw() -> void:
	var combat := new_combat(deck_of(make_data(1, 1)))
	check_eq(combat.phase, Combat.Phase.NOT_STARTED, "pas encore commencé")
	combat.start()
	check_eq(combat.turn, 1, "tour 1")
	check_eq(combat.phase, Combat.Phase.DRAW, "on commence par piocher")
	check_eq(combat.player_cards.hand.size(), 5, "main de départ de 5 cartes")


func test_enemy_setup_cards_are_placed_before_turn_one() -> void:
	var plan := EnemyPlan.new().add(0, 2, make_data(1, 1, 0, "Setup"))
	var combat := new_combat(deck_of(make_data(1, 1)), plan)
	combat.start()
	check(combat.board.get_card(E, 2) != null, "la carte du tour 0 est déjà posée")


func test_turn_draw_gives_one_deck_card_and_one_trash() -> void:
	var combat := new_combat(deck_of(make_data(1, 1)))
	combat.start()
	var drawn: Array[CardInstance] = combat.draw_turn()
	check_eq(drawn.size(), 2, "on pioche 2 cartes, aussi au tour 1")
	check(drawn.size() == 2 and not combat.player_cards.is_trash(drawn[0]), "une carte du deck")
	check(drawn.size() == 2 and combat.player_cards.is_trash(drawn[1]), "et une Ordure")
	check_eq(combat.player_cards.hand.size(), 7, "5 + 2 cartes")
	check_eq(combat.phase, Combat.Phase.PLAY, "phase de pose")


func test_turn_draw_with_empty_deck_gives_only_trash() -> void:
	var combat := new_combat(deck_of(make_data(1, 1), 5))
	combat.start()
	var drawn: Array[CardInstance] = combat.draw_turn()
	check_eq(drawn.size(), 1, "deck vide : seulement l'Ordure")
	check(drawn.size() == 1 and combat.player_cards.is_trash(drawn[0]), "c'est bien une Ordure")
	check_eq(combat.phase, Combat.Phase.PLAY, "on peut quand même jouer")


func test_only_one_draw_per_turn() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	check(combat.draw_turn().is_empty(), "deuxième pioche refusée")
	check_eq(combat.player_cards.hand.size(), 7, "toujours 7 cartes")


func test_cannot_play_or_end_turn_before_drawing() -> void:
	var combat := new_combat(deck_of(make_data(1, 1)))
	combat.start()
	var card: CardInstance = combat.player_cards.hand[0]
	check(not combat.play_card(card, 0), "pas de pose avant la pioche")
	check(not combat.end_turn(), "pas de fin de tour avant la pioche")


# --- Pose et sacrifices --------------------------------------------------------

func test_play_free_card() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	var card: CardInstance = combat.player_cards.hand[0]
	check(combat.play_card(card, 1), "pose réussie")
	check(combat.board.get_card(P, 1) == card, "la carte est dans le couloir 1")
	check(not combat.player_cards.hand.has(card), "elle a quitté la main")


func test_unlimited_cards_per_turn() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	for lane: int in Board.LANE_COUNT:
		check(combat.play_card(combat.player_cards.hand[0], lane), "pose n°%d" % (lane + 1))
	check_eq(combat.board.cards_of(P).size(), 4, "4 cartes posées dans le même tour")


func test_cannot_play_on_occupied_lane() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	combat.play_card(combat.player_cards.hand[0], 0)
	check(not combat.play_card(combat.player_cards.hand[0], 0), "couloir occupé")


func test_cannot_play_card_not_in_hand() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	var stranger := CardInstance.new(make_data(1, 1))
	check(not combat.play_card(stranger, 0), "carte qui n'est pas dans la main")


func test_costly_card_needs_exact_number_of_sacrifices() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	combat.play_card(combat.player_cards.hand[0], 0)
	combat.play_card(combat.player_cards.hand[0], 2)
	var mage := CardInstance.new(make_data(2, 1, 1, "Mage"))
	combat.player_cards.hand.append(mage)
	var none: Array[int] = []
	var two: Array[int] = [0, 2]
	check(not combat.play_card(mage, 1, none), "coût 1 : 0 sacrifice refusé")
	check(not combat.play_card(mage, 1, two), "coût 1 : 2 sacrifices refusés")
	var empty_lane: Array[int] = [3]
	check(not combat.play_card(mage, 1, empty_lane), "on ne sacrifie pas un couloir vide")
	var good: Array[int] = [0]
	check(combat.play_card(mage, 1, good), "coût 1 : 1 sacrifice accepté")
	check(combat.board.is_lane_free(P, 0), "la carte sacrifiée a quitté le terrain")


func test_same_lane_cannot_be_sacrificed_twice() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	combat.play_card(combat.player_cards.hand[0], 0)
	var big := CardInstance.new(make_data(3, 3, 2, "Gros"))
	combat.player_cards.hand.append(big)
	var twice: Array[int] = [0, 0]
	check(not combat.play_card(big, 1, twice), "le même couloir compte une seule fois")


func test_sacrificed_card_goes_to_discard_and_trash_disappears() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	var normal: CardInstance = combat.player_cards.hand[0]
	combat.play_card(normal, 0)
	var junk := CardInstance.new(load(TRASH_CARD) as CardData)
	combat.player_cards.hand.append(junk)
	combat.play_card(junk, 1)
	var big := CardInstance.new(make_data(3, 3, 2, "Gros"))
	combat.player_cards.hand.append(big)
	var lanes: Array[int] = [0, 1]
	check(combat.play_card(big, 2, lanes), "2 sacrifices payés")
	check(combat.player_cards.discard_pile.has(normal), "la carte normale est défaussée")
	check(not combat.player_cards.discard_pile.has(junk), "l'Ordure a disparu")


func test_new_card_can_take_lane_freed_by_sacrifice() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	combat.play_card(combat.player_cards.hand[0], 2)
	var mage := CardInstance.new(make_data(2, 1, 1, "Mage"))
	combat.player_cards.hand.append(mage)
	var lanes: Array[int] = [2]
	check(combat.play_card(mage, 2, lanes), "pose dans le couloir libéré")
	check(combat.board.get_card(P, 2) == mage, "le Mage a pris la place")


# --- Fin du tour : attaques, ennemi, vérifications -----------------------------

func test_placed_card_attacks_at_end_of_same_turn() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(2, 1)))
	combat.play_card(combat.player_cards.hand[0], 0)
	combat.end_turn()
	check_eq(combat.board.balance.value, 2, "la carte posée a tapé dès ce tour")


func test_end_turn_moves_to_next_turn_draw() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	check(combat.end_turn(), "fin de tour acceptée")
	check_eq(combat.turn, 2, "tour 2")
	check_eq(combat.phase, Combat.Phase.DRAW, "on repioche")


func test_player_attacks_before_enemy_places() -> void:
	# L'ennemi pose au tour 1 dans le couloir 0 : le joueur a déjà tapé, couloir vide.
	var plan := EnemyPlan.new().add(1, 0, make_data(1, 5, 0, "Ennemi"))
	var combat := combat_in_play_phase(deck_of(make_data(2, 3)), plan)
	var mine: CardInstance = combat.player_cards.hand[0]
	combat.play_card(mine, 0)
	combat.end_turn()
	var enemy := combat.board.get_card(E, 0)
	check(enemy != null and enemy.health == 5, "la carte ennemie arrive après l'attaque du joueur")
	check_eq(combat.board.balance.value, 2, "le joueur a tapé dans la balance")
	check_eq(mine.health, 2, "la carte ennemie attaque dès son tour d'arrivée")


func test_enemy_attacks_empty_lane_into_balance() -> void:
	var plan := EnemyPlan.new().add(1, 3, make_data(3, 1, 0, "Ennemi"))
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)), plan)
	combat.end_turn()
	check_eq(combat.board.balance.value, -3, "3 dégâts pour l'ennemi")


func test_enemy_card_waits_while_lane_is_occupied() -> void:
	var plan := EnemyPlan.new()
	plan.add(1, 0, make_data(0, 1, 0, "Premier"))
	plan.add(2, 0, make_data(0, 1, 0, "Second"))
	var combat := combat_in_play_phase(deck_of(make_data(0, 3)), plan)
	combat.end_turn()  # tour 1 : « Premier » arrive
	combat.draw_turn()
	combat.end_turn()  # tour 2 : couloir 0 occupé, « Second » attend
	check_eq(combat.board.get_card(E, 0).data.display_name, "Premier", "Premier est toujours là")
	# On tue « Premier » avec une carte à 1 d'attaque.
	combat.draw_turn()
	var killer := CardInstance.new(make_data(1, 1, 0, "Tueur"))
	combat.player_cards.hand.append(killer)
	combat.play_card(killer, 0)
	combat.end_turn()  # tour 3 : Premier meurt, puis Second est posé
	var second := combat.board.get_card(E, 0)
	check(second != null and second.data.display_name == "Second", "Second arrive dès que le couloir est libre")


func test_player_victory_stops_before_enemy_turn() -> void:
	var plan := EnemyPlan.new().add(1, 1, make_data(9, 9, 0, "Monstre"))
	var combat := combat_in_play_phase(deck_of(make_data(2, 1)), plan)
	combat.board.balance.add_player_damage(5)
	combat.play_card(combat.player_cards.hand[0], 0)
	var ended: Array[int] = []
	combat.combat_ended.connect(func(result: int) -> void: ended.append(result))
	combat.end_turn()
	check_eq(combat.phase, Combat.Phase.ENDED, "combat terminé")
	check_eq(combat.outcome, Balance.Outcome.PLAYER_WON, "victoire du joueur")
	check_eq(ended, [Balance.Outcome.PLAYER_WON] as Array[int], "signal de fin émis une fois")
	check(combat.board.is_lane_free(E, 1), "l'ennemi n'a pas joué")
	check_eq(combat.board.balance.money_earned(), 0, "écart 7 → 0 bonbon")


func test_enemy_victory_at_minus_seven() -> void:
	var plan := EnemyPlan.new().add(1, 0, make_data(7, 1, 0, "Brute"))
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)), plan)
	combat.end_turn()
	check_eq(combat.phase, Combat.Phase.ENDED, "combat terminé")
	check_eq(combat.outcome, Balance.Outcome.ENEMY_WON, "victoire de l'ennemi")


func test_no_action_after_combat_ended() -> void:
	var plan := EnemyPlan.new().add(1, 0, make_data(7, 1, 0, "Brute"))
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)), plan)
	combat.end_turn()
	check(combat.draw_turn().is_empty(), "pas de pioche")
	check(not combat.end_turn(), "pas de fin de tour")
	check(not combat.play_card(combat.player_cards.hand[0], 1), "pas de pose")


func test_dead_player_card_goes_to_discard_during_turn() -> void:
	var plan := EnemyPlan.new().add(1, 0, make_data(5, 9, 0, "Brute"))
	var combat := combat_in_play_phase(deck_of(make_data(0, 1)), plan)
	var mine: CardInstance = combat.player_cards.hand[0]
	combat.play_card(mine, 0)
	combat.end_turn()
	check(combat.board.is_lane_free(P, 0), "ma carte est morte")
	check(combat.player_cards.discard_pile.has(mine), "elle est dans la défausse")


# --- Défausse de la main contre un sacrifice -----------------------------------

func test_cannot_discard_hand_on_turn_one() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	var card: CardInstance = combat.player_cards.hand[0]
	combat.play_card(card, 0)
	check(not combat.discard_hand_for_sacrifice(0), "interdit au tour 1")
	check(combat.board.get_card(P, 0) == card, "la carte reste sur le terrain")
	check_eq(combat.player_cards.hand.size(), 6, "la main n'a pas changé (7 - 1 posée)")


func test_cannot_discard_hand_without_card_on_lane() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(1, 1)))
	combat.end_turn()
	combat.draw_turn()
	var size_before: int = combat.player_cards.hand.size()
	check(not combat.discard_hand_for_sacrifice(0), "rien à sacrifier dans le couloir 0")
	check_eq(combat.player_cards.hand.size(), size_before, "la main n'a pas changé")


func test_discard_hand_for_sacrifice_from_turn_two() -> void:
	var combat := combat_in_play_phase(deck_of(make_data(0, 5), 20))
	var sacrificed: CardInstance = combat.player_cards.hand[0]
	combat.play_card(sacrificed, 2)
	combat.end_turn()
	combat.draw_turn()
	var old_hand: Array[CardInstance] = combat.player_cards.hand.duplicate()
	check(combat.discard_hand_for_sacrifice(2), "autorisé au tour 2")
	check(combat.board.is_lane_free(P, 2), "la carte sacrifiée quitte le terrain")
	check(combat.player_cards.discard_pile.has(sacrificed), "elle va dans la défausse")
	check_eq(combat.player_cards.hand.size(), 5, "5 nouvelles cartes en main")
	for card: CardInstance in old_hand:
		if combat.player_cards.is_trash(card):
			check(not combat.player_cards.discard_pile.has(card), "les Ordures de l'ancienne main disparaissent")
		else:
			check(combat.player_cards.discard_pile.has(card), "l'ancienne main est défaussée")
