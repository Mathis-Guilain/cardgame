extends Item
## Ciseaux : détruit une carte ennemie au choix (pas un obstacle).


func needs_target() -> bool:
	return true


func can_target(combat: Combat, side: int, lane: int) -> bool:
	var card: CardInstance = combat.board.get_card(side, lane)
	return side == Board.Side.ENEMY and card != null and card.data.can_be_moved


func use(combat: Combat, side: int, lane: int) -> void:
	combat.board.destroy_card(side, lane)
