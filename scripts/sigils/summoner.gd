extends Sigil
## Invocateur : quand la carte arrive sur le plateau, une mini-copie d'elle-même (moitié
## des stats, sans sigil) apparaît dans le couloir de gauche, s'il est libre.


func on_placed(board: Board, card: CardInstance, side: int, lane: int) -> void:
	if board.is_lane_free(side, lane - 1):
		board.summon_card(side, lane - 1, card.make_weak("Mini %s" % card.data.display_name.to_lower(), []))
