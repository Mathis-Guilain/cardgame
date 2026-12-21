class_name ItemData
extends Resource
## Un objet à usage unique, posé sur la table (3 au maximum). Son effet est dans
## scripts/items/<id>.gd, comme les sigils.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
## Prix à la boutique.
@export_range(0, 99) var price: int = 0
