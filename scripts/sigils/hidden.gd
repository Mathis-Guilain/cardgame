extends Sigil
## Planqué : pendant le tour où elle est posée, la carte ne tape pas et ne prend
## pas de dégâts. Les attaques contre elle vont dans la balance, ou vers un
## Bouclier humain (voir board.gd). Un Fouineur la touche quand même.
##
## Concrètement : elle reste planquée jusqu'au début de la PROCHAINE phase
## d'attaque de son camp (pas celle du tour où elle arrive).

## Vrai entre la pose et la première phase d'attaque de son camp.
var _just_placed: bool = false


func on_placed(_board: Board, card: CardInstance, _side: int, _lane: int) -> void:
	card.hidden = true
	_just_placed = true


func on_attack_phase_start(_board: Board, card: CardInstance, _side: int, _lane: int) -> void:
	if _just_placed:
		_just_placed = false  # première phase d'attaque : elle reste planquée
	else:
		card.hidden = false


func can_attack(card: CardInstance) -> bool:
	return not card.hidden
