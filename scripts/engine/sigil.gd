class_name Sigil
extends RefCounted
## Base de tous les comportements de sigils.
##
## Chaque sigil est un script de scripts/sigils/ qui hérite de Sigil et qui
## porte le même nom que l'id de son SigilData (ex. crab.tres ↔ crab.gd).
## Il ne redéfinit que les fonctions dont il a besoin ; les autres ne font rien.
##
## Chaque carte posée a SA propre instance de sigil : un sigil peut donc garder
## un état (ex. Planqué se souvient s'il vient d'être posé).
##
## Le plateau appelle ces fonctions aux bons moments (voir board.gd).

## Le modèle de données de ce sigil (nom, description).
var data: SigilData


## La carte vient d'être posée sur le plateau (pas appelé quand elle se déplace).
func on_placed(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## Une autre carte du même camp vient d'être créée pendant le combat (invoquée).
func on_ally_summoned(_board: Board, _card: CardInstance, _side: int, _lane: int, _summoned: CardInstance) -> void:
	pass


## Bonus d'attaque donné à toutes les autres cartes invoquées du même camp.
func summoned_attack_bonus() -> int:
	return 0


## Un nouveau tour du joueur commence (appelé seulement pour les cartes du joueur).
func on_turn_start(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## Un nouveau tour commence : appelé pour les cartes des deux camps.
func on_new_turn(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## Le camp d'en face a fini d'attaquer, et la carte est toujours là.
func on_survived_attacks(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## La phase d'attaque du camp de la carte commence (avant toute action).
func on_attack_phase_start(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## C'est le tour de la carte d'agir (ordre gauche → droite), juste avant son attaque.
func on_activate(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## La carte a le droit d'attaquer ce tour-ci ?
func can_attack(_card: CardInstance) -> bool:
	return true


## La carte vient d'attaquer (dans la balance ou une carte).
func after_attack(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## La carte vient de mourir ; son couloir est déjà libre.
func on_death(_board: Board, _card: CardInstance, _side: int, _lane: int) -> void:
	pass


## Une attaque vient de toucher la carte (elle a peut-être succombé).
## `attacker_lane` est le couloir de l'attaquant, dans le camp adverse.
func on_hit_by_attack(_board: Board, _card: CardInstance, _side: int, _lane: int,
		_attacker: CardInstance, _attacker_lane: int, _damage: int) -> void:
	pass


## L'attaque de la carte vient de toucher une carte adverse (pas la balance).
func on_struck_card(_board: Board, _card: CardInstance, _side: int, _lane: int, _target: CardInstance) -> void:
	pass


## Couloir (du camp adverse) que la carte attaque. Par défaut : celui d'en face.
func choose_target_lane(_board: Board, _card: CardInstance, _side: int, lane: int) -> int:
	return lane


## Couloirs adverses attaqués À LA PLACE du couloir visé (Attaque double) : une attaque
## complète pour chacun. Vide = une seule attaque, normale.
func split_lanes(_aim_lane: int) -> Array[int]:
	return []


## Malus d'attaque infligé aux cartes adverses en face de cette carte et de ses deux voisines.
func opposing_attack_malus() -> int:
	return 0


## Couloirs adverses frappés EN PLUS du couloir visé `aim_lane` (Tourbillon).
func extra_target_lanes(_aim_lane: int) -> Array[int]:
	return []


## Bonus d'attaque donné à chacune des deux voisines directes.
func neighbour_attack_bonus() -> int:
	return 0


## Monnaie en plus si la carte est sur le terrain du joueur à la fin d'un combat gagné.
func bonus_money() -> int:
	return 0


## Les attaques de cette carte traversent-elles les cartes pour aller dans la balance ?
func attacks_through() -> bool:
	return false


## Les attaques de cette carte touchent-elles quand même une carte Planqué ?
func ignores_hidden() -> bool:
	return false


## Cette carte attire-t-elle les attaques qui visent une carte Planqué de son camp ?
func is_human_shield() -> bool:
	return false
