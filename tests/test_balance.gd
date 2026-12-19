extends TestCase
## Balance : victoire et défaite à ±7, argent gagné (GAME_DESIGN.md, section 2).


func test_starts_even_with_no_winner() -> void:
	var balance := Balance.new()
	check_eq(balance.value, 0, "la balance démarre à 0")
	check_eq(balance.check_outcome(), Balance.Outcome.NONE, "personne n'a gagné au départ")


func test_player_damage_tips_toward_player() -> void:
	var balance := Balance.new()
	balance.add_player_damage(3)
	balance.add_enemy_damage(1)
	check_eq(balance.value, 2, "3 du joueur - 1 de l'ennemi")


func test_player_wins_at_plus_seven() -> void:
	var balance := Balance.new()
	balance.add_player_damage(6)
	check_eq(balance.check_outcome(), Balance.Outcome.NONE, "+6 ne suffit pas")
	balance.add_player_damage(1)
	check_eq(balance.check_outcome(), Balance.Outcome.PLAYER_WON, "+7 : le joueur gagne")


func test_enemy_wins_at_minus_seven() -> void:
	var balance := Balance.new()
	balance.add_enemy_damage(6)
	check_eq(balance.check_outcome(), Balance.Outcome.NONE, "-6 ne suffit pas")
	balance.add_enemy_damage(1)
	check_eq(balance.check_outcome(), Balance.Outcome.ENEMY_WON, "-7 : l'ennemi gagne")


func test_money_is_gap_minus_seven() -> void:
	var balance := Balance.new()
	balance.add_player_damage(13)
	check_eq(balance.money_earned(), 6, "exemple du document : écart 13 → 6 bonbons")


func test_money_is_zero_at_exactly_seven() -> void:
	var balance := Balance.new()
	balance.add_player_damage(7)
	check_eq(balance.money_earned(), 0, "écart 7 → 0 bonbon")


func test_no_money_without_victory() -> void:
	var balance := Balance.new()
	balance.add_player_damage(5)
	check_eq(balance.money_earned(), 0, "pas de victoire, pas d'argent")
	balance.add_enemy_damage(15)
	check_eq(balance.money_earned(), 0, "défaite, pas d'argent")


func test_changed_signal_is_emitted() -> void:
	var balance := Balance.new()
	var received: Array[int] = []
	balance.changed.connect(func(new_value: int) -> void: received.append(new_value))
	balance.add_player_damage(2)
	balance.add_enemy_damage(5)
	balance.add_player_damage(0)
	check_eq(received, [2, -3] as Array[int], "un signal par changement réel")
