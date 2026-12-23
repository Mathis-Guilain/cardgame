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

## Dessin de la carte (format 3:2, ex. 600 × 400). Vide = un cadre vide.
@export var art: Texture2D

## Dessin de la version faible (Fils à papa). Vide = le même dessin.
@export var weak_art: Texture2D

## Dessin de la version étrange ou corrompue. Vide = le dessin normal.
@export var strange_art: Texture2D

## Carte invoquée par le sigil Invocateur (le lapin du magicien). Vide = une mini-copie.
@export var summoned_card: CardData

## Ce que dit la carte quand on la sacrifie en combat, et quand on l'améliore à l'établi
## (une phrase au hasard). Vide = elle se tait.
@export var sacrifice_lines: Array[String] = []
@export var upgrade_lines: Array[String] = []

## Ce qu'elle dit quand une défaite l'emporte (seulement les cartes qui ont du caractère).
## L'hermine ne part jamais : elle, elle commente le départ des autres.
@export var farewell_lines: Array[String] = []

## Ce qu'elle dit pendant un combat, de temps en temps : quand on la pose, quand elle est
## touchée, quand elle meurt, quand on la repose après une mort, et quand on la pose face à un
## boss. Vide = elle se tait.
@export var placed_lines: Array[String] = []
@export var hurt_lines: Array[String] = []
@export var death_lines: Array[String] = []
@export var return_lines: Array[String] = []
@export var boss_lines: Array[String] = []

## L'instrument que la carte ajoute à la musique quand elle est en jeu (voir Music).
## Vide = choisi d'après son nom.
@export var instrument: StringName = &""

## L'objet en 3D qui tombe du ciel avant de devenir cette carte (vide = la carte tombe).
@export var falling_model: PackedScene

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

## Faux pour un obstacle : on ne peut ni le pousser (Maladroit) ni le couper (Ciseaux).
@export var can_be_moved: bool = true

## Vrai : la carte ne quitte jamais le deck (l'hermine). Ni poubelle, ni autel, ni
## copie étrange. Elle peut être sacrifiée pendant un combat : elle revient au suivant.
@export var is_permanent: bool = false

## Nom de la version faible laissée par Fils à papa (ex. Voisin → « Fils du voisin »).
## Vide = « <nom> junior ».
@export var weak_name: String = ""

## Prix en bonbons chez le marchand (0 = la carte ne se vend pas).
@export_range(0, 99) var price: int = 0

## Nom de la version étrange de la carte (posée par le vieux monsieur).
## Vide : « <nom> ? ». Brouillons, à réécrire.
@export var strange_name: String = ""

## Vrai pour une version étrange (créée par StrangeCards ; seule la Naine fanée est un fichier .tres).
@export var is_strange: bool = false

## Amélioration (établi) : bonus déjà compris dans `attack` / `health`.
## Servent seulement à montrer au joueur ce qui a été amélioré.
@export var attack_bonus: int = 0
@export var health_bonus: int = 0

## Sigils greffés à l'autel (ils sont aussi dans `sigils`).
@export var grafted_sigils: Array[SigilData] = []

## Vrai pour une carte créée par le joueur après une défaite (zones 2 à 6).
@export var is_created: bool = false

## Pour une version étrange : la carte d'origine (pas sauvegardé).
var original: CardData = null


## Vrai si la carte a été améliorée ou a reçu un sigil greffé.
func is_modified() -> bool:
	return attack_bonus > 0 or health_bonus > 0 or not grafted_sigils.is_empty()


## Combien de fois la carte a été améliorée ou greffée : plus il y en a, plus son dessin brille.
func upgrade_level() -> int:
	return attack_bonus + health_bonus + grafted_sigils.size()


## Vrai si la carte possède le sigil d'identifiant `sigil_id`.
func has_sigil(sigil_id: StringName) -> bool:
	for sigil: SigilData in sigils:
		if sigil != null and sigil.id == sigil_id:
			return true
	return false
