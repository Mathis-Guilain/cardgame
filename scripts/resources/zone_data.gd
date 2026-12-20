class_name ZoneData
extends Resource
## Description d'une zone : ses combats dans l'ordre, son mini-boss,
## les cartes de son marchand et la carte gagnée à la fin.

@export var display_name: String = ""

## Combats normaux, dans l'ordre.
@export var encounters: Array[EnemyPlan] = []

## Mini-boss, joué après tous les combats normaux.
@export var boss: EnemyPlan

## Cartes que le marchand peut proposer (chacune a un prix dans CardData.price).
@export var merchant_cards: Array[CardData] = []

## Nombre de cartes proposées à chaque visite du marchand.
@export_range(1, 9) var merchant_offer_size: int = 3

## Carte ajoutée au deck après la victoire contre le mini-boss (zone 1 : l'hermine).
@export var reward_card: CardData

## Répliques après une défaite (une au hasard). Brouillons, à réécrire.
@export var defeat_lines: Array[String] = []

## Phrase d'accueil du marchand. Brouillon, à réécrire.
@export var merchant_line: String = ""

## Réplique sombre quand la première carte étrange arrive. Brouillon, à réécrire.
@export var strange_line: String = ""

## Scène jouée après la victoire contre le mini-boss (zone 1 : l'hermine se présente).
@export var outro_dialogue: DialogueData

## Bonbons fixes gagnés à chaque victoire, en plus de money_earned() du combat.
@export_range(0, 99) var win_bonus: int = 3
