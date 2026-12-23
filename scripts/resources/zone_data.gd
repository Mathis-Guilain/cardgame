class_name ZoneData
extends Resource

## Description d'une zone : ses combats dans l'ordre, son mini-boss,
## les cartes de la zone (boutique, coffre) et la carte gagnée à la fin.
## Entre deux combats : choix entre 2 événements (boutique, coffre, autel, amélioration).

@export var display_name: String = ""

## Nom de la monnaie (bonbons, dents, doigts, yeux).
@export var currency_name: String = "bonbons"

## Logo de la monnaie (prix de la boutique, argent du joueur).
@export var currency_icon: Texture2D = preload("res://art/icons/candy.svg")

## Combats normaux, dans l'ordre.
@export var encounters: Array[EnemyPlan] = []

## Mini-boss, joué après tous les combats normaux.
@export var boss: EnemyPlan

## Cartes de la zone, vendues à la boutique et trouvées dans les coffres
## (chacune a un prix dans CardData.price).
@export var merchant_cards: Array[CardData] = []

## Phrase d'accueil de la boutique (zone 1 : l'enfant marchand). Brouillon, à réécrire.
@export var shop_line: String = ""

## Prix des services de la boutique (retirer une carte, Ordure dorée). Provisoire.
@export_range(0, 99) var shop_service_price: int = 2

## Carte vendue comme service par la boutique (l'Ordure dorée).
@export var golden_trash_card: CardData

## Objets : la boutique en vend un au hasard par visite, un coffre en propose parfois un.
@export var items: Array[ItemData] = []

## Nombre de cartes proposées à chaque visite de la boutique (et dans un coffre).
@export_range(1, 9) var merchant_offer_size: int = 3

## Carte ajoutée au deck après la victoire contre le mini-boss (zone 1 : l'hermine).
@export var reward_card: CardData

## Annonce quand elle rejoint le deck (« L'hermine rejoint ton deck. »).
@export var reward_notice: String = ""

## Allié de la zone (zone 2 : Sergent Boulon) : il rejoint le deck après le combat
## numéro `ally_after`. Null = pas d'allié.
@export var ally_card: CardData
@export_range(1, 9) var ally_after: int = 4

@export var ally_notice: String = ""

## Sa scène de rencontre, et celle où il revient après une défaite. Brouillons, à réécrire.
@export var ally_dialogue: DialogueData
@export var ally_return_dialogue: DialogueData

## Après le mini-boss, le joueur garde une de ces cartes (les ennemis de la zone).
## Vide = pas de choix.
@export var boss_choice_cards: Array[CardData] = []

## Défaite avec pénalités (zones 2 à 6, GAME_DESIGN.md section 6) : retour au début
## de la zone, perte des cartes gagnées dans la zone et de la moitié de l'argent.
## Faux en zone 1 : on rejoue simplement le combat.
@export var defeat_resets_zone: bool = false

## Répliques après une défaite (une au hasard). Brouillons, à réécrire.
@export var defeat_lines: Array[String] = []

## Réplique sombre quand la première carte étrange arrive. Brouillon, à réécrire.
@export var strange_line: String = ""

## Scène jouée après la victoire contre le mini-boss (zone 1 : l'hermine se présente).
@export var outro_dialogue: DialogueData

## Spécificité de la zone 2 (« Établi encombré ») : obstacle posé au début de chaque
## combat dans un couloir libre côté ennemi. Null = pas d'obstacle.
@export var start_obstacle: CardData

## Spécificité de la zone 3 (« Terre fertile ») : nombre de cases fertiles par camp, tirées
## au hasard à chaque combat. Une carte y gagne 1 PV par tour, 3 au plus.
@export_range(0, 4) var fertile_cells: int = 0

## Spécificité de la zone 4 (« Givre ») : nombre de cases givrées à chaque tour, au hasard
## parmi les 8. La carte qui s'y trouve à la fin du tour du joueur gèle.
@export_range(0, 8) var frost_cells: int = 0

## Spécificité de la zone 5 (« Écho ») : nombre de couloirs qui résonnent à chaque tour, au
## hasard. Leurs cartes, des deux côtés, attaquent deux fois ce tour-là.
@export_range(0, 4) var echo_lanes: int = 0

## Trahison (zone 5) : si cette carte est dans le deck à l'entrée de la zone, elle le quitte
## et devient l'adversaire d'un combat bonus, sans argent ni pénalité. Gagné ou perdu, elle
## est libérée et la zone commence. Null = pas de trahison.
@export var traitor_card: CardData
@export var traitor_plan: EnemyPlan
## Sa scène avant le combat, puis celle d'après (gagné, perdu). Brouillons, à réécrire.
@export var traitor_dialogue: DialogueData
@export var traitor_won_dialogue: DialogueData
@export var traitor_lost_dialogue: DialogueData

## Spécificité de la zone 6 (« Disque tournant ») : tous les combien de tours les cartes des
## deux camps glissent d'un couloir vers la droite (celle du bout revient à gauche).
@export_range(0, 9) var disc_every: int = 0

## Sacrifice (zone 6) : après le mini-boss, si cette carte est dans le deck, une scène et un
## combat écrit d'avance (`projection_plan`). Elle se sacrifie et quitte le deck pour
## toujours. Null = pas de scène. Dialogues : avant le combat, le sacrifice, puis après.
@export var hero_card: CardData
@export var projection_plan: EnemyPlan
@export var projection_dialogue: DialogueData
@export var sacrifice_dialogue: DialogueData
@export var mourning_dialogue: DialogueData

## Souvenirs projetés au mur (zone 6) : le premier au début, puis un par combat gagné. Personne
## ne les commente (Mathis, 10e partie) : au joueur de comprendre le film.
@export var memories: Array[Texture2D] = []

## Vide blanc (zone 7) : ni boutique, ni coffre, ni argent. Seulement l'autel et l'amélioration.
@export var is_empty_place: bool = false

## Vrai : les adversaires jouent les cartes que le joueur a perdues ou laissées dans toute la partie.
@export var recalls_lost_cards: bool = false

## Petite scène en entrant dans la zone, seulement si cette carte est dans le deck (après la
## trahison et les adieux, s'il y en a). Null = pas de scène.
@export var companion_card: CardData
@export var companion_dialogue: DialogueData

## Dialogue joué en arrivant dans la zone, avant le premier combat. Null = aucun.
@export var arrival_dialogue: DialogueData

## La fin (zone 7) : après le boss, il sort une dernière carte (`child_plan`), puis une fin
## selon ce que le joueur en fait, et le générique.
@export var child_plan: EnemyPlan
@export var child_dialogue: DialogueData
@export var freed_dialogue: DialogueData
@export var spared_dialogue: DialogueData
@export var old_man_card: CardData
## Ce que dit l'hermine quand la carte de l'enfant est touchée, et quand on la laisse tranquille.
@export var child_hurt_lines: Array[String] = []
@export var child_calm_lines: Array[String] = []

## La musique de la zone, de 0 (drôle) à 1 (très sombre). Un boss l'assombrit encore.
@export_range(0.0, 1.0) var darkness: float = 0.0

## Musique de la zone (Music.THEMES). Vide = celle du décor (`place`).
@export var music: StringName = &""

## La pièce où se passe la zone (voir Room) : vide = le stand ou le garage.
@export var place: StringName = &""

## Zone suivante (null = pas encore créée).
@export var next_zone: ZoneData

## La zone est dehors (décor du choix entre les deux chemins).
@export var outdoor: bool = false

## Texte de l'écran noir affiché en entrant dans la zone. Brouillon, à réécrire.
@export_multiline var intro_text: String = ""

## Bonbons fixes gagnés à chaque victoire, en plus de money_earned() du combat.
@export_range(0, 99) var win_bonus: int = 0


## La pièce à montrer (voir Room).
func place_name() -> StringName:
	return place if place != &"" else (&"stand" if outdoor else &"garage")
