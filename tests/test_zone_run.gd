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


func test_zone_1_data() -> void:
	var zone := load(ZONE_1) as ZoneData
	check_eq(zone.encounters.size(), 2, "2 combats avant le vieux monsieur")
	check(zone.boss != null and zone.boss.opponent_name == "Le vieux monsieur", "mini-boss : le vieux monsieur")
	check_eq(zone.merchant_cards.size(), 6, "6 cartes chez le marchand")
	check_eq(zone.win_bonus, 3, "+3 bonbons par victoire")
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
	check(not ermine.can_be_sacrificed, "jamais sacrifiable")


func test_run_starts_on_first_combat_with_starter_deck() -> void:
	var run := new_run()
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "on commence par un combat")
	check_eq(run.encounter_index, 0, "le premier")
	check_eq(run.deck.size(), 15, "deck de départ")
	check_eq(run.current_enemy().opponent_name, "Un enfant curieux", "premier visiteur")


func test_win_gives_candies_and_opens_merchant() -> void:
	var run := new_run()
	finish_current(run, true, 2)
	check_eq(run.money, 3 + 2, "3 fixes + 2 d'écart au-delà de 7")
	check_eq(run.stage, ZoneRun.Stage.MERCHANT, "le marchand arrive")
	check_eq(run.merchant_offer.size(), 3, "il propose 3 cartes")


func test_defeat_replays_same_combat_without_penalty() -> void:
	var run := new_run()
	finish_current(run, true)
	run.leave_merchant()
	var money_before: int = run.money
	finish_current(run, false)
	check_eq(run.stage, ZoneRun.Stage.COMBAT, "toujours en combat")
	check_eq(run.encounter_index, 1, "même combat")
	check_eq(run.money, money_before, "pas de perte de bonbons")
	check_eq(run.deck.size(), 15, "pas de perte de cartes")
	check_eq(run.defeats_on_current, 1, "défaite comptée")


func test_trade_gives_card_and_costs_candies() -> void:
	var run := new_run()
	run.money = 10
	finish_current(run, true)
	var wanted: CardData = run.merchant_offer[0]
	var given: CardData = run.deck[0]
	var money_before: int = run.money
	check(run.trade(given, wanted), "échange accepté")
	check(run.deck.has(wanted), "la carte reçue est dans le deck")
	check_eq(run.deck.size(), 15, "une carte donnée, une reçue")
	check_eq(run.money, money_before - wanted.price, "le prix est payé")
	var other: CardData = run.merchant_offer[0]
	check(not run.trade(run.deck[0], other), "un seul échange par visite")


func test_trade_refused_without_enough_candies() -> void:
	var run := new_run()
	finish_current(run, true)
	run.money = 0
	check(not run.trade(run.deck[0], run.merchant_offer[0]), "pas assez de bonbons")
	check_eq(run.deck.size(), 15, "rien n'a changé")


func test_ermine_cannot_be_traded() -> void:
	var run := new_run()
	var ermine := load(ERMINE) as CardData
	run.deck.append(ermine)
	run.money = 10
	finish_current(run, true)
	check(not run.trade(ermine, run.merchant_offer[0]), "l'hermine ne s'échange pas")


func test_full_zone_ends_with_ermine_in_deck() -> void:
	var run := new_run()
	for i: int in run.zone.encounters.size():
		finish_current(run, true)
		check_eq(run.stage, ZoneRun.Stage.MERCHANT, "marchand après le combat %d" % (i + 1))
		run.leave_merchant()
	check(run.is_boss_fight(), "puis le mini-boss")
	finish_current(run, false)
	check(run.is_boss_fight(), "défaite contre le boss : on le rejoue")
	finish_current(run, true)
	check_eq(run.stage, ZoneRun.Stage.ZONE_DONE, "zone terminée")
	check(run.deck.has(load(ERMINE) as CardData), "l'hermine rejoint le deck")
	check_eq(run.money, 3 * 3, "3 victoires × 3 bonbons")


# --- L'hermine en combat ------------------------------------------------------

func ermine_combat(extra: CardData = null) -> Combat:
	var deck := DeckData.new()
	deck.cards = [load(ERMINE) as CardData]
	if extra != null:
		deck.cards.append(extra)
	var combat := Combat.new(deck, load(TRASH) as CardData)
	combat.start()
	combat.draw_turn()
	return combat


func test_ermine_cannot_pay_a_sacrifice_cost() -> void:
	var mage: CardData = load("res://data/cards/little_mage.tres")
	var combat := ermine_combat(mage)
	var ermine_card: CardInstance = null
	var mage_card: CardInstance = null
	for card: CardInstance in combat.player_cards.hand:
		if card.data.id == &"ermine":
			ermine_card = card
		elif card.data.id == &"little_mage":
			mage_card = card
	combat.play_card(ermine_card, 0)
	check_eq(combat.sacrificable_count(), 0, "l'hermine ne compte pas comme sacrifice")
	check(not combat.play_card(mage_card, 1, [0]), "on ne peut pas la sacrifier")
	check(combat.board.get_card(P, 0) == ermine_card, "elle reste sur le terrain")


func test_ermine_cannot_be_sacrificed_to_discard_hand() -> void:
	var combat := ermine_combat()
	var ermine_card: CardInstance = null
	for card: CardInstance in combat.player_cards.hand:
		if card.data.id == &"ermine":
			ermine_card = card
	combat.play_card(ermine_card, 0)
	combat.end_turn()
	combat.draw_turn()
	check(not combat.discard_hand_for_sacrifice(0), "défausse de la main refusée")
	check(combat.board.get_card(P, 0) == ermine_card, "elle reste sur le terrain")
