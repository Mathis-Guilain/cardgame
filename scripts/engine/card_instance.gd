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

## PV gagnés grâce à la terre fertile (compris dans `max_health`). Perdus à la défausse.
var grown: int = 0

## Nombre de phases de son camp pendant lesquelles la carte est gelée (n'agit pas).
var frozen_phases: int = 0

## Vrai pour une carte créée pendant le combat (pas issue du deck) : elle disparaît
## au lieu d'aller dans la défausse. Ex. la version faible d'un Fils à papa.
var is_token: bool = false

## Vrai pour une carte invoquée (Invocateur, Fils à papa) : voir Parrain et Fêtard.
var is_summoned: bool = false

## Vrai pour la version faible invoquée par Fils à papa (l'affichage la dessine différemment).
var is_weak_copy: bool = false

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


## Terre fertile : gagne `amount` PV, au plus `cap` en tout. Renvoie les PV gagnés.
func grow(amount: int, cap: int) -> int:
	var gained: int = clampi(cap - grown, 0, amount)
	grown += gained
	max_health += gained
	health += gained
	return gained


## La carte quitte la défausse pour la pioche : elle retrouve ses PV et n'est plus gelée.
## Elle garde l'attaque gagnée (Bagarreur, Susceptible), qui dure tout le combat.
func restore() -> void:
	max_health -= grown
	grown = 0
	health = max_health
	frozen_phases = 0
	hidden = false


## Version faible de cette carte : moitié de l'attaque et des PV (arrondi vers le bas,
## au moins 1 PV), avec ces sigils. L'affichage la dessine différemment.
func make_weak(weak_name: String, weak_sigils: Array[SigilData]) -> CardInstance:
	var weak_data := CardData.new()
	weak_data.id = data.id
	weak_data.display_name = weak_name
	weak_data.attack = floori(data.attack / 2.0)
	weak_data.health = maxi(floori(data.health / 2.0), 1)
	weak_data.sacrifice_cost = data.sacrifice_cost
	weak_data.sigils = weak_sigils
	weak_data.art = data.weak_art if data.weak_art != null else data.art
	weak_data.instrument = data.instrument
	var weak := CardInstance.new(weak_data)
	weak.is_token = true
	weak.is_weak_copy = true
	return weak


func is_dead() -> bool:
	return health <= 0


## Vrai si la carte a le droit d'attaquer (tous ses sigils sont d'accord).
func can_attack() -> bool:
	for sigil: Sigil in sigils:
		if not sigil.can_attack(self):
			return false
	return true


func attacks_through() -> bool:
	for sigil: Sigil in sigils:
		if sigil.attacks_through():
			return true
	return false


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
