extends Sigil
## Planqué : pendant le tour où elle est posée, la carte ne tape pas et ne prend
## pas de dégâts. Les attaques contre elle vont dans la balance, ou vers un
## Bouclier humain (voir board.gd). Un Fouineur la touche quand même.
##
## Concrètement : la carte du joueur se montre au début de son tour suivant. Celle de
## l'adversaire reste planquée pendant l'attaque du joueur, et se montre au début de la
## prochaine phase d'attaque de l'adversaire (sinon le sigil ne lui servirait à rien).

## Vrai entre la pose et la première phase d'attaque de son camp.
var _just_placed: bool = false


func on_placed(board: Board, card: CardInstance, side: int, lane: int) -> void:
	board.set_hidden(side, lane, card, true)
	_just_placed = true


func on_turn_start(board: Board, card: CardInstance, side: int, lane: int) -> void:
	_just_placed = false
	board.set_hidden(side, lane, card, false)


func on_attack_phase_start(board: Board, card: CardInstance, side: int, lane: int) -> void:
	if _just_placed:
		_just_placed = false  # première phase d'attaque : elle reste planquée
	else:
		board.set_hidden(side, lane, card, false)


func can_attack(card: CardInstance) -> bool:
	return not card.hidden
