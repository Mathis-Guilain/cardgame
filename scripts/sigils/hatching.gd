extends Sigil
## Éclosion : après avoir survécu à deux attaques du camp d'en face, la carte éclôt au début
## du tour suivant. Une carte neuve (SigilData.called_card : le Poussin) prend sa place.

const TURNS: int = 2

var _survived: int = 0


func on_survived_attacks(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	_survived += 1


func on_new_turn(board: Board, card: CardInstance, side: int, lane: int) -> void:
	if _survived < TURNS:
		return
	board.hatch_card(side, lane, _strange_version() if card.data.is_strange else data.called_card)


## Un œuf corrompu donne un poussin qui fait peur, mais pas plus fort.
func _strange_version() -> CardData:
	var strange: CardData = StrangeCards.corrupt(data.called_card)
	strange.attack = data.called_card.attack
	strange.health = data.called_card.health
	return strange
