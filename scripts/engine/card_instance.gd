class_name CardInstance
extends RefCounted
## Une carte « vivante » pendant un combat.
##
## Elle part d'un modèle CardData (jamais modifié) et garde son propre état :
## attaque et PV actuels, état Planqué, et ses propres comportements de sigils.
## Deux Gobelins posés sont deux CardInstance différentes.

## Le modèle d'origine (nom, stats de départ, sigils).
var data: CardData

## Attaque actuelle.
var attack: int

## PV actuels.
var health: int

## PV maximum (un soin ne dépasse jamais cette valeur).
var max_health: int

## Vrai tant que la carte est planquée : elle ne tape pas et ne prend pas de dégâts.
var hidden: bool = false

## Comportements des sigils de la carte (ceux qui ont un script).
var sigils: Array[Sigil] = []


func _init(card_data: CardData) -> void:
	data = card_data
	attack = card_data.attack
	health = card_data.health
	max_health = card_data.health
	for sigil_data: SigilData in card_data.sigils:
		var sigil: Sigil = SigilRegistry.create(sigil_data)
		if sigil != null:
			sigils.append(sigil)


## Inflige `amount` dégâts à la carte.
## Renvoie les dégâts en trop (ceux qui dépassent ses PV), 0 si elle survit.
func take_damage(amount: int) -> int:
	var overflow: int = maxi(amount - health, 0)
	health = maxi(health - amount, 0)
	return overflow


## Soigne la carte, sans dépasser ses PV maximum. Renvoie les PV réellement rendus.
func heal(amount: int) -> int:
	var before: int = health
	health = mini(health + amount, max_health)
	return health - before


func is_dead() -> bool:
	return health <= 0


## Vrai si la carte a le droit d'attaquer (tous ses sigils sont d'accord).
func can_attack() -> bool:
	for sigil: Sigil in sigils:
		if not sigil.can_attack(self):
			return false
	return true


func ignores_hidden() -> bool:
	for sigil: Sigil in sigils:
		if sigil.ignores_hidden():
			return true
	return false


func is_human_shield() -> bool:
	for sigil: Sigil in sigils:
		if sigil.is_human_shield():
			return true
	return false


func _to_string() -> String:
	return "%s (%d/%d)" % [data.display_name, attack, health]
