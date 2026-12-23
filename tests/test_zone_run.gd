extends TestCase
## Tests du parcours de zone (étape 4.1) et des nouvelles cartes de la zone 1.

const ZONE_1: String = "res://data/zones/zone_1.tres"
const STARTER: String = "res://data/decks/starter_deck.tres"
const TRASH: String = "res://data/cards/trash.tres"
const ERMINE: String = "res://data/cards/ermine.tres"
const P: int = Board.Side.PLAYER


func new_run() -> ZoneRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	return ZoneRun.new(load(ZONE_1) as ZoneData, load(STARTER) as DeckData, rng)


## Joue le combat en cours en forçant le résultat (sans jouer de cartes).
func finish_current(run: ZoneRun, player_wins: bool, extra_gap: int = 0) -> Combat:
	var combat: Combat = run.create_combat(load(TRASH) as CardData)
	combat.start()
	if player_wins:
		combat.board.balance.add_player_damage(Balance.WIN_GAP + extra_gap)
	else:
		combat.board.balance.add_enemy_damage(Balance.WIN_GAP)
	combat._check_end()
	run.finish_combat(combat)
	return combat


## Passe l'événement d'après-combat sans rien y faire (on entre dans la boutique et on part).
func skip_event(run: ZoneRun) -> void:
	var forced: Array[int] = [ZoneRun.EventType.SHOP]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.SHOP)
	run.leave_event()


func test_zone_1_data() -> void:
	var zone := load(ZONE_1) as ZoneData
	check_eq(zone.encounters.size(), 5, "5 combats avant le vieux monsieur")
	check(zone.shop_line != "", "l'enfant marchand tient la boutique")
	check(zone.golden_trash_card != null, "la boutique vend l'Ordure dorée")
	check(zone.boss != null and zone.boss.opponent_name == "Le vieux monsieur", "mini-boss : le vieux monsieur")
	check_eq(zone.merchant_cards.size(), 10, "7 cartes de la zone et 3 cartes d'invocation")
	check_eq(zone.win_bonus, 0, "aucun bonbon fixe par victoire")
	for card: CardData in zone.merchant_cards:
		check(card.price > 0, "%s a un prix" % card.display_name)
		for sigil: SigilData in card.sigils:
			check(SigilRegistry.has_behavior(sigil.id), "%s : sigil %s codé" % [card.display_name, sigil.id])
	for plan: EnemyPlan in zone.encounters:
		check(plan.opponent_name != "", "l'adversaire a un nom")
		check(not plan.placements.is_empty(), "%s pose des cartes" % plan.opponent_name)


func test_ermine_data() -> void:
	var ermine := load(ERMINE) as CardData
	check_eq([ermine.attack, ermine.health, ermine.sacrifice_cost], [1, 2, 0], "Hermine 1/2, coût 0")
	check(ermine.sigils.is_empty(), "sans sigil")
	check(ermine.is_permanent, "elle ne quitte jamais le deck")
	check(ermine.can_be_sacrificed, "mais elle peut être sacrifiée en combat")


func test_run_starts_on_first_combat_with_starter_deck() -> void:
	var run := new_run()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "on commence par un combat")
	check_eq(run.encounter_index, 0, "le premier")
	check_eq(run.deck.size(), 15, "deck de départ")
	check_eq(run.current_enemy().opponent_name, "Un enfant curieux", "premier visiteur")


func test_win_gives_candies_and_opens_event_choice() -> void:
	var run := new_run()
	finish_current(run, true, 2)
	check_eq(run.money, 2, "seulement les 2 points d'écart au-delà de 7")
	check_eq(run.stage, ZoneRun.Stage.EVENT_CHOICE, "choix d'événement")
	check_eq(run.event_choices.size(), 2, "2 événements proposés")


func test_defeat_replays_same_combat_without_penalty() -> void:
	var run := new_run()
	finish_current(run, true)
	skip_event(run)
	var money_before: int = run.money
	finish_current(run, false)
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "toujours en combat")
	check_eq(run.encounter_index, 1, "même combat")
	check_eq(run.money, money_before, "pas de perte de bonbons")
	check_eq(run.deck.size(), 15, "pas de perte de cartes")
	check_eq(run.defeats_on_current, 1, "défaite comptée")


func test_full_zone_ends_with_ermine_in_deck() -> void:
	var run := new_run()
	for i: int in run.zone.encounters.size():
		finish_current(run, true)
		check_eq(run.stage, ZoneRun.Stage.EVENT_CHOICE, "événement après le combat %d" % (i + 1))
		skip_event(run)
	check(run.is_boss_fight(), "puis le mini-boss")
	finish_current(run, false)
	check(run.is_boss_fight(), "défaite contre le boss : on le rejoue")
	finish_current(run, true)
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "zone terminée")
	check(run.deck.has(load(ERMINE) as CardData), "l'hermine rejoint le deck")
	check_eq(run.money, 0, "victoires juste à 7 d'écart : aucun bonbon")


# --- Défaite avec pénalités (zones 2 à 6) ---------------------------------------

## Une zone comme la zone 1, mais avec les pénalités de défaite des zones 2 à 6.
func new_hard_run(money: int) -> ZoneRun:
	var zone := (load(ZONE_1) as ZoneData).duplicate() as ZoneData
	zone.defeat_resets_zone = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var run := ZoneRun.new(zone, load(STARTER) as DeckData, rng)
	run.money = money
	return run


func test_zone_1_defeat_has_no_penalty() -> void:
	var run := new_run()
	run.money = 10
	finish_current(run, true)
	skip_event(run)
	finish_current(run, false)
	check_eq(run.encounter_index, 1, "zone 1 : on rejoue le même combat")
	check_eq(run.money, 10, "zone 1 : on garde son argent")


func test_defeat_sends_back_to_zone_start_and_halves_money() -> void:
	var run := new_hard_run(7)
	finish_current(run, true)
	skip_event(run)
	finish_current(run, true)
	skip_event(run)
	check_eq(run.encounter_index, 2, "troisième combat")
	finish_current(run, false)
	check_eq(run.encounter_index, 0, "retour au premier combat de la zone")
	check_eq(run.stage, ZoneRun.Stage.CARD_CREATION, "d'abord la création de carte")
	check_eq(run.money, 4, "7 → on perd 3 (50 % arrondi en bas)")
	check_eq(run.last_defeat_money_lost, 3, "perte retenue pour l'affichage")
	check_eq(run.zone_defeats, 1, "une défaite comptée")
	check(run.offered_events.is_empty(), "les événements garantis repartent de zéro")


func test_defeat_removes_only_cards_gained_in_the_zone() -> void:
	var run := new_hard_run(30)
	var start_size: int = run.deck.size()
	finish_current(run, true)
	var forced: Array[int] = [ZoneRun.EventType.SHOP]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.SHOP)
	var bought: CardData = run.shop_offer[0]
	run.buy_card(bought)
	run.buy_golden_trash()
	# La poubelle : une carte de départ jetée.
	var thrown: CardData = run.deck[0]
	run.remove_card(thrown)
	run.leave_event()
	finish_current(run, true)
	forced = [ZoneRun.EventType.UPGRADE]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.UPGRADE)
	run.upgrade(0, ZoneRun.UpgradeStat.ATTACK)  # une ancienne carte améliorée
	var upgraded: CardData = run.deck[0]
	run.leave_event()
	check_eq(run.deck.size(), start_size + 1, "+2 cartes gagnées, −1 jetée")
	finish_current(run, false)
	check(not run.deck.has(bought), "la carte achetée est partie")
	check(not run.deck.has(run.zone.golden_trash_card), "l'Ordure dorée est partie")
	check(run.deck.has(upgraded), "l'amélioration d'une ancienne carte est gardée")
	check_eq(run.deck.size(), start_size - 1, "la carte jetée reste jetée")
	check_eq(run.last_defeat_cards_lost.size(), 2, "2 cartes perdues")
	check(run.gained_this_zone.is_empty(), "plus rien de gagné dans la zone")


func test_upgraded_gained_card_still_leaves() -> void:
	var run := new_hard_run(30)
	finish_current(run, true)
	var forced: Array[int] = [ZoneRun.EventType.SHOP]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.SHOP)
	var bought: CardData = run.shop_offer[0]
	run.buy_card(bought)
	run.leave_event()
	finish_current(run, true)
	forced = [ZoneRun.EventType.UPGRADE]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.UPGRADE)
	var index: int = run.deck.find(bought)
	run.upgrade(index, ZoneRun.UpgradeStat.HEALTH)
	var upgraded: CardData = run.deck[index]
	run.leave_event()
	finish_current(run, false)
	check(not run.deck.has(upgraded), "une carte gagnée dans la zone part, même améliorée")


func test_four_upgrades_at_most_per_card() -> void:
	var run := new_hard_run(0)
	finish_current(run, true)
	var forced: Array[int] = [ZoneRun.EventType.UPGRADE]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.UPGRADE)
	for i: int in ZoneRun.MAX_UPGRADES:
		run.upgraded_this_visit = false
		check(run.upgrade(0, ZoneRun.UpgradeStat.ATTACK if i % 2 == 0 else ZoneRun.UpgradeStat.HEALTH), "amélioration n° %d" % (i + 1))
	run.upgraded_this_visit = false
	check(run.is_fully_upgraded(0) and not run.upgrade(0, ZoneRun.UpgradeStat.ATTACK), "la 5e est refusée")
	check(run.deck[0].attack_bonus == 2 and run.deck[0].health_bonus == 2, "attaque et vie comptent ensemble")
	check(run.upgrade(1, ZoneRun.UpgradeStat.HEALTH), "une autre carte, si")


func test_defeat_refills_deck_to_ten_with_starter_cards() -> void:
	var run := new_hard_run(0)
	var small: Array[CardData] = [run.starter_cards[0], run.starter_cards[1], run.starter_cards[2]]
	run.deck = small
	finish_current(run, false)
	check_eq(run.deck.size(), ZoneRun.DECK_MINIMUM, "deck complété jusqu'à 10")
	check_eq(run.last_defeat_cards_added.size(), 7, "7 cartes ajoutées")
	for card: CardData in run.last_defeat_cards_added:
		check(run.starter_cards.has(card), "%s vient du deck de départ" % card.display_name)
	check_eq(run.money, 0, "pas d'argent : rien à perdre")


func index_of(run: ZoneRun, id: StringName) -> int:
	for i: int in run.deck.size():
		if run.deck[i].id == id:
			return i
	return -1


func test_defeat_opens_card_creation() -> void:
	var run := new_hard_run(0)
	finish_current(run, false)
	check_eq(run.stage, ZoneRun.Stage.CARD_CREATION, "après la défaite : création de carte")
	var mage: int = index_of(run, &"little_mage")
	var knight: int = index_of(run, &"pan_knight")
	var crab: int = index_of(run, &"clumsy_archer")
	check(mage >= 0 and knight >= 0 and crab >= 0, "cartes de départ trouvées")
	run.creation_offers = [[mage], [knight], [crab]] as Array[Array]
	check(not run.can_create_card(mage, knight, crab, "   "), "nom vide refusé")
	check(not run.can_create_card(mage, knight, crab, "Un nom bien trop long pour une carte"), "nom trop long refusé")
	check(not run.can_create_card(-1, knight, crab, "Bob"), "il faut les 3 cartes")
	var size_before: int = run.deck.size()
	var card: CardData = run.create_card(mage, knight, crab, "  Bob  ")
	check(card != null, "carte créée")
	check_eq(card.display_name, "Bob", "nommée (espaces retirés)")
	check_eq(card.attack, run.deck[mage].attack, "ATK de la 1re carte")
	check_eq(card.health, run.deck[knight].health, "PV de la 2e")
	check_eq(card.sigils, run.deck[crab].sigils, "sigils de la 3e")
	var cost: int = maxi(run.deck[mage].sacrifice_cost, maxi(run.deck[knight].sacrifice_cost, run.deck[crab].sacrifice_cost))
	check_eq(card.sacrifice_cost, cost, "coût : le plus élevé des 3")
	check_eq(run.deck.size(), size_before + 1, "les 3 cartes sources restent")
	check(card.is_created, "marquée comme créée")
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "puis on rejoue la zone")
	check_eq(run.encounter_index, 0, "depuis le premier combat")


func test_created_card_uses_upgraded_stats_and_is_always_kept() -> void:
	var run := new_hard_run(0)
	finish_current(run, true)
	var forced: Array[int] = [ZoneRun.EventType.UPGRADE]
	run.event_choices = forced
	run.choose_event(ZoneRun.EventType.UPGRADE)
	var goblin: int = index_of(run, &"goblin")
	run.upgrade(goblin, ZoneRun.UpgradeStat.ATTACK)
	run.leave_event()
	finish_current(run, false)
	run.creation_offers = [[goblin], [goblin], [goblin]] as Array[Array]
	var card: CardData = run.create_card(goblin, goblin, goblin, "Gob")
	check_eq(card.attack, 2, "ATK améliorée prise en compte (1 + 1)")
	check(card.sigils.is_empty(), "pas de sigil si la carte source n'en a pas")
	finish_current(run, false)
	check(run.deck.has(card), "la carte créée est gardée après une nouvelle défaite")


func test_lights_are_off_after_a_hard_defeat() -> void:
	var run := new_hard_run(0)
	finish_current(run, true)
	skip_event(run)
	check_eq(run.combats_won(), 1, "une lumière allumée")
	finish_current(run, false)
	check_eq(run.combats_won(), 0, "après la défaite, toutes les lumières sont éteintes")


## Défaite dans une zone dure, puis création d'une carte avec les 3 premières cartes.
func lose_and_create(run: ZoneRun) -> void:
	finish_current(run, false)
	run.create_card(run.creation_offers[0][0], run.creation_offers[1][0], run.creation_offers[2][0], "Truc")


func test_shortcut_offered_from_the_third_defeat() -> void:
	var run := new_hard_run(0)
	lose_and_create(run)
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "1re défaite : pas de raccourci")
	lose_and_create(run)
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "2e défaite : pas de raccourci")
	lose_and_create(run)
	check_eq(run.stage, ZoneRun.Stage.SHORTCUT_OFFER, "3e défaite : l'hermine propose le raccourci")
	check(run.refuse_shortcut(), "on peut refuser")
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "refusé : on recommence la zone")
	check_eq(run.encounter_index, 0, "au premier combat")
	lose_and_create(run)
	check_eq(run.stage, ZoneRun.Stage.SHORTCUT_OFFER, "reproposé à la défaite suivante")


func test_shortcut_goes_chest_then_altar_then_boss() -> void:
	var run := new_hard_run(0)
	for i: int in 3:
		lose_and_create(run)
	check(run.accept_shortcut(), "raccourci accepté")
	check_eq(run.stage, ZoneRun.Stage.CHEST, "d'abord un coffre")
	var card: CardData = run.chest_offer[0]
	run.take_chest_card(card)
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.ALTAR, "puis un autel")
	check(not run.grafted_this_visit, "une greffe possible à l'autel")
	run.leave_event()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "puis un combat")
	check(run.is_boss_fight(), "directement contre le mini-boss")
	check(not run.on_shortcut, "le raccourci est fini")
	check(run.gained_this_zone.has(card), "la carte du coffre est gagnée dans la zone")
	finish_current(run, true)
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "boss battu : zone terminée")


func test_creation_offers_three_random_cards_per_choice() -> void:
	var run := new_hard_run(0)
	finish_current(run, false)
	check_eq(run.creation_offers.size(), 3, "trois choix")
	for role: int in 3:
		var offer: Array = run.creation_offers[role]
		check_eq(offer.size(), 3, "3 cartes proposées")
		var seen: Array[CardData] = []
		for index: int in offer:
			check(not seen.has(run.deck[index]), "jamais deux fois la même carte")
			seen.append(run.deck[index])
			check(role != 2 or not run.deck[index].sigils.is_empty(), "pour les sigils : des cartes qui en ont")
	var not_offered: int = -1
	for i: int in run.deck.size():
		if not run.creation_offers[0].has(i):
			not_offered = i
	check(not run.can_create_card(not_offered, run.creation_offers[1][0], run.creation_offers[2][0], "Bob"), "une carte non proposée est refusée")


func test_ermine_sacrificed_in_combat_comes_back() -> void:
	var run := new_run()
	var ermine := load(ERMINE) as CardData
	run.deck.append(ermine)
	var combat: Combat = run.create_combat(load("res://data/cards/trash.tres") as CardData)
	combat.start()
	combat.board.place_card(Board.Side.PLAYER, 0, CardInstance.new(ermine))
	check(combat.can_sacrifice_at(0), "sacrifiable en combat")
	check_eq(combat.sacrificable_count(), 1, "elle compte pour payer un coût")
	combat.draw_turn()
	var costly := CardData.new()
	costly.sacrifice_cost = 1
	var card := CardInstance.new(costly)
	combat.player_cards.hand.append(card)
	check(combat.play_card(card, 0, [0] as Array[int]), "elle paie un sacrifice")
	check_eq(run.create_combat(load("res://data/cards/trash.tres") as CardData)._player_deck.cards.count(ermine), 1, "toujours là au combat suivant")
	run.money = 10
	run.stage = ZoneRun.Stage.SHOP
	check(not run.can_remove_card(ermine), "pas de poubelle")
	check(not run.can_sacrifice_at_altar(run.deck.size() - 1), "pas d'autel")
