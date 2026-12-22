extends Sigil
## Rancunier : quand une attaque le touche et qu'il survit, il renvoie tous les dégâts
## de cette attaque à l'attaquant. S'il meurt du coup, il ne renvoie rien.
## Le renvoi n'est pas une attaque : il ne déclenche pas de nouveau renvoi.


func on_hit_by_attack(board: Board, card: CardInstance, side: int, lane: int,
		_attacker: CardInstance, attacker_lane: int, damage: int) -> void:
	if not card.is_dead():
		board.strike_back(side, lane, card, attacker_lane, damage)
