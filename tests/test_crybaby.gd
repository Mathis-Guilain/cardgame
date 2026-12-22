extends TestCase
## Pleurnichard (6e partie), et moment où une carte Planqué se montre.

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


func make_combat(plan: EnemyPlan) -> Combat:
	var deck := DeckData.new()
	for i: int in 15:
		deck.cards.append(make_data(0, 5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var combat := Combat.new(deck, load("res://data/cards/trash.tres") as CardData, rng, plan)
	combat.start()
	return combat


func goblins(cards: Array[CardInstance]) -> int:
	return cards.filter(func(card: CardInstance) -> bool: return card.data.id == &"goblin").size()


func test_a_hit_gives_a_goblin_to_the_player() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(1, 9)))
	combat.board.place_card(P, 1, CardInstance.new(make_data(0, 3, ["crybaby"])))
	combat.draw_turn()
	var before: int = combat.player_cards.hand.size()
	combat.end_turn()
	check_eq(combat.player_cards.hand.size(), before + 1, "une carte de plus en main")
	check_eq(goblins(combat.player_cards.hand), 1, "c'est un Gobelin")
	var goblin: CardInstance = combat.player_cards.hand.back()
	combat.draw_turn()
	check(combat.play_card(goblin, 0), "on peut le poser gratuitement")
	combat.board.destroy_card(P, 0)
	check(not combat.player_cards.discard_pile.has(goblin), "mort, il ne va pas dans la défausse")


func test_it_still_calls_when_it_dies() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(1, 9)))
	combat.board.place_card(P, 1, CardInstance.new(make_data(0, 1, ["crybaby"])))
	combat.draw_turn()
	combat.end_turn()
	check(combat.board.is_lane_free(P, 1), "la carte est morte")
	check_eq(goblins(combat.player_cards.hand), 1, "le Gobelin arrive quand même")


func test_enemy_goblin_takes_a_free_lane_at_its_next_turn() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(0, 9, ["crybaby"])))
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 9)))
	combat.draw_turn()
	combat.end_turn()
	check_eq(goblins(combat.board.cards_of(E)), 1, "le Gobelin est posé à la phase de l'adversaire")
	check_eq(goblins(combat.player_cards.hand), 0, "rien dans la main du joueur")


func test_enemy_goblin_waits_when_there_is_no_room() -> void:
	var plan := EnemyPlan.new().add(0, 1, make_data(0, 9, ["crybaby"]))
	for lane: int in [0, 2, 3]:
		plan.add(0, lane, make_data(0, 9))
	var combat := make_combat(plan)
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 9)))
	combat.draw_turn()
	combat.end_turn()
	check_eq(goblins(combat.board.cards_of(E)), 0, "aucun couloir libre : il attend")
	combat.board.destroy_card(E, 3)
	combat.draw_turn()
	combat.end_turn()
	check_eq(combat.board.get_card(E, 3).data.id, &"goblin", "il prend la place qui se libère")


func test_healing_and_ghosts_do_not_make_it_cry() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(2, 9, ["ghost"])))
	combat.board.place_card(P, 1, CardInstance.new(make_data(0, 3, ["crybaby"])))
	combat.draw_turn()
	combat.end_turn()
	check_eq(goblins(combat.player_cards.hand), 0, "un Fantôme passe à travers : personne ne pleure")


# --- Planqué ---------------------------------------------------------------------

func test_player_hidden_card_shows_itself_at_the_start_of_the_next_turn() -> void:
	var combat := make_combat(EnemyPlan.new().add(0, 1, make_data(2, 9)))
	var card := CardInstance.new(make_data(1, 1, ["hidden"]))
	var changes: Array[bool] = []
	combat.board.hidden_changed.connect(func(_s: int, _l: int, _c: CardInstance, hidden: bool) -> void: changes.append(hidden))
	combat.draw_turn()
	combat.board.place_card(P, 1, card)
	combat.end_turn()
	check_eq(card.health, 1, "planquée, elle n'a rien pris")
	check(not card.hidden, "dès le tour suivant, elle se montre")
	check_eq(changes, [true, false] as Array[bool], "l'affichage est prévenu aux deux moments")


func test_enemy_hidden_card_stays_hidden_during_the_player_attack() -> void:
	var combat := make_combat(EnemyPlan.new().add(1, 1, make_data(1, 1, ["hidden"])))
	combat.board.place_card(P, 1, CardInstance.new(make_data(1, 20)))
	combat.draw_turn()
	combat.end_turn()
	var card: CardInstance = combat.board.get_card(E, 1)
	check(card.hidden, "au tour du joueur, elle est encore planquée")
	combat.draw_turn()
	combat.end_turn()
	check(not card.is_dead() and not card.hidden, "elle a survécu puis s'est montrée")
