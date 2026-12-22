extends Sigil
## Attrapeur : quand c'est son tour d'agir, la carte disparaît et attrape celle d'en face,
## qui passe dans son camp jusqu'à la fin du combat. Pas pendant sa première phase
## d'attaque : l'adversaire a un tour pour s'en débarrasser. Rien à attraper : elle attend.

## Nombre de phases d'attaque de son camp vécues depuis la pose.
var _phases_seen: int = 0


func on_attack_phase_start(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	_phases_seen += 1


func on_activate(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	if _phases_seen >= 2:
		board.capture_card(side, lane)
