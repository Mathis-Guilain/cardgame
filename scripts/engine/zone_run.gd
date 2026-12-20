class_name ZoneRun
extends RefCounted
## Le parcours d'une zone : combats normaux, marchand entre deux combats, mini-boss.
##
## Zone 1 (GAME_DESIGN.md, section 7) :
##   combat 1 → marchand → combat 2 → marchand → combat 3 → marchand → vieux monsieur
##   Victoire : +bonbons (bonus fixe de la zone + money_earned() du combat).
##   Défaite : aucune pénalité, on rejoue le même combat.
##   Victoire contre le mini-boss : la carte de récompense (l'hermine) rejoint le deck.
##
## Aucun affichage ici : l'interface appelle ces fonctions et écoute les signaux.

signal stage_changed(stage: int)
signal money_changed(money: int)

enum Stage { COMBAT, MERCHANT, ZONE_DONE }

var zone: ZoneData
var rng: RandomNumberGenerator

## Cartes du joueur (sa collection). Modifiée par le marchand et les récompenses.
var deck: Array[CardData] = []
var money: int = 0
var stage: int = Stage.COMBAT

## Numéro du combat en cours : 0..encounters.size()-1, puis encounters.size() = mini-boss.
var encounter_index: int = 0

## Nombre de défaites sur le combat en cours (pour varier les répliques).
var defeats_on_current: int = 0

## Cartes proposées par le marchand pendant la visite en cours.
var merchant_offer: Array[CardData] = []

## Vrai si un échange a déjà été fait pendant cette visite (un seul par visite, provisoire).
var traded_this_visit: bool = false


func _init(zone_data: ZoneData, starting_deck: DeckData, random: RandomNumberGenerator = null) -> void:
	zone = zone_data
	rng = random if random != null else RandomNumberGenerator.new()
	deck = starting_deck.cards.duplicate()


func is_boss_fight() -> bool:
	return encounter_index >= zone.encounters.size()


## Plan de l'adversaire du combat en cours.
func current_enemy() -> EnemyPlan:
	return zone.boss if is_boss_fight() else zone.encounters[encounter_index]


## Crée le combat en cours (pas encore démarré : appeler start()).
func create_combat(trash_card: CardData) -> Combat:
	var combat_deck := DeckData.new()
	combat_deck.cards = deck.duplicate()
	return Combat.new(combat_deck, trash_card, rng, current_enemy())


## À appeler quand le combat en cours est terminé.
func finish_combat(combat: Combat) -> void:
	if stage != Stage.COMBAT or combat.phase != Combat.Phase.ENDED:
		return
	if combat.outcome != Balance.Outcome.PLAYER_WON:
		defeats_on_current += 1
		stage_changed.emit(stage)  # même combat, on recommence
		return
	defeats_on_current = 0
	_add_money(zone.win_bonus + combat.money_earned())
	if is_boss_fight():
		if zone.reward_card != null:
			deck.append(zone.reward_card)
		_set_stage(Stage.ZONE_DONE)
		return
	_open_merchant()


# --- Marchand -----------------------------------------------------------------

## Vrai si le joueur peut donner `given` (une carte de son deck) contre `wanted`.
func can_trade(given: CardData, wanted: CardData) -> bool:
	return stage == Stage.MERCHANT \
		and not traded_this_visit \
		and merchant_offer.has(wanted) \
		and deck.has(given) \
		and given.can_be_sacrificed \
		and money >= wanted.price


## Échange : le joueur donne `given` et le prix en bonbons, et reçoit `wanted`.
func trade(given: CardData, wanted: CardData) -> bool:
	if not can_trade(given, wanted):
		return false
	deck.erase(given)
	deck.append(wanted)
	merchant_offer.erase(wanted)
	traded_this_visit = true
	_add_money(-wanted.price)
	return true


## Quitte le marchand : passe au combat suivant (ou au mini-boss).
func leave_merchant() -> void:
	if stage != Stage.MERCHANT:
		return
	merchant_offer.clear()
	encounter_index += 1
	_set_stage(Stage.COMBAT)


func _open_merchant() -> void:
	var pool: Array[CardData] = zone.merchant_cards.duplicate()
	merchant_offer.clear()
	traded_this_visit = false
	while not pool.is_empty() and merchant_offer.size() < zone.merchant_offer_size:
		merchant_offer.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	_set_stage(Stage.MERCHANT)


func _add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)


func _set_stage(new_stage: int) -> void:
	stage = new_stage
	stage_changed.emit(stage)
