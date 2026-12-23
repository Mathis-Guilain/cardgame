class_name Balance
extends RefCounted
## La balance : jauge d'avantage entre le joueur et l'ennemi.
##
## `value` > 0 : le joueur mène. `value` < 0 : l'ennemi mène.
## Victoire du joueur à +7, victoire de l'ennemi à −7 (GAME_DESIGN.md, section 2).
## La vérification n'est pas automatique : le déroulé du tour appelle
## check_outcome() aux moments prévus par les règles.

## Émis à chaque changement de la balance.
signal changed(new_value: int)

enum Outcome { NONE, PLAYER_WON, ENEMY_WON }

## Écart nécessaire pour gagner.
const WIN_GAP: int = 7

var value: int = 0

## L'aiguille ne dépasse jamais cet écart (0 = pas de limite). Sert aux combats que le joueur
## ne peut pas gagner : la projection (zone 6) et la carte de l'enfant (zone 7).
var limit: int = 0
## La limite ne retient que le joueur : l'ennemi, lui, peut gagner (la projection).
var limits_player_only: bool = false

## Total des points marqués par chaque camp pendant le combat (pour l'affichage :
## les bonbons posés sur chaque plateau). N'interviennent pas dans les règles.
var player_points: int = 0
var enemy_points: int = 0


## Dégâts directs infligés par le joueur : la balance penche vers lui.
func add_player_damage(amount: int) -> void:
	player_points += maxi(amount, 0)
	_shift(amount)


## Dégâts directs infligés par l'ennemi : la balance penche vers lui.
func add_enemy_damage(amount: int) -> void:
	enemy_points += maxi(amount, 0)
	_shift(-amount)


## Dit si quelqu'un a gagné, d'après la valeur actuelle.
func check_outcome() -> Outcome:
	if value >= WIN_GAP:
		return Outcome.PLAYER_WON
	if value <= -WIN_GAP:
		return Outcome.ENEMY_WON
	return Outcome.NONE


## Argent gagné par le joueur : écart final − 7 (0 s'il n'a pas gagné).
## Ex. écart 13 → 6.
func money_earned() -> int:
	if check_outcome() != Outcome.PLAYER_WON:
		return 0
	return value - WIN_GAP


func _shift(delta: int) -> void:
	if delta == 0:
		return
	value += delta
	if limit > 0:
		value = mini(value, limit) if limits_player_only else clampi(value, -limit, limit)
	changed.emit(value)
