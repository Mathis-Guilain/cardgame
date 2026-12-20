extends TestCase
## Tests de la structure des zones 2 à 6 et de la boutique (étape 5.1).

const ZONE_TEST: String = "res://data/zones/zone_test.tres"
const STARTER: String = "res://data/decks/starter_deck.tres"
const TRASH: String = "res://data/cards/trash.tres"
const ERMINE: String = "res://data/cards/ermine.tres"
const GOLDEN: String = "res://data/cards/golden_trash.tres"


func new_run(money: int = 0) -> ZoneRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var run := ZoneRun.new(load(ZONE_TEST) as ZoneData, load(STARTER) as DeckData, rng)
	run.money = money
	return run


func win_current(run: ZoneRun) -> void:
	var combat: Combat = run.create_combat(load(TRASH) as CardData)
	combat.start()
	combat.board.balance.add_player_damage(Balance.WIN_GAP)
	combat._check_end()
	run.finish_combat(combat)


## Gagne le combat en cours et entre dans la boutique.
func reach_shop(run: ZoneRun) -> void:
	win_current(run)
	run.choose_event(ZoneRun.EventType.SHOP)


func test_test_zone_has_seven_combats_and_events() -> void:
	var zone := load(ZONE_TEST) as ZoneData
	check_eq(zone.encounters.size(), 7, "7 combats avant le mini-boss")
	check_eq(zone.between_combats, ZoneData.BetweenCombats.EVENTS, "événements entre les combats")
	check(zone.golden_trash_card != null, "la boutique vend l'Ordure dorée")


func test_win_opens_event_choice_with_shop() -> void:
	var run := new_run()
	win_current(run)
	check_eq(run.stage, ZoneRun.Stage.EVENT_CHOICE, "choix d'événement après la victoire")
	check(run.event_choices.has(ZoneRun.EventType.SHOP), "la boutique est proposée")
	check(not run.choose_event(ZoneRun.EventType.CHEST), "un événement non proposé est refusé")
	check(run.choose_event(ZoneRun.EventType.SHOP), "on entre dans la boutique")
	check_eq(run.stage, ZoneRun.Stage.SHOP, "dans la boutique")
	check_eq(run.shop_offer.size(), 3, "3 cartes en vente")


func test_lights_follow_won_combats() -> void:
	var run := new_run()
	check_eq(run.combats_won(), 0, "aucune lumière au départ")
	reach_shop(run)
	check_eq(run.combats_won(), 1, "1 lumière après le premier combat")
	run.leave_event()
	check_eq(run.combats_won(), 1, "toujours 1 au combat suivant")
	check_eq(run.encounter_index, 1, "deuxième combat")


func test_buy_several_cards_once_each() -> void:
	var run := new_run(50)
	reach_shop(run)
	var first: CardData = run.shop_offer[0]
	var second: CardData = run.shop_offer[1]
	var money_before: int = run.money
	check(run.buy_card(first), "achat 1")
	check(run.buy_card(second), "achat 2 dans la même visite")
	check(not run.buy_card(first), "une carte ne s'achète qu'une fois")
	check(run.deck.has(first) and run.deck.has(second), "les cartes sont dans le deck")
	check_eq(run.money, money_before - first.price - second.price, "prix payés")


func test_buy_refused_without_money() -> void:
	var run := new_run()
	reach_shop(run)
	run.money = 0
	check(not run.buy_card(run.shop_offer[0]), "pas assez d'argent")


func test_remove_card_once_per_visit() -> void:
	var run := new_run(20)
	reach_shop(run)
	var size_before: int = run.deck.size()
	var price: int = run.zone.shop_service_price
	var money_before: int = run.money
	check(run.remove_card(run.deck[0]), "retrait accepté")
	check_eq(run.deck.size(), size_before - 1, "une carte de moins")
	check_eq(run.money, money_before - price, "service payé")
	check(not run.remove_card(run.deck[0]), "une seule fois par visite")


func test_ermine_cannot_be_removed() -> void:
	var run := new_run(20)
	var ermine := load(ERMINE) as CardData
	run.deck.append(ermine)
	reach_shop(run)
	check(not run.remove_card(ermine), "l'hermine reste")


func test_golden_trash_joins_the_deck_and_goes_to_discard() -> void:
	var run := new_run(20)
	reach_shop(run)
	check(run.buy_golden_trash(), "Ordure dorée achetée")
	check(not run.buy_golden_trash(), "une seule par visite")
	var golden := load(GOLDEN) as CardData
	check(run.deck.has(golden), "elle est dans le deck")
	# En combat, ce n'est pas une Ordure de la pile : morte, elle va dans la défausse.
	var deck := DeckData.new()
	deck.cards = [golden]
	var cards := CombatDeck.new(deck, load(TRASH) as CardData)
	var instance: CardInstance = cards.draw_from_deck()
	check(not cards.is_trash(instance), "pas une Ordure ordinaire")
	cards.discard(instance)
	check(cards.discard_pile.has(instance), "elle va dans la défausse")


func test_shop_services_only_in_shop() -> void:
	var run := new_run(20)
	check(not run.remove_card(run.deck[0]), "pas de retrait pendant un combat")
	check(not run.buy_golden_trash(), "pas d'achat pendant un combat")


func test_full_test_zone_reaches_boss() -> void:
	var run := new_run()
	for i: int in 7:
		reach_shop(run)
		run.leave_event()
	check(run.is_boss_fight(), "mini-boss après 7 combats")
	check_eq(run.combats_won(), 7, "7 lumières")
	win_current(run)
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "zone terminée")
