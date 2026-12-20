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

## Faux pour une carte qu'on ne peut jamais sacrifier (l'hermine).
@export var can_be_sacrificed: bool = true

## Prix en bonbons chez le marchand (0 = la carte ne se vend pas).
@export_range(0, 99) var price: int = 0

## Nom de la version étrange de la carte (posée par le vieux monsieur).
## Vide : « <nom> ? ». Brouillons, à réécrire.
@export var strange_name: String = ""

## Vrai pour une version étrange (créée par StrangeCards, jamais un fichier .tres).
@export var is_strange: bool = false

## Pour une version étrange : la carte d'origine (pas sauvegardé).
var original: CardData = null


## Vrai si la carte possède le sigil d'identifiant `sigil_id`.
func has_sigil(sigil_id: StringName) -> bool:
	for sigil: SigilData in sigils:
		if sigil != null and sigil.id == sigil_id:
			return true
	return false
