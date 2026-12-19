extends TestCase
## Deck de départ, pioche, main, défausse, remélange, Ordures, défausse de main.

const STARTER_DECK: String = "res://data/decks/starter_deck.tres"
const TRASH_CARD: String = "res://data/cards/trash.tres"
const P: int = Board.Side.PLAYER


func starter() -> DeckData:
	return load(STARTER_DECK) as DeckData


func trash() -> CardData:
	return load(TRASH_CARD) as CardData


## Générateur avec une graine fixe : le mélange est le même à chaque test.
func seeded_rng(seed_value: int = 42) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Petit deck de test de `size` cartes 1/1.
func small_deck(size: int) -> DeckData:
	var deck := DeckData.new()
	for i: int in size:
		var data := CardData.new()
		data.display_name = "Carte %d" % i
		data.attack = 1
		data.health = 1
		deck.cards.append(data)
	return deck


func count_by_id(deck: DeckData) -> Dictionary:
	var counts: Dictionary = {}
	for card: CardData in deck.cards:
		counts[card.id] = counts.get(card.id, 0) + 1
	return counts


func test_starter_deck_has_fifteen_cards_as_designed() -> void:
	var deck := starter()
	check(deck != null, "le deck de départ se charge")
	check_eq(deck.cards.size(), 15, "15 cartes")
	var counts := count_by_id(deck)
	check_eq(counts.get(&"goblin", 0), 3, "3 Gobelins")
	check_eq(counts.get(&"pan_knight", 0), 3, "3 Chevaliers à la casserole")
	check_eq(counts.get(&"trainee_healer", 0), 2, "2 Soigneurs stagiaires")
	check_eq(counts.get(&"little_mage", 0), 3, "3 Petits mages")
	check_eq(counts.get(&"clumsy_archer", 0), 2, "2 Archers maladroits")
	check_eq(counts.get(&"thief", 0), 2, "2 Voleurs")
	check_eq(counts.get(&"trash", 0), 0, "pas d'Ordure dans le deck")


func test_starting_hand_is_five_cards_from_deck() -> void:
	var cards := CombatDeck.new(starter(), trash(), seeded_rng())
	check_eq(cards.draw_pile.size(), 15, "15 cartes à piocher au départ")
	cards.draw_starting_hand()
	check_eq(cards.hand.size(), 5, "5 cartes en main")
	check_eq(cards.draw_pile.size(), 10, "10 cartes restantes")
	for card: CardInstance in cards.hand:
		check(not cards.is_trash(card), "la main de départ ne contient pas d'Ordure")


func test_hand_has_no_limit() -> void:
	var cards := CombatDeck.new(starter(), trash(), seeded_rng())
	cards.draw_starting_hand()
	for i: int in 4:
		cards.draw_from_deck()
		cards.draw_trash()
	check_eq(cards.hand.size(), 13, "5 + 8 cartes, aucune limite")


func test_trash_pile_is_unlimited_and_outside_deck() -> void:
	var cards := CombatDeck.new(starter(), trash(), seeded_rng())
	for i: int in 30:
		var card := cards.draw_trash()
		check(card != null and cards.is_trash(card), "pioche d'Ordure n°%d" % i)
	check_eq(cards.draw_pile.size(), 15, "piocher des Ordures ne touche pas au deck")


func test_same_seed_gives_same_order() -> void:
	var a := CombatDeck.new(starter(), trash(), seeded_rng(7))
	var b := CombatDeck.new(starter(), trash(), seeded_rng(7))
	var ids_a: Array[StringName] = []
	var ids_b: Array[StringName] = []
	for card: CardInstance in a.draw_pile:
		ids_a.append(card.data.id)
	for card: CardInstance in b.draw_pile:
		ids_b.append(card.data.id)
	check_eq(ids_a, ids_b, "même graine, même mélange")


func test_deck_is_shuffled() -> void:
	# Avec 15 cartes, il est quasi impossible que 5 graines donnent toutes l'ordre du fichier.
	var original: Array[StringName] = []
	for data: CardData in starter().cards:
		original.append(data.id)
	var all_identical: bool = true
	for seed_value: int in [1, 2, 3, 4, 5]:
		var ids: Array[StringName] = []
		for card: CardInstance in CombatDeck.new(starter(), trash(), seeded_rng(seed_value)).draw_pile:
			ids.append(card.data.id)
		if ids != original:
			all_identical = false
	check(not all_identical, "le deck doit être mélangé")


func test_empty_draw_pile_reshuffles_discard() -> void:
	var cards := CombatDeck.new(small_deck(2), trash(), seeded_rng())
	var first := cards.draw_from_deck()
	var second := cards.draw_from_deck()
	check(cards.draw_pile.is_empty(), "pioche vide")
	cards.take_from_hand(first)
	cards.discard(first)
	cards.take_from_hand(second)
	cards.discard(second)
	var reshuffled: Array[bool] = [false]
	cards.discard_reshuffled.connect(func() -> void: reshuffled[0] = true)
	var drawn := cards.draw_from_deck()
	check(reshuffled[0], "la défausse a été remélangée")
	check(drawn == first or drawn == second, "on repioche une carte de la défausse")
	check_eq(cards.discard_pile.size(), 0, "la défausse est vide")
	check_eq(cards.draw_pile.size(), 1, "il reste 1 carte à piocher")


func test_draw_returns_null_when_everything_is_empty() -> void:
	var cards := CombatDeck.new(small_deck(1), trash(), seeded_rng())
	cards.draw_from_deck()
	check(cards.draw_from_deck() == null, "plus rien à piocher : null")
	check_eq(cards.hand.size(), 1, "la main n'a pas changé")


func test_trash_disappears_instead_of_discard() -> void:
	var cards := CombatDeck.new(small_deck(3), trash(), seeded_rng())
	var junk := cards.draw_trash()
	cards.take_from_hand(junk)
	cards.discard(junk)
	check_eq(cards.discard_pile.size(), 0, "une Ordure ne va pas dans la défausse")


func test_take_from_hand() -> void:
	var cards := CombatDeck.new(small_deck(3), trash(), seeded_rng())
	var card := cards.draw_from_deck()
	check(cards.take_from_hand(card), "la carte est retirée de la main")
	check(not cards.take_from_hand(card), "elle n'y est plus")
	check_eq(cards.hand.size(), 0, "main vide")


func test_discard_hand_and_redraw() -> void:
	var cards := CombatDeck.new(starter(), trash(), seeded_rng())
	cards.draw_starting_hand()
	cards.draw_trash()
	var old_hand: Array[CardInstance] = cards.hand.duplicate()
	cards.discard_hand_and_redraw()
	check_eq(cards.hand.size(), 5, "5 nouvelles cartes")
	check_eq(cards.discard_pile.size(), 5, "les 5 cartes du deck défaussées (l'Ordure a disparu)")
	for card: CardInstance in cards.hand:
		check(not old_hand.has(card), "aucune ancienne carte dans la nouvelle main")


func test_combat_does_not_modify_deck_data() -> void:
	var deck := starter()
	var combat := Combat.new(deck, trash(), seeded_rng())
	combat.player_cards.draw_starting_hand()
	var card: CardInstance = combat.player_cards.hand[0]
	card.take_damage(5)
	combat.player_cards.take_from_hand(card)
	combat.player_cards.discard(card)
	check_eq(deck.cards.size(), 15, "le deck garde ses 15 cartes")
	for data: CardData in deck.cards:
		check(data.health >= 1, "%s garde ses PV d'origine" % data.display_name)


func test_dead_player_card_goes_to_discard() -> void:
	var combat := Combat.new(small_deck(3), trash(), seeded_rng())
	var card := combat.player_cards.draw_from_deck()
	combat.player_cards.take_from_hand(card)
	combat.board.place_card(P, 0, card)
	var killer_data := CardData.new()
	killer_data.attack = 5
	killer_data.health = 1
	combat.board.place_card(Board.Side.ENEMY, 0, CardInstance.new(killer_data))
	combat.board.resolve_attacks(Board.Side.ENEMY)
	check(combat.board.is_lane_free(P, 0), "la carte du joueur est morte")
	check(combat.player_cards.discard_pile.has(card), "elle est dans la défausse")


func test_dead_enemy_card_does_not_go_to_player_discard() -> void:
	var combat := Combat.new(small_deck(3), trash(), seeded_rng())
	var enemy_data := CardData.new()
	enemy_data.health = 1
	combat.board.place_card(Board.Side.ENEMY, 0, CardInstance.new(enemy_data))
	var card := combat.player_cards.draw_from_deck()
	combat.player_cards.take_from_hand(card)
	combat.board.place_card(P, 0, card)
	combat.board.resolve_attacks(P)
	check_eq(combat.player_cards.discard_pile.size(), 0, "la carte ennemie morte n'est pas à nous")


func test_cannot_discard_hand_on_turn_one() -> void:
	var combat := Combat.new(starter(), trash(), seeded_rng())
	combat.player_cards.draw_starting_hand()
	var card: CardInstance = combat.player_cards.hand[0]
	combat.player_cards.take_from_hand(card)
	combat.board.place_card(P, 0, card)
	check_eq(combat.turn, 1, "on est au tour 1")
	check(not combat.discard_hand_for_sacrifice(0), "interdit au tour 1")
	check(combat.board.get_card(P, 0) == card, "la carte reste sur le terrain")
	check_eq(combat.player_cards.hand.size(), 4, "la main n'a pas changé")


func test_cannot_discard_hand_without_card_on_lane() -> void:
	var combat := Combat.new(starter(), trash(), seeded_rng())
	combat.turn = 2
	combat.player_cards.draw_starting_hand()
	check(not combat.discard_hand_for_sacrifice(0), "rien à sacrifier dans le couloir 0")
	check_eq(combat.player_cards.hand.size(), 5, "la main n'a pas changé")


func test_discard_hand_for_sacrifice_from_turn_two() -> void:
	var combat := Combat.new(starter(), trash(), seeded_rng())
	combat.player_cards.draw_starting_hand()
	var sacrificed: CardInstance = combat.player_cards.hand[0]
	combat.player_cards.take_from_hand(sacrificed)
	combat.board.place_card(P, 2, sacrificed)
	combat.turn = 2
	check(combat.discard_hand_for_sacrifice(2), "autorisé au tour 2")
	check(combat.board.is_lane_free(P, 2), "la carte sacrifiée quitte le terrain")
	check(combat.player_cards.discard_pile.has(sacrificed), "elle va dans la défausse")
	check_eq(combat.player_cards.hand.size(), 5, "5 nouvelles cartes en main")
	check_eq(combat.player_cards.discard_pile.size(), 5, "1 sacrifiée + 4 de l'ancienne main")
