class_name EnemyPlacement
extends Resource
## Une ligne de la suite de cartes d'un ennemi : « au tour X, pose telle carte dans tel couloir ».

## Tour où la carte est posée. 0 = setup, avant le premier tour du joueur.
@export_range(0, 99) var turn: int = 1

## Couloir, de 0 (à gauche) à 3 (à droite).
@export_range(0, 3) var lane: int = 0

@export var card: CardData

## Vrai : au lieu de `card`, l'ennemi pose une version étrange d'une carte
## du deck du joueur, choisie au hasard (le vieux monsieur).
@export var strange_copy: bool = false
