extends Sigil
## Givrant : quand c'est son tour d'agir, gèle la carte ennemie en face, puis
## attaque normalement. La carte gelée n'agit pas (ni attaque ni sigil) pendant
## la prochaine phase de son camp. Ne gèle que des ennemies.


func on_activate(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	board.freeze_card(Board.opponent(side), lane, 1)
