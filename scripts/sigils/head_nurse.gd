extends Sigil
## Infirmier en chef (nom provisoire) : quand c'est son tour d'agir, soigne 1 PV
## à toutes les autres cartes alliées, sans dépasser leurs PV de départ.

const HEAL_AMOUNT: int = 1


func on_activate(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	for other: int in Board.LANE_COUNT:
		if other != lane:
			board.heal_card(side, other, HEAL_AMOUNT, lane)
