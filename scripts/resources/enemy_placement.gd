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

## Vrai : `card` est posée en version corrompue (+1 ATK, +1 PV, nom inquiétant).
## Ce sont les cartes des zones précédentes (zones 2 à 7).
@export var corrupted: bool = false

## Vrai : une des cartes que le joueur n'a pas gardées après le mini-boss précédent, en
## version corrompue. `card` ne sert que si on n'en a pas retenu (partie commencée ici).
@export var left_behind: bool = false

## La carte arrive sous l'apparence de celle-ci, puis se transforme (trahison de la Naine
## de jardin, zone 5). Null = elle arrive telle quelle.
@export var disguise: CardData
