class_name CardData
extends Resource
## Description d'une carte : ses statistiques de départ et ses sigils.
##
## C'est un « modèle » de carte. Pendant un combat, le moteur créera une copie
## vivante de la carte (avec ses PV actuels), sans jamais modifier ce fichier.

## Identifiant unique, en anglais (ex. &"little_mage").
@export var id: StringName = &""

## Nom affiché au joueur (ex. "Petit mage").
@export var display_name: String = ""

## Dégâts infligés à chaque attaque.
@export_range(0, 99) var attack: int = 0

## Points de vie de départ.
@export_range(1, 99) var health: int = 1

## Nombre de cartes du terrain à sacrifier pour poser cette carte.
@export_range(0, 9) var sacrifice_cost: int = 0

## Sigils de la carte (capacités passives).
@export var sigils: Array[SigilData] = []


## Vrai si la carte possède le sigil d'identifiant `sigil_id`.
func has_sigil(sigil_id: StringName) -> bool:
	for sigil: SigilData in sigils:
		if sigil != null and sigil.id == sigil_id:
			return true
	return false
