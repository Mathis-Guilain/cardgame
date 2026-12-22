extends TestCase
## Zone 3 et sigil Attaque double : attaque des diagonales, contre-attaque visible du
## Rancunier, terre fertile, plante géante, cartes refusées qui reviennent corrompues.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY
const TRASH_CARD: String = "res://data/cards/trash.tres"


func make_card(attack: int, health: int, sigil_ids: Array[String] = []) -> CardInstance:
	return CardInstance.new(make_data(attack, health, sigil_ids))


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
	return Combat.new(deck, load(TRASH_CARD) as CardData, rng, plan)


# --- Attaque double -------------------------------------------------------------

func test_double_strike_hits_both_diagonals_and_not_the_front() -> void:
	var board := Board.new()
	board.place_card(P, 1, make_card(2, 3, ["double_strike"]))
	var left := make_card(0, 5)
	var front := make_card(0, 5)
	var right := make_card(0, 5)
	board.place_card(E, 0, left)
	board.place_card(E, 1, front)
	board.place_card(E, 2, right)
	board.resolve_attacks(P)
	check_eq(left.health, 3, "la diagonale gauche prend 2")
	check_eq(front.health, 5, "la carte d'en face ne prend rien")
	check_eq(right.health, 3, "la diagonale droite prend 2")


func test_double_strike_empty_diagonals_go_to_the_balance() -> void:
	var board := Board.new()
	board.place_card(P, 1, make_card(2, 3, ["double_strike"]))
	board.place_card(E, 2, make_card(0, 1))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 3, "2 dans le vide à gauche + 1 en trop à droite")


func test_double_strike_on_the_edge_attacks_once() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(2, 3, ["double_strike"]))
	board.place_card(P, 3, make_card(1, 3, ["double_strike"]))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 3, "une seule diagonale au bord : 2 + 1")


func test_double_strike_stops_if_the_first_target_kills_it() -> void:
	var board := Board.new()
	board.place_card(P, 1, make_card(2, 2, ["double_strike"]))
	board.place_card(E, 0, make_card(0, 9, ["spiteful"]))
	board.resolve_attacks(P)
	check(board.is_lane_free(P, 1), "elle meurt du renvoi")
	check_eq(board.balance.value, 0, "et ne donne pas son deuxième coup")


func test_double_strike_with_ghost_hits_the_balance_twice() -> void:
	var board := Board.new()
	board.place_card(P, 1, make_card(2, 2, ["double_strike", "ghost"]))
	board.place_card(E, 0, make_card(0, 9))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 4, "les deux attaques traversent")


func test_double_strike_shows_where_it_aims() -> void:
	var board := Board.new()
	var aims: Array[int] = []
	board.direct_damage.connect(func(_side: int, _lane: int, _amount: int) -> void: aims.append(board.target_lane))
	board.place_card(P, 1, make_card(1, 2, ["double_strike"]))
	board.resolve_attacks(P)
	check_eq(aims, [0, 2] as Array[int], "l'affichage sait vers quel couloir part chaque coup")


# --- Rancunier ------------------------------------------------------------------

func test_spiteful_announces_its_counter_attack() -> void:
	var board := Board.new()
	var seen: Array = []
	board.struck_back.connect(func(side: int, lane: int, _card: CardInstance, attacker: CardInstance, amount: int) -> void:
		seen.append([side, lane, attacker.health, amount]))
	board.place_card(P, 2, make_card(0, 5, ["spiteful"]))
	board.place_card(E, 2, make_card(3, 4))
	board.resolve_attacks(E)
	check_eq(seen, [[P, 2, 4, 3]], "un signal, juste avant que l'attaquant encaisse")


# --- Terre fertile --------------------------------------------------------------

func test_fertile_lanes_are_two_per_side() -> void:
	var combat := make_combat(EnemyPlan.new())
	combat.fertile_cells = 2
	combat.start()
	for side: int in [P, E]:
		var lanes: Array[int] = combat.fertile_lanes[side]
		check_eq(lanes.size(), 2, "2 cases fertiles")
		check(lanes[0] != lanes[1], "deux cases différentes")


func test_cards_grow_one_health_per_turn_up_to_three() -> void:
	var plan := EnemyPlan.new()
	for lane: int in 4:
		plan.add(0, lane, make_data(0, 2))
	var combat := make_combat(plan)
	combat.fertile_cells = 2
	combat.start()
	var lane: int = combat.fertile_lanes[E][0]
	var dry: int = range(4).filter(func(l: int) -> bool: return not combat.is_fertile(E, l))[0]
	check_eq(combat.board.get_card(E, lane).health, 2, "rien au tour 1")
	for expected: int in [3, 4, 5, 5]:
		combat.draw_turn()
		combat.end_turn()
		check_eq(combat.board.get_card(E, lane).health, expected, "+1 PV par tour, au plus +3")
	check_eq(combat.board.get_card(E, dry).health, 2, "une case normale ne fait rien pousser")


func test_growth_is_lost_when_the_card_goes_to_the_discard() -> void:
	var card := make_card(1, 2)
	card.grow(1, 3)
	check_eq(card.max_health, 3, "les PV maximum montent aussi (un Infirmier peut les rendre)")
	card.take_damage(3)
	card.restore()
	check_eq(card.health, 2, "de retour dans la pioche : ses PV de départ")


func test_obstacles_do_not_grow() -> void:
	var board := Board.new()
	var toolbox := CardInstance.new(load("res://data/cards/toolbox.tres") as CardData)
	board.place_card(E, 0, toolbox)
	board.grow_card(E, 0, 1, 3)
	check_eq(toolbox.health, 3, "rien ne pousse sur une boîte à outils")


func test_giant_plant_makes_everything_fertile_and_grows_faster() -> void:
	var plan := EnemyPlan.new().add(0, 0, make_data(0, 1))
	plan.boss_growth = 2
	plan.growth_cap = 6
	var combat := make_combat(plan)
	combat.fertile_cells = 2
	combat.start()
	check_eq((combat.fertile_lanes[P] as Array).size(), 4, "toutes mes cases sont fertiles")
	var mine := make_card(0, 1)
	combat.board.place_card(P, 3, mine)
	for turn: int in 4:
		combat.draw_turn()
		combat.end_turn()
	check_eq(combat.board.get_card(E, 0).health, 7, "chez elle : +2 par tour, au plus +6")
	check_eq(mine.health, 4, "chez moi : +1 par tour, au plus +3")


# --- Cartes refusées ------------------------------------------------------------

func test_cards_left_behind_come_back_corrupted() -> void:
	var plan := EnemyPlan.new()
	for lane: int in 3:
		plan.add(0, lane, make_data(1, 1))
		plan.placements[lane].left_behind = true
	var combat := make_combat(plan)
	combat.left_behind = [make_data(2, 2), make_data(3, 3)] as Array[CardData]
	combat.start()
	var attacks: Array = combat.board.cards_of(E).map(func(c: CardInstance) -> int: return c.attack)
	check_eq(attacks, [3, 4, 3], "les 2 cartes refusées, à tour de rôle, avec +1 ATK")
	check(combat.board.get_card(E, 0).data.is_strange, "en version corrompue")
