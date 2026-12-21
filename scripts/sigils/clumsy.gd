extends Sigil
## Maladroit : après son attaque, la carte avance d'un couloir vers la droite en
## poussant les cartes de son camp qui la gênent. Si le bord ou un obstacle bloque
## la file, personne ne bouge.


func after_attack(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	board.push_right(side, lane)
