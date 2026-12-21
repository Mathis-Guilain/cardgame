extends Sigil
## Fêtard : gagne +1 d'attaque, jusqu'à la fin du combat, chaque fois qu'une autre
## carte est invoquée dans son camp.


func on_ally_summoned(board: Board, _card: CardInstance, side: int, lane: int, _summoned: CardInstance) -> void:
	board.raise_attack(side, lane, 1)
