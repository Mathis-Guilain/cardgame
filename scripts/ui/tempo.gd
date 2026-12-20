class_name Tempo
extends RefCounted
## Rythme des animations de combat, réglable en un seul endroit.
##
## FACTOR = 1.0 : vitesse d'origine. Plus grand = plus lent (Mathis : jeu un peu
## plus lent pour bien voir les cartes et comprendre ce qui se passe).

const FACTOR: float = 1.7

## Petite pause ajoutée entre deux animations de la file (en secondes, avant FACTOR).
const PAUSE: float = 0.12

## Temps d'affichage d'une annonce de phase (« Tes cartes attaquent ! »).
const BANNER: float = 0.9


## Durée réelle d'une animation prévue pour durer `seconds` à vitesse normale.
static func of(seconds: float) -> float:
	return seconds * FACTOR
