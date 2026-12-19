class_name Board
extends RefCounted
## Le plateau : 4 couloirs face à face, un côté joueur et un côté ennemi.
##
## Règles appliquées ici (GAME_DESIGN.md, section 2) :
## - on ne peut pas poser une carte sur un couloir occupé ;
## - une carte attaque la carte en face dans son couloir ; sans carte en face,
##   ses dégâts vont dans la balance ;
## - si l'attaque tue la carte en face, les dégâts en trop vont dans la balance ;
## - les cartes d'un camp attaquent de gauche à droite (couloir 0 → 3).
##
## Le plateau ne décide pas QUAND attaquer : c'est le déroulé du tour (étape 1.4).

## Camp d'une carte. Les fonctions prennent un `int` (valeur de Side) : GDScript
## confond sinon « Side » et « Board.Side » quand on appelle depuis un autre script.
enum Side { PLAYER, ENEMY }

signal card_placed(side: int, lane: int, card: CardInstance)
signal card_removed(side: int, lane: int, card: CardInstance)
signal card_attacked(side: int, lane: int, attacker: CardInstance, target: CardInstance, damage: int)
signal card_died(side: int, lane: int, card: CardInstance)
signal direct_damage(side: int, lane: int, amount: int)

const LANE_COUNT: int = 4

var balance: Balance = Balance.new()

## Une liste de LANE_COUNT cases par camp ; null = couloir vide.
var _lanes: Dictionary = {
	Side.PLAYER: [null, null, null, null],
	Side.ENEMY: [null, null, null, null],
}


static func opponent(side: int) -> int:
	return Side.ENEMY if side == Side.PLAYER else Side.PLAYER


static func is_valid_lane(lane: int) -> bool:
	return lane >= 0 and lane < LANE_COUNT


## La carte du couloir `lane` pour ce camp, ou null.
func get_card(side: int, lane: int) -> CardInstance:
	if not is_valid_lane(lane):
		return null
	return _lanes[side][lane]


func is_lane_free(side: int, lane: int) -> bool:
	return is_valid_lane(lane) and get_card(side, lane) == null


## Pose une carte. Renvoie false (et ne fait rien) si le couloir est occupé ou invalide.
func place_card(side: int, lane: int, card: CardInstance) -> bool:
	if card == null or not is_lane_free(side, lane):
		return false
	_lanes[side][lane] = card
	card_placed.emit(side, lane, card)
	return true


## Retire la carte d'un couloir (sacrifice, etc.) et la renvoie, ou null si vide.
func remove_card(side: int, lane: int) -> CardInstance:
	var card: CardInstance = get_card(side, lane)
	if card == null:
		return null
	_lanes[side][lane] = null
	card_removed.emit(side, lane, card)
	return card


## Toutes les cartes posées par ce camp, de gauche à droite.
func cards_of(side: int) -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for lane: int in LANE_COUNT:
		var card: CardInstance = get_card(side, lane)
		if card != null:
			result.append(card)
	return result


## Fait attaquer toutes les cartes de `side`, de gauche à droite.
func resolve_attacks(side: int) -> void:
	for lane: int in LANE_COUNT:
		_attack_from(side, lane)


## Attaque de la carte du couloir `lane` (s'il y en a une).
func _attack_from(side: int, lane: int) -> void:
	var attacker: CardInstance = get_card(side, lane)
	if attacker == null or attacker.attack <= 0:
		return

	var defender_side: int = opponent(side)
	var target: CardInstance = get_card(defender_side, lane)
	if target == null:
		_damage_balance(side, lane, attacker.attack)
		return

	var overflow: int = target.take_damage(attacker.attack)
	card_attacked.emit(side, lane, attacker, target, attacker.attack)
	if target.is_dead():
		_lanes[defender_side][lane] = null
		card_died.emit(defender_side, lane, target)
		if overflow > 0:
			_damage_balance(side, lane, overflow)


func _damage_balance(side: int, lane: int, amount: int) -> void:
	if side == Side.PLAYER:
		balance.add_player_damage(amount)
	else:
		balance.add_enemy_damage(amount)
	direct_damage.emit(side, lane, amount)
