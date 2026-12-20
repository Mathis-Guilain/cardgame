extends Sigil
## Lent : posée au tour N, la carte attaque pour la première fois au tour N+1.
## Concrètement : elle n'attaque pas pendant la première phase d'attaque de son camp.

## Nombre de phases d'attaque de son camp vécues depuis la pose.
var _phases_seen: int = 0


func on_attack_phase_start(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	_phases_seen += 1


func can_attack(_card: CardInstance) -> bool:
	return _phases_seen >= 2
