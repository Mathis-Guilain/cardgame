class_name Item
extends RefCounted
## Base des effets d'objets. Chaque objet est un script de scripts/items/ qui porte le
## nom de l'id de son ItemData (ex. scissors.tres ↔ scissors.gd). Ajouter un objet =
## un .tres et un .gd, sans toucher au moteur.

const ITEMS_DIR: String = "res://scripts/items"


## Crée l'effet de cet objet, ou null s'il n'a pas de script.
static func create(item: ItemData) -> Item:
	if item == null:
		return null
	var path: String = ITEMS_DIR.path_join(String(item.id) + ".gd")
	if not ResourceLoader.exists(path):
		return null
	return (load(path) as GDScript).new() as Item


## Faut-il choisir une carte du plateau ?
func needs_target() -> bool:
	return false


## Cette case peut-elle être visée ? (seulement si needs_target)
func can_target(_combat: Combat, _side: int, _lane: int) -> bool:
	return false


## Applique l'effet. `side` et `lane` ne servent que si needs_target.
func use(_combat: Combat, _side: int, _lane: int) -> void:
	pass
