extends Sigil
## Bagarreur : chaque fois que son attaque touche une carte, il gagne +1 d'attaque
## jusqu'à la fin du combat. Rien quand il tape dans la balance.


func on_struck_card(board: Board, _card: CardInstance, side: int, lane: int, _target: CardInstance) -> void:
	board.raise_attack(side, lane, 1)
