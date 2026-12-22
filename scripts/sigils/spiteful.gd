extends Sigil
## Rancunier : quand une attaque le touche, renvoie tous les dégâts de cette
## attaque à l'attaquant, même s'il meurt du coup.
## Le renvoi n'est pas une attaque : il ne déclenche pas de nouveau renvoi.


func on_hit_by_attack(board: Board, card: CardInstance, side: int, lane: int,
		_attacker: CardInstance, attacker_lane: int, damage: int) -> void:
	board.strike_back(side, lane, card, attacker_lane, damage)
