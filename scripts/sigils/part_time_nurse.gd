extends Sigil
## Infirmier à mi-temps (nom provisoire) : un tour sur deux, soigne 1 PV à la
## voisine la plus blessée (à égalité : celle de gauche). Il soigne à sa 1re
## activation, puis à la 3e, la 5e, etc.

const HEAL_AMOUNT: int = 1

var _activations: int = 0


func on_activate(board: Board, _card: CardInstance, side: int, lane: int) -> void:
	_activations += 1
	if _activations % 2 == 0:
		return
	var best_lane: int = -1
	var best_missing: int = 0
	for neighbour_lane: int in [lane - 1, lane + 1]:
		var neighbour: CardInstance = board.get_card(side, neighbour_lane)
		if neighbour == null:
			continue
		var missing: int = neighbour.max_health - neighbour.health
		if missing > best_missing:
			best_missing = missing
			best_lane = neighbour_lane
	if best_lane != -1:
		board.heal_card(side, best_lane, HEAL_AMOUNT, lane)
