extends Sigil
## Infirmier : quand c'est son tour d'agir (ordre gauche → droite), soigne 1 PV
## à ses deux voisines directes, sans dépasser leurs PV de départ.

const HEAL_AMOUNT: int = 1


func on_activate(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	board.heal_card(side, lane - 1, HEAL_AMOUNT, lane)
	board.heal_card(side, lane + 1, HEAL_AMOUNT, lane)
