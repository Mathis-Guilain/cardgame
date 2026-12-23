class_name EnemyPlan
extends Resource
## La suite de cartes écrite à l'avance d'un adversaire (il n'a pas de deck).

## Nom de l'adversaire affiché au joueur (ex. « Un enfant curieux »).
@export var opponent_name: String = ""

## Son apparence en face de la table (voir OpponentFigure ; vide = personne).
@export var look: StringName = &""

## Ce qu'il dit au début du combat : une seule phrase, courte. Brouillons à réécrire.
## S'il revient plus loin dans la zone, il dit la phrase suivante.
@export var opening_lines: Array[String] = []

## Ce qu'il dit à la fin : quand le joueur l'a battu, et quand c'est lui qui gagne
## (une phrase au hasard). Vide = il s'en va sans rien dire.
@export var beaten_lines: Array[String] = []
@export var winning_lines: Array[String] = []

## Boss (zone 2, la voiture) : objet qui tombe du ciel pendant le combat et prend la
## place de la carte qui se trouve là. Null = rien ne tombe.
@export var falling_obstacle: CardData

## Un objet tombe tous les `falling_every` tours, au début du tour du joueur. Son
## ombre montre la case un tour avant.
@export_range(2, 9) var falling_every: int = 2

## Rien ne tombe s'il y a déjà ce nombre d'obstacles sur le plateau.
@export_range(1, 8) var max_obstacles: int = 2

## Boss (zone 3, la plante géante) : si ce nombre est au-dessus de 0, toutes les cases sont
## fertiles, et ses cartes gagnent ce nombre de PV par tour, au plus `growth_cap`.
@export_range(0, 9) var boss_growth: int = 0
@export_range(0, 99) var growth_cap: int = 6

## Boss (zone 4, le bonhomme de neige) : nombre de cases givrées par tour dans chaque camp,
## à la place du givre de la zone. 0 = le givre normal.
@export_range(0, 4) var frost_per_side: int = 0

## Boss (zone 5, le grand miroir) : nombre de couloirs qui résonnent par tour, à la place de
## l'écho de la zone. 0 = l'écho normal.
@export_range(0, 4) var echo_lanes: int = 0

## Boss (zone 6, la platine géante) : le disque tourne tous les `disc_every` tours, à la
## place du rythme de la zone. 0 = le rythme de la zone.
@export_range(0, 9) var disc_every: int = 0

## Combat perdu d'avance (zone 6, la projection du vieux monsieur) : le joueur ne peut pas
## gagner, et il a perdu au plus tard à la fin de ce tour-là. 0 = combat normal.
@export_range(0, 9) var scripted_turns: int = 0

## ATK et PV en plus sur ses copies étranges, en plus du +1/+1 habituel (la projection).
@export_range(0, 20) var strange_power: int = 0

## Boss final (zone 7) : les règles des zones se suivent dans l'ordre (Combat.ZoneRule), chacune
## pendant ce nombre de tours, puis on recommence. 0 = jamais.
@export_range(0, 9) var rules_every: int = 0
## Ce que dit le boss quand chaque règle commence (dans l'ordre de ZoneRule).
@export var rule_lines: Array[String] = []

## La carte de l'enfant (zone 7) : personne ne peut perdre. Le combat finit quand elle est
## détruite, ou après ce nombre de tours de suite sans qu'elle perde de PV. 0 = combat normal.
@export_range(0, 9) var mercy_turns: int = 0

## Le combat se joue sur ce seul couloir (la carte de l'enfant) : on ne peut pas attaquer
## l'adversaire à côté. -1 = les 4 couloirs.
@export_range(-1, 3) var only_lane: int = -1

@export var placements: Array[EnemyPlacement] = []


## Ajoute une ligne à la suite (pratique pour les tests et pour construire un plan en code).
func add(turn: int, lane: int, card: CardData) -> EnemyPlan:
	var placement := EnemyPlacement.new()
	placement.turn = turn
	placement.lane = lane
	placement.card = card
	placements.append(placement)
	return self
