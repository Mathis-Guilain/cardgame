class_name SigilData
extends Resource
## Description d'un sigil (capacité passive d'une carte).
##
## Ce fichier ne contient que des données. Le comportement du sigil sera écrit
## plus tard dans scripts/sigils/, un script par sigil, retrouvé grâce à `id`.

## Identifiant unique, en anglais (ex. &"crab"). Sert de clé dans le registre des sigils.
@export var id: StringName = &""

## Nom affiché au joueur (ex. "Crabe").
@export var display_name: String = ""

## Texte d'explication affiché au joueur.
@export_multiline var description: String = ""

## Petite carte que ce sigil fait venir (Pleurnichard). Vide pour les autres.
@export var called_card: CardData
