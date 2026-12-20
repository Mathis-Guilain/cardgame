class_name EnemyPlan
extends Resource
## La suite de cartes écrite à l'avance d'un adversaire (il n'a pas de deck).

@export var placements: Array[EnemyPlacement] = []


## Ajoute une ligne à la suite (pratique pour les tests et pour construire un plan en code).
func add(turn: int, lane: int, card: CardData) -> EnemyPlan:
	var placement := EnemyPlacement.new()
	placement.turn = turn
	placement.lane = lane
	placement.card = card
	placements.append(placement)
	return self
