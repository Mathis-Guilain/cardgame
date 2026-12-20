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
	run.event_choices = [ZoneRun.EventType.SHOP]  # le tirage est au hasard : on l'impose
	run.choose_event(ZoneRun.EventType.SHOP)


func test_test_zone_has_five_combats_and_events() -> void:
	var zone := load(ZONE_TEST) as ZoneData
	check_eq(zone.encounters.size(), 5, "5 combats avant le mini-boss")
	check_eq(zone.between_combats, ZoneData.BetweenCombats.EVENTS, "événements entre les combats")
	check(zone.golden_trash_card != null, "la boutique vend l'Ordure dorée")


func test_win_opens_event_choice_with_shop() -> void:
	var run := new_run()
	win_current(run)
	check_eq(run.stage, ZoneRun.Stage.EVENT_CHOICE, "choix d'événement après la victoire")
	run.event_choices = [ZoneRun.EventType.SHOP]  # le tirage est au hasard : on l'impose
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
	check(run.is_boss_fight(), "mini-boss après 5 combats")
	check_eq(run.combats_won(), 5, "5 lumières")
	win_current(run)
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "zone terminée")


# --- Coffre (étape 5.3) --------------------------------------------------------

func reach_chest(run: ZoneRun) -> void:
	win_current(run)
	run.event_choices = [ZoneRun.EventType.CHEST]
	run.choose_event(ZoneRun.EventType.CHEST)


func test_event_choice_offers_two_different_events() -> void:
	var run := new_run()
	win_current(run)
	check_eq(run.event_choices.size(), 2, "2 événements proposés")
	check(run.event_choices[0] != run.event_choices[1], "deux événements différents")
	for event_type: int in run.event_choices:
		check(ZoneRun.IMPLEMENTED_EVENTS.has(event_type), "seulement des événements qui existent")


func test_chest_gives_one_free_card_among_three() -> void:
	var run := new_run()
	reach_chest(run)
	check_eq(run.stage, ZoneRun.Stage.CHEST, "on ouvre le coffre")
	check_eq(run.chest_offer.size(), 3, "3 cartes")
	var card: CardData = run.chest_offer[1]
	var deck_size: int = run.deck.size()
	check(run.take_chest_card(card), "carte gardée")
	check_eq(run.money, 0, "gratuit : on n'a rien payé")
	check_eq(run.deck.size(), deck_size + 1, "une carte de plus")
	check(run.deck.has(card), "c'est la bonne")
	check(not run.take_chest_card(run.chest_offer[0]), "une seule carte")


func test_chest_must_be_chosen_before_leaving() -> void:
	var run := new_run()
	reach_chest(run)
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.CHEST, "on ne part pas sans choisir")
	run.take_chest_card(run.chest_offer[0])
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "combat suivant")
	check_eq(run.encounter_index, 1, "deuxième combat")


# --- Autel de sacrifice (étape 5.4) --------------------------------------------

func reach_altar(run: ZoneRun) -> void:
	win_current(run)
	run.event_choices = [ZoneRun.EventType.ALTAR]
	run.choose_event(ZoneRun.EventType.ALTAR)


func index_of(run: ZoneRun, card_id: StringName) -> int:
	for i: int in run.deck.size():
		if run.deck[i].id == card_id:
			return i
	return -1


func test_graft_moves_sigil_and_removes_sacrifice() -> void:
	var run := new_run()
	reach_altar(run)
	check_eq(run.stage, ZoneRun.Stage.ALTAR, "à l'autel")
	var knight: int = index_of(run, &"pan_knight")
	var goblin: int = index_of(run, &"goblin")
	var shield: SigilData = run.deck[knight].sigils[0]
	var size_before: int = run.deck.size()
	check(run.graft(knight, goblin, shield), "greffe acceptée")
	check_eq(run.deck.size(), size_before - 1, "la carte sacrifiée quitte le deck")
	var grafted_count: int = 0
	var plain_count: int = 0
	for card: CardData in run.deck:
		if card.id == &"goblin":
			if card.has_sigil(&"human_shield"):
				grafted_count += 1
			else:
				plain_count += 1
	check_eq(grafted_count, 1, "un seul Gobelin reçoit le sigil")
	check_eq(plain_count, 2, "les autres Gobelins sont inchangés")
	check(not (load("res://data/cards/goblin.tres") as CardData).has_sigil(&"human_shield"), "le fichier de la carte n'est pas modifié")
	check(not run.graft(index_of(run, &"pan_knight"), index_of(run, &"goblin"), shield), "une seule greffe par visite")


func test_altar_refusals() -> void:
	var run := new_run()
	run.deck.append(load(ERMINE) as CardData)
	reach_altar(run)
	var goblin: int = index_of(run, &"goblin")
	var knight: int = index_of(run, &"pan_knight")
	var ermine: int = index_of(run, &"ermine")
	var shield: SigilData = run.deck[knight].sigils[0]
	check(not run.can_sacrifice_at_altar(goblin), "une carte sans sigil ne se sacrifie pas")
	check(not run.can_sacrifice_at_altar(ermine), "l'hermine ne se sacrifie pas")
	check(run.can_receive_sigil(ermine, shield), "l'hermine peut recevoir un sigil")
	var other_knight: int = -1
	for i: int in run.deck.size():
		if run.deck[i].id == &"pan_knight" and i != knight:
			other_knight = i
	check(not run.can_graft(knight, other_knight, shield), "pas deux fois le même sigil")
	check(not run.can_graft(knight, knight, shield), "pas sur elle-même")


func test_max_three_sigils() -> void:
	var run := new_run()
	reach_altar(run)
	var target := CardData.new()
	target.display_name = "Cobaye"
	for id: String in ["crab", "hidden", "spiteful"]:
		target.sigils.append(load("res://data/sigils/%s.tres" % id) as SigilData)
	run.deck.append(target)
	var knight: int = index_of(run, &"pan_knight")
	check(not run.can_receive_sigil(run.deck.size() - 1, run.deck[knight].sigils[0]), "déjà 3 sigils : refusé")


func test_altar_can_be_left_without_grafting() -> void:
	var run := new_run()
	reach_altar(run)
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "on peut partir sans greffer")


func test_strange_copy_keeps_grafted_sigils() -> void:
	var run := new_run()
	reach_altar(run)
	var knight: int = index_of(run, &"pan_knight")
	var goblin: int = index_of(run, &"goblin")
	run.graft(knight, goblin, run.deck[knight].sigils[0])
	var grafted: CardData = null
	for card: CardData in run.deck:
		if card.id == &"goblin" and card.has_sigil(&"human_shield"):
			grafted = card
	check(StrangeCards.make(grafted).has_sigil(&"human_shield"), "la copie étrange garde le sigil greffé")


# --- Amélioration (étape 5.5) --------------------------------------------------

func reach_upgrade(run: ZoneRun) -> void:
	win_current(run)
	var forced: Array[int] = [ZoneRun.EventType.UPGRADE]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.UPGRADE)


func test_upgrade_one_copy_only() -> void:
	var run := new_run()
	reach_upgrade(run)
	check_eq(run.stage, ZoneRun.Stage.UPGRADE, "à l'établi")
	var goblin: int = index_of(run, &"goblin")
	var base: CardData = run.deck[goblin]
	check(run.upgrade(goblin, ZoneRun.UpgradeStat.ATTACK), "amélioration acceptée")
	check_eq(run.deck[goblin].attack, base.attack + 1, "+1 ATK")
	check_eq(run.deck[goblin].health, base.health, "PV inchangés")
	var plain: int = 0
	for card: CardData in run.deck:
		if card.id == &"goblin" and card.attack == base.attack:
			plain += 1
	check_eq(plain, 2, "les autres Gobelins sont inchangés")
	check_eq(base.attack, (load("res://data/cards/goblin.tres") as CardData).attack, "le fichier de la carte n'est pas modifié")
	check(not run.upgrade(goblin, ZoneRun.UpgradeStat.HEALTH), "une seule amélioration par visite")
	check_eq(run.money, 0, "gratuit")


func test_upgrade_health_and_ermine() -> void:
	var run := new_run()
	run.deck.append(load(ERMINE) as CardData)
	reach_upgrade(run)
	var ermine: int = index_of(run, &"ermine")
	check(run.upgrade(ermine, ZoneRun.UpgradeStat.HEALTH), "l'hermine peut être améliorée")
	check_eq(run.deck[ermine].health, 3, "hermine 1/3")
	check(not run.deck[ermine].can_be_sacrificed, "elle reste insacrifiable")
	check_eq(StrangeCards.make(run.deck[ermine]).health, 4, "la copie étrange garde l'amélioration (+1)")


func test_upgrade_can_be_left() -> void:
	var run := new_run()
	reach_upgrade(run)
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "on peut partir sans améliorer")


func test_altar_and_upgrade_always_offered_before_boss() -> void:
	for seed_value: int in 40:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var run := ZoneRun.new(load("res://data/zones/zone_test.tres") as ZoneData, load("res://data/decks/starter_deck.tres") as DeckData, random)
		var offered: Array[int] = []
		while not run.is_boss_fight():
			win_current(run)
			for event_type: int in run.event_choices:
				offered.append(event_type)
			run.choose_event(ZoneRun.EventType.SHOP if run.event_choices.has(ZoneRun.EventType.SHOP) else run.event_choices[0])
			if run.stage == ZoneRun.Stage.CHEST:
				run.take_chest_card(run.chest_offer[0])
			run.leave_event()
		if not (offered.has(ZoneRun.EventType.ALTAR) and offered.has(ZoneRun.EventType.UPGRADE)):
			check(false, "graine %d : autel ou amélioration jamais proposé" % seed_value)
			return
	check(true, "toujours proposés")


func test_guarantee_with_a_single_choice_left() -> void:
	var zone: ZoneData = (load("res://data/zones/zone_test.tres") as ZoneData).duplicate() as ZoneData
	var one: Array[EnemyPlan] = [zone.encounters[0]]
	zone.encounters = one
	for seed_value: int in 20:
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var run := ZoneRun.new(zone, load("res://data/decks/starter_deck.tres") as DeckData, random)
		win_current(run)
		check(run.event_choices.has(ZoneRun.EventType.ALTAR) and run.event_choices.has(ZoneRun.EventType.UPGRADE), "graine %d : autel + amélioration imposés" % seed_value)


func test_upgrade_and_graft_are_remembered_for_display() -> void:
	var run := new_run()
	reach_upgrade(run)
	var goblin: int = index_of(run, &"goblin")
	run.upgrade(goblin, ZoneRun.UpgradeStat.ATTACK)
	var card: CardData = run.deck[goblin]
	check_eq(card.attack_bonus, 1, "bonus d'attaque noté")
	check_eq(card.health_bonus, 0, "pas de bonus de PV")
	check(card.is_modified(), "carte marquée comme modifiée")
	run.leave_event()
	win_current(run)
	var forced: Array[int] = [ZoneRun.EventType.ALTAR]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.ALTAR)
	goblin = -1
	for i: int in run.deck.size():
		if run.deck[i].attack_bonus > 0:
			goblin = i
	var knight: int = index_of(run, &"pan_knight")
	var shield: SigilData = run.deck[knight].sigils[0]
	check(run.graft(knight, goblin, shield), "greffe sur le Gobelin amélioré")
	var grafted: CardData = null
	for c: CardData in run.deck:
		if c.attack_bonus > 0:
			grafted = c
	check(grafted.grafted_sigils.has(shield), "sigil greffé noté")
	check_eq(grafted.attack_bonus, 1, "l'amélioration est gardée après la greffe")
	var strange: CardData = StrangeCards.make(grafted)
	check(strange.grafted_sigils.has(shield) and strange.attack_bonus == 1, "la copie étrange garde les marques")
	var tip: String = CardText.tooltip(CardInstance.new(grafted))
	check(tip.contains("(greffé)") and tip.contains("Améliorée : +1 ATK"), "infobulle à jour")
