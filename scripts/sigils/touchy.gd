extends Sigil
## Susceptible : chaque fois qu'une attaque la touche et qu'elle survit, la carte
## gagne +1 d'attaque jusqu'à la fin du combat.


func on_hit_by_attack(board: Board, card: CardInstance, side: int, lane: int,
		_attacker: CardInstance, _attacker_lane: int, _damage: int) -> void:
	if not card.is_dead():
		board.raise_attack(side, lane, 1)
