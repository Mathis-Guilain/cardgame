extends TestCase
## Plateau : pose, attaques, dégâts en trop, ordre de gauche à droite.

const P: int = Board.Side.PLAYER
const E: int = Board.Side.ENEMY


## Crée une carte de test sans passer par un fichier .tres.
func make_card(attack: int, health: int, card_name: String = "Test") -> CardInstance:
	var data := CardData.new()
	data.display_name = card_name
	data.attack = attack
	data.health = health
	return CardInstance.new(data)


func test_board_has_four_empty_lanes_per_side() -> void:
	var board := Board.new()
	check_eq(Board.LANE_COUNT, 4, "4 couloirs")
	for lane: int in Board.LANE_COUNT:
		check(board.is_lane_free(P, lane), "couloir joueur %d libre" % lane)
		check(board.is_lane_free(E, lane), "couloir ennemi %d libre" % lane)


func test_place_card_on_free_lane() -> void:
	var board := Board.new()
	var card := make_card(1, 1)
	check(board.place_card(P, 2, card), "la pose doit réussir")
	check(board.get_card(P, 2) == card, "la carte est dans le couloir 2")
	check(board.is_lane_free(E, 2), "le côté ennemi reste libre")


func test_cannot_place_on_occupied_lane() -> void:
	var board := Board.new()
	var first := make_card(1, 1, "Premier")
	var second := make_card(1, 1, "Second")
	board.place_card(P, 0, first)
	check(not board.place_card(P, 0, second), "couloir occupé : la pose doit échouer")
	check(board.get_card(P, 0) == first, "la première carte reste en place")


func test_cannot_place_outside_lanes() -> void:
	var board := Board.new()
	check(not board.place_card(P, -1, make_card(1, 1)), "couloir -1 invalide")
	check(not board.place_card(P, 4, make_card(1, 1)), "couloir 4 invalide")


func test_remove_card_frees_lane() -> void:
	var board := Board.new()
	var card := make_card(1, 1)
	board.place_card(P, 1, card)
	check(board.remove_card(P, 1) == card, "remove_card renvoie la carte")
	check(board.is_lane_free(P, 1), "le couloir est libéré")
	check(board.remove_card(P, 1) == null, "retirer d'un couloir vide renvoie null")


func test_attack_on_empty_lane_goes_to_balance() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(2, 1))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 2, "2 dégâts directs pour le joueur")


func test_enemy_attack_on_empty_lane_tips_balance_to_enemy() -> void:
	var board := Board.new()
	board.place_card(E, 3, make_card(3, 1))
	board.resolve_attacks(E)
	check_eq(board.balance.value, -3, "3 dégâts directs pour l'ennemi")


func test_attack_damages_opposing_card_without_touching_balance() -> void:
	var board := Board.new()
	var target := make_card(0, 3)
	board.place_card(P, 1, make_card(1, 1))
	board.place_card(E, 1, target)
	board.resolve_attacks(P)
	check_eq(target.health, 2, "la carte en face perd 1 PV")
	check(board.get_card(E, 1) == target, "elle survit et reste en place")
	check_eq(board.balance.value, 0, "rien dans la balance")


func test_killing_blow_sends_overflow_to_balance() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(5, 1))
	board.place_card(E, 0, make_card(0, 2))
	board.resolve_attacks(P)
	check(board.is_lane_free(E, 0), "la carte tuée quitte le plateau")
	check_eq(board.balance.value, 3, "5 dégâts - 2 PV = 3 en trop dans la balance")


func test_exact_kill_sends_nothing_to_balance() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(2, 1))
	board.place_card(E, 0, make_card(0, 2))
	board.resolve_attacks(P)
	check(board.is_lane_free(E, 0), "la carte meurt")
	check_eq(board.balance.value, 0, "pas de dégâts en trop")


func test_zero_attack_card_does_nothing() -> void:
	var board := Board.new()
	board.place_card(P, 0, make_card(0, 3))
	board.resolve_attacks(P)
	check_eq(board.balance.value, 0, "une carte à 0 d'attaque ne fait rien")


func test_only_the_attacking_side_attacks() -> void:
	var board := Board.new()
	var player_card := make_card(0, 2)
	board.place_card(P, 0, player_card)
	board.place_card(E, 0, make_card(1, 1))
	board.resolve_attacks(P)
	check_eq(player_card.health, 2, "l'ennemi ne riposte pas pendant l'attaque du joueur")


func test_attacks_go_left_to_right() -> void:
	var board := Board.new()
	var order: Array[int] = []
	board.card_attacked.connect(
		func(_side: int, lane: int, _a: CardInstance, _t: CardInstance, _d: int) -> void: order.append(lane))
	board.direct_damage.connect(
		func(_side: int, lane: int, _amount: int) -> void: order.append(lane))
	board.place_card(P, 3, make_card(1, 1))
	board.place_card(P, 0, make_card(1, 1))
	board.place_card(P, 2, make_card(1, 1))
	board.place_card(E, 2, make_card(0, 5))
	board.resolve_attacks(P)
	check_eq(order, [0, 2, 3] as Array[int], "ordre des attaques : couloirs 0, 2, 3")


func test_card_died_signal_reports_dead_card() -> void:
	var board := Board.new()
	var victim := make_card(0, 1)
	var dead: Array[CardInstance] = []
	board.card_died.connect(
		func(_side: int, _lane: int, card: CardInstance) -> void: dead.append(card))
	board.place_card(P, 0, make_card(1, 1))
	board.place_card(E, 0, victim)
	board.resolve_attacks(P)
	check_eq(dead.size(), 1, "une carte morte signalée")
	check(dead.size() == 1 and dead[0] == victim, "c'est la bonne carte")


func test_card_instance_does_not_modify_card_data() -> void:
	var data: CardData = load("res://data/cards/pan_knight.tres") as CardData
	var instance := CardInstance.new(data)
	instance.take_damage(2)
	check_eq(instance.health, 1, "l'instance perd 2 PV")
	check_eq(data.health, 3, "le modèle .tres garde ses 3 PV")


func test_full_exchange_reaches_victory() -> void:
	# Petit scénario : deux Petits mages (2/1) tapent 2 tours dans des couloirs vides.
	var board := Board.new()
	var mage: CardData = load("res://data/cards/little_mage.tres") as CardData
	board.place_card(P, 0, CardInstance.new(mage))
	board.place_card(P, 1, CardInstance.new(mage))
	board.resolve_attacks(P)
	check_eq(board.balance.check_outcome(), Balance.Outcome.NONE, "+4 après le 1er tour")
	board.resolve_attacks(P)
	check_eq(board.balance.check_outcome(), Balance.Outcome.PLAYER_WON, "+8 après le 2e tour : victoire")
	check_eq(board.balance.money_earned(), 1, "écart 8 → 1 bonbon")


func test_target_lane_tells_where_the_attack_lands() -> void:
	var board := Board.new()
	var seen: Array[int] = []
	board.card_attacked.connect(func(_s: int, _l: int, _a: CardInstance, _t: CardInstance, _d: int) -> void: seen.append(board.target_lane))
	board.place_card(Board.Side.PLAYER, 0, CardInstance.new(load("res://data/cards/goblin.tres") as CardData))
	var hidden := CardInstance.new(load("res://data/cards/thief.tres") as CardData)
	board.place_card(Board.Side.ENEMY, 0, hidden)
	board.place_card(Board.Side.ENEMY, 2, CardInstance.new(load("res://data/cards/pan_knight.tres") as CardData))
	hidden.hidden = true
	board._strike(Board.Side.PLAYER, 0, board.get_card(Board.Side.PLAYER, 0), 0, 1)
	check_eq(seen, [2] as Array[int], "le Bouclier humain prend le coup dans son couloir")
