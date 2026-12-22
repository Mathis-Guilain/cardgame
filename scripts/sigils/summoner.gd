extends Sigil
## Invocateur : quand la carte arrive sur le plateau, une petite carte apparaît dans le
## couloir de gauche, s'il est libre. C'est la carte prévue par `summoned_card` (le lapin
## du magicien) ou, à défaut, une mini-copie (moitié des stats, sans sigil).


func on_placed(board: Board, card: CardInstance, side: int, lane: int) -> void:
	if not board.is_lane_free(side, lane - 1):
		return
	if card.data.summoned_card != null:
		board.summon_card(side, lane - 1, CardInstance.new(_summoned(card.data)))
	else:
		board.summon_card(side, lane - 1, card.make_weak("Mini %s" % card.data.display_name.to_lower(), []))


## Une version étrange invoque un petit qui fait peur aussi, mais pas plus fort.
func _summoned(data: CardData) -> CardData:
	if not data.is_strange:
		return data.summoned_card
	var strange: CardData = StrangeCards.corrupt(data.summoned_card)
	strange.attack = data.summoned_card.attack
	strange.health = data.summoned_card.health
	return strange
