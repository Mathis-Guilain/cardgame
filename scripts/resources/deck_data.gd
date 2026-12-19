class_name DeckData
extends Resource
## Une liste de cartes (ex. le deck de départ du joueur).
##
## Une même carte peut apparaître plusieurs fois (3 Gobelins = 3 entrées).
## Ce fichier n'est jamais modifié pendant un combat : le combat travaille sur
## des copies (CardInstance), donc le deck revient intact après le combat.

@export var cards: Array[CardData] = []
