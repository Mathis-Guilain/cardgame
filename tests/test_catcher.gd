extends TestCase
## Sigil Attrapeur (8e partie) : la carte disparaît et attrape celle d'en face, qui se bat
## dans son camp jusqu'à la fin du combat.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const CLAW: CardData = preload("res://data/cards/plush_claw.tres")


func make_card(attack: int, health: int, sigil_ids: Array[String] = []) -> CardInstance:
	var data := CardData.new()
	data.display_name = "Test"
	data.attack = attack
	data.health = health
	for id: String in sigil_ids:
		data.sigils.append(load("res://data/sigils/%s.tres" % id) as SigilData)
	return CardInstance.new(data)


func test_claw_card() -> void:
	check(CLAW.attack == 0 and CLAW.health == 2 and CLAW.sacrifice_cost == 1 and CLAW.has_sigil(&"catcher"), "0/2, coût 1, Attrapeur")
	check(SigilRegistry.has_behavior(&"catcher"), "le sigil a son script")
	check((load("res://data/zones/zone_4.tres") as ZoneData).merchant_cards.has(CLAW), "vendue dans la chambre froide")


func test_it_waits_one_turn_then_takes_the_card() -> void:
	var board := Board.new()
	var claw := CardInstance.new(CLAW)
	var foe := make_card(3, 5)
	board.place_card(E, 1, foe)
	board.place_card(P, 1, claw)
	var caught: Array = []
	board.card_captured.connect(func(side: int, lane: int, catcher: CardInstance, target: CardInstance) -> void:
		caught.append([side, lane, catcher, target]))
	board.resolve_attacks(P)
	check(board.get_card(P, 1) == claw and board.get_card(E, 1) == foe, "premier tour : rien, l'adversaire peut réagir")
	foe.take_damage(2)
	board.resolve_attacks(P)
	check_eq(caught, [[P, 1, claw, foe]], "l'affichage est prévenu")
	check(board.get_card(P, 1) == foe and board.is_lane_free(E, 1), "la carte d'en face a changé de camp")
	check_eq(foe.health, 3, "avec ses PV du moment")
	check_eq(board.balance.value, 0, "elle n'attaque pas le tour où elle est attrapée")
	board.resolve_attacks(P)
	check_eq(board.balance.player_points, 3, "ensuite, elle se bat pour nous")


func test_what_cannot_be_caught() -> void:
	var board := Board.new()
	var claw := CardInstance.new(CLAW)
	board.place_card(P, 0, claw)
	for turn: int in 3:
		board.resolve_attacks(P)
	check(board.get_card(P, 0) == claw, "personne en face : elle attend")
	board.place_card(E, 0, CardInstance.new(load("res://data/cards/toolbox.tres") as CardData))
	board.resolve_attacks(P)
	check(board.get_card(P, 0) == claw, "pas un obstacle")
	board.remove_card(E, 0)
	board.place_card(E, 0, CardInstance.new(load("res://data/cards/lost_child.tres") as CardData))
	board.resolve_attacks(P)
	check(board.get_card(P, 0) == claw, "pas la carte de l'enfant")
	board.remove_card(E, 0)
	var hider := make_card(1, 1, ["hidden"])
	board.place_card(E, 0, hider)
	board.resolve_attacks(P)
	check(hider.hidden and board.get_card(P, 0) == claw, "pas une carte planquée")


func test_frozen_claw_waits() -> void:
	var board := Board.new()
	var claw := CardInstance.new(CLAW)
	var foe := make_card(1, 9)
	board.place_card(P, 2, claw)
	board.place_card(E, 2, foe)
	board.resolve_attacks(P)
	board.freeze_card(P, 2)
	board.resolve_attacks(P)
	check(board.get_card(E, 2) == foe, "gelée : elle n'attrape rien")
	board.resolve_attacks(P)
	check(board.get_card(P, 2) == foe, "dégelée : elle attrape")


func test_enemies_can_catch_too_and_nothing_leaves_the_deck() -> void:
	var deck := DeckData.new()
	for i: int in 6:
		deck.cards.append(load("res://data/cards/goblin.tres") as CardData)
	var combat := Combat.new(deck, load("res://data/cards/trash.tres") as CardData)
	combat.start()
	var mine := make_card(2, 2)
	combat.board.place_card(P, 3, mine)
	combat.board.place_card(E, 3, CardInstance.new(CLAW))
	combat.board.resolve_attacks(E)
	combat.board.resolve_attacks(E)
	check(combat.board.get_card(E, 3) == mine and combat.board.is_lane_free(P, 3), "l'ennemi l'a prise")
	combat.board.destroy_card(E, 3)
	check(not combat.player_cards.discard_pile.has(mine), "elle ne va pas dans la défausse")
	check_eq(deck.cards.size(), 6, "le deck n'a pas changé")
	# Une carte attrapée par le joueur disparaît à sa mort.
	var foe := make_card(1, 1)
	combat.board.place_card(E, 0, foe)
	combat.board.place_card(P, 0, CardInstance.new(CLAW))
	combat.board.resolve_attacks(P)
	combat.board.resolve_attacks(P)
	combat.board.destroy_card(P, 0)
	check(not combat.player_cards.discard_pile.has(foe), "la carte ennemie ne rejoint pas la défausse")


func test_every_opponent_says_goodbye() -> void:
	var zone: ZoneData = load("res://data/zones/zone_1.tres") as ZoneData
	while zone != null:
		for plan: EnemyPlan in zone.encounters + [zone.boss]:
			if plan.look != &"old_man" or zone.outdoor:
				check(not plan.beaten_lines.is_empty(), "%s dit quelque chose quand on le bat" % plan.opponent_name)
			if zone.defeat_resets_zone:
				check(not plan.winning_lines.is_empty(), "%s dit quelque chose quand il gagne" % plan.opponent_name)
		zone = zone.next_zone
