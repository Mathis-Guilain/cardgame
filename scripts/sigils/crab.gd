extends Sigil
## Crabe : après son attaque, la carte se déplace d'un couloir vers la droite.
## Elle reste sur place si elle est déjà tout à droite ou si le couloir est occupé.
## Elle n'attaque pas une deuxième fois dans son nouveau couloir (board.gd fige
## la liste des cartes qui agissent au début de la phase).


func after_attack(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	var right: int = lane + 1
	if board.is_lane_free(side, right):
		board.move_card(side, lane, right)
