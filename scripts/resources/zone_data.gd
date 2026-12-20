class_name ZoneData
extends Resource

## Ce qui se passe entre deux combats.
## MERCHANT : le marchand de la zone 1 (il vend ses cartes).
## EVENTS : choix entre 2 événements (boutique, coffre, autel, amélioration), zones 2 à 6.
enum BetweenCombats { MERCHANT, EVENTS }
## Description d'une zone : ses combats dans l'ordre, son mini-boss,
## les cartes de son marchand et la carte gagnée à la fin.

@export var display_name: String = ""

@export var between_combats: BetweenCombats = BetweenCombats.MERCHANT

## Nom de la monnaie (bonbons, dents, doigts, yeux).
@export var currency_name: String = "bonbons"

## Combats normaux, dans l'ordre.
@export var encounters: Array[EnemyPlan] = []

## Mini-boss, joué après tous les combats normaux.
@export var boss: EnemyPlan

## Cartes que le marchand peut proposer (chacune a un prix dans CardData.price).
@export var merchant_cards: Array[CardData] = []

## Phrase d'accueil de la boutique (zones 2 à 6). Brouillon, à réécrire.
@export var shop_line: String = ""

## Prix des services de la boutique (retirer une carte, Ordure dorée). Provisoire.
@export_range(0, 99) var shop_service_price: int = 2

## Carte vendue comme service par la boutique (l'Ordure dorée).
@export var golden_trash_card: CardData

## Nombre de cartes proposées à chaque visite du marchand (ou de la boutique).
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
@export_range(0, 99) var win_bonus: int = 0
