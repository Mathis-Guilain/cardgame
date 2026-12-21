class_name EnemyPlan
extends Resource
## La suite de cartes écrite à l'avance d'un adversaire (il n'a pas de deck).

## Nom de l'adversaire affiché au joueur (ex. « Un enfant curieux »).
@export var opponent_name: String = ""

## Son apparence en face de la table (voir OpponentFigure ; vide = personne).
@export var look: StringName = &""

## Ce qu'il dit au début du combat : une seule phrase, courte. Brouillons à réécrire.
## S'il revient plus loin dans la zone, il dit la phrase suivante.
@export var opening_lines: Array[String] = []

@export var placements: Array[EnemyPlacement] = []


## Ajoute une ligne à la suite (pratique pour les tests et pour construire un plan en code).
func add(turn: int, lane: int, card: CardData) -> EnemyPlan:
	var placement := EnemyPlacement.new()
	placement.turn = turn
	placement.lane = lane
	placement.card = card
	placements.append(placement)
	return self
