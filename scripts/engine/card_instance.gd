class_name CardInstance
extends RefCounted
## Une carte « vivante » pendant un combat.
##
## Elle part d'un modèle CardData (jamais modifié) et garde son propre état :
## attaque et PV actuels. Deux Gobelins posés sont deux CardInstance différentes.

## Le modèle d'origine (nom, stats de départ, sigils).
var data: CardData

## Attaque actuelle.
var attack: int

## PV actuels.
var health: int


func _init(card_data: CardData) -> void:
	data = card_data
	attack = card_data.attack
	health = card_data.health


## Inflige `amount` dégâts à la carte.
## Renvoie les dégâts en trop (ceux qui dépassent ses PV), 0 si elle survit.
func take_damage(amount: int) -> int:
	var overflow: int = maxi(amount - health, 0)
	health = maxi(health - amount, 0)
	return overflow


func is_dead() -> bool:
	return health <= 0


func _to_string() -> String:
	return "%s (%d/%d)" % [data.display_name, attack, health]
