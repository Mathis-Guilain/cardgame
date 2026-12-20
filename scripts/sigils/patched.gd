extends Sigil
## Rapiécée : à sa mort, la carte se recoud. Elle revient dans son couloir au
## début du tour suivant avec 1 PV, si le couloir est libre. Une seule fois par combat.
## (Le retour lui-même est fait par Board.revive_pending, appelé par Combat.)

## Vrai une fois que la carte s'est recousue.
var _used: bool = false


func on_death(board: Board, card: CardInstance, side: int, lane: int) -> void:
	if _used:
		return
	_used = true
	board.schedule_revival(side, lane, card)
